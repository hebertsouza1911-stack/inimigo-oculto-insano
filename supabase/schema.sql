-- Inimigo Oculto Insano: inscrição compartilhada.
-- Rode este arquivo inteiro no SQL Editor do Supabase (pode rodar de novo, ele é idempotente).
--
-- Segurança:
--   * As tabelas ficam com RLS ligado e SEM nenhuma política. Com a chave pública (anon /
--     publishable), ninguém lê, cria, altera ou apaga linha nenhuma direto nas tabelas.
--   * Tudo passa por funções (RPC) que rodam com permissão do dono e conferem as regras:
--       criar_evento       qualquer um cria um evento e recebe o código do organizador (só uma vez)
--       info_evento        devolve só o nome do evento (pra tela de inscrição)
--       inscrever          qualquer um com o link se inscreve; nome repetido é bloqueado
--       listar_inscricoes  só com o código do organizador
--       remover_inscricao  só com o código do organizador
--   * O código do organizador nunca é guardado, só o hash SHA-256 dele.

-- ---------- tabelas ----------
create table if not exists public.eventos (
  id          uuid primary key default gen_random_uuid(),
  nome        text not null check (char_length(nome) between 1 and 80),
  codigo_hash bytea not null,
  criado_em   timestamptz not null default now()
);

create table if not exists public.inscricoes (
  id         uuid primary key default gen_random_uuid(),
  evento     uuid not null references public.eventos (id) on delete cascade,
  nome       text not null check (char_length(nome) between 1 and 40),
  nome_chave text not null,
  whatsapp   text check (whatsapp is null or whatsapp ~ '^55[1-9]{2}9?[0-9]{8}$'),
  criado_em  timestamptz not null default now(),
  unique (evento, nome_chave)
);

create index if not exists inscricoes_evento_idx on public.inscricoes (evento, criado_em);

alter table public.eventos    enable row level security;
alter table public.inscricoes enable row level security;

-- Sem políticas de propósito. E, por garantia, nenhum acesso direto pras chaves públicas.
revoke all on public.eventos, public.inscricoes from anon, authenticated;

-- ---------- funções auxiliares (internas, não expostas) ----------
create or replace function public._chave_nome(p_nome text)
returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select lower(regexp_replace(btrim(p_nome), '\s+', ' ', 'g'));
$$;

create or replace function public._codigo_ok(p_evento uuid, p_codigo text)
returns boolean
language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.eventos
    where id = p_evento
      and codigo_hash = sha256(convert_to(coalesce(p_codigo, ''), 'UTF8'))
  );
$$;

-- ---------- RPCs públicas ----------
create or replace function public.criar_evento(p_nome text)
returns json
language plpgsql volatile security definer
set search_path = public, pg_temp
as $$
declare
  v_nome   text := btrim(coalesce(p_nome, ''));
  v_codigo text := replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', '');
  v_id     uuid;
begin
  if v_nome = '' then v_nome := 'Inimigo Oculto Insano'; end if;
  if char_length(v_nome) > 80 then
    raise exception using message = 'nome_invalido', errcode = 'P0001';
  end if;
  insert into public.eventos (nome, codigo_hash)
  values (v_nome, sha256(convert_to(v_codigo, 'UTF8')))
  returning id into v_id;
  return json_build_object('id', v_id, 'codigo', v_codigo, 'nome', v_nome);
end;
$$;

create or replace function public.info_evento(p_evento uuid)
returns text
language sql stable security definer
set search_path = public, pg_temp
as $$
  select nome from public.eventos where id = p_evento;
$$;

-- Devolve 'ok', 'repetido', 'nome_invalido', 'telefone_invalido', 'evento_inexistente' ou 'lotado'.
create or replace function public.inscrever(p_evento uuid, p_nome text, p_whatsapp text default null)
returns text
language plpgsql volatile security definer
set search_path = public, pg_temp
as $$
declare
  v_nome text := regexp_replace(btrim(coalesce(p_nome, '')), '\s+', ' ', 'g');
  v_tel  text := nullif(btrim(coalesce(p_whatsapp, '')), '');
begin
  if not exists (select 1 from public.eventos where id = p_evento) then
    return 'evento_inexistente';
  end if;
  if char_length(v_nome) < 1 or char_length(v_nome) > 40 then
    return 'nome_invalido';
  end if;
  if v_tel is not null and v_tel !~ '^55[1-9]{2}9?[0-9]{8}$' then
    return 'telefone_invalido';
  end if;
  if (select count(*) from public.inscricoes where evento = p_evento) >= 300 then
    return 'lotado';
  end if;
  insert into public.inscricoes (evento, nome, nome_chave, whatsapp)
  values (p_evento, v_nome, public._chave_nome(v_nome), v_tel);
  return 'ok';
exception
  when unique_violation then
    return 'repetido';
end;
$$;

create or replace function public.listar_inscricoes(p_evento uuid, p_codigo text)
returns table (id uuid, nome text, whatsapp text, criado_em timestamptz)
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
begin
  if not public._codigo_ok(p_evento, p_codigo) then
    raise exception using message = 'codigo_invalido', errcode = 'P0001';
  end if;
  return query
    select i.id, i.nome, i.whatsapp, i.criado_em
    from public.inscricoes i
    where i.evento = p_evento
    order by i.criado_em, i.nome;
end;
$$;

create or replace function public.remover_inscricao(p_evento uuid, p_codigo text, p_id uuid)
returns boolean
language plpgsql volatile security definer
set search_path = public, pg_temp
as $$
begin
  if not public._codigo_ok(p_evento, p_codigo) then
    raise exception using message = 'codigo_invalido', errcode = 'P0001';
  end if;
  delete from public.inscricoes where id = p_id and evento = p_evento;
  return found;
end;
$$;

-- ---------- permissões ----------
-- O Supabase libera execução de funções novas pra todo mundo por padrão; fecha e reabre só as públicas.
revoke all on function public._chave_nome(text)                         from public, anon, authenticated;
revoke all on function public._codigo_ok(uuid, text)                    from public, anon, authenticated;
revoke all on function public.criar_evento(text)                        from public, anon, authenticated;
revoke all on function public.info_evento(uuid)                         from public, anon, authenticated;
revoke all on function public.inscrever(uuid, text, text)               from public, anon, authenticated;
revoke all on function public.listar_inscricoes(uuid, text)             from public, anon, authenticated;
revoke all on function public.remover_inscricao(uuid, text, uuid)       from public, anon, authenticated;

grant execute on function public.criar_evento(text)                     to anon, authenticated;
grant execute on function public.info_evento(uuid)                      to anon, authenticated;
grant execute on function public.inscrever(uuid, text, text)            to anon, authenticated;
grant execute on function public.listar_inscricoes(uuid, text)          to anon, authenticated;
grant execute on function public.remover_inscricao(uuid, text, uuid)    to anon, authenticated;
