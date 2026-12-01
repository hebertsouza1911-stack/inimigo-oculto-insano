# 😈 Inimigo Oculto Insano

Sorteio de inimigo oculto numa página só: `index.html` com HTML, CSS e JS, sem backend.

- Cola a lista do WhatsApp; números, emojis e marcadores são removidos.
- Restrições opcionais (casais etc.), num sentido só ou nos dois.
- Ninguém tira a si mesmo. Se o embaralhamento falhar, sorteia de novo; se as restrições forem apertadas, um emparelhamento garante uma solução ou avisa que é impossível.
- Cada pessoa recebe um link com o resultado em base64 (variante URL-safe) depois do `#`. O fragmento não vai pro servidor.
- A tela do organizador mostra só nomes + links, com "Enviar no WhatsApp" e "Copiar link".
- PWA: `manifest.json`, ícones e `sw.js` (funciona offline depois da primeira visita).

> Base64 não é criptografia. Quem decodificar o link vê o resultado. Serve pra ninguém ver sem querer, não contra quem quer bisbilhotar.

## Rodar local

Qualquer servidor estático:

```sh
npx serve .
# ou
python -m http.server 8080
```

Abrir o `index.html` direto (file://) funciona pra testar, mas os links gerados só valem no seu PC.

## Deploy no GitHub Pages

1. Crie um repositório no GitHub e suba este projeto na branch `main`:
   ```sh
   git init -b main
   git add .
   git commit -m "Inimigo Oculto Insano"
   git remote add origin https://github.com/SEU_USUARIO/inimigo-oculto-insano.git
   git push -u origin main
   ```
2. No repositório: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
3. O workflow `.github/workflows/deploy.yml` publica a cada push na `main`. O endereço fica em
   `https://SEU_USUARIO.github.io/inimigo-oculto-insano/`.

Ao mudar arquivos, troque a versão `CACHE` em `sw.js` pra quem instalou o app receber a atualização.

## Inscrição online (Supabase, plano grátis)

O organizador cria um evento e recebe dois links:

- **Link de inscrição** (`?i=ID`): vai no grupo. Cada um coloca nome e WhatsApp opcional. Ninguém vê a lista.
- **Link do organizador** (`?o=ID#CÓDIGO`): só pra você. O código fica depois do `#`, então não vai pro servidor do GitHub. Abre a lista em outro aparelho.

O sorteio e os links individuais continuam sem servidor, como antes. O Supabase só guarda as inscrições.

### Segurança

- As tabelas `eventos` e `inscricoes` têm RLS ligado e **nenhuma** política: a chave pública não lê nem grava nada direto.
- Tudo passa pelas funções de [`supabase/schema.sql`](supabase/schema.sql): qualquer um pode `inscrever`, mas `listar_inscricoes` e `remover_inscricao` exigem o código do organizador.
- O banco guarda só o hash SHA-256 do código.
- No código do site vai só a URL do projeto e a chave pública (publishable / anon). **Nunca** a `secret` / `service_role`.
- A lista do organizador atualiza a cada 5 segundos consultando a função, em vez de usar o Realtime do Supabase (que exigiria liberar leitura da tabela).

### Configurar

1. Crie uma conta em https://supabase.com e um projeto novo (plano Free, região South America / São Paulo).
2. No projeto, abra **SQL Editor → New query**, cole o conteúdo de `supabase/schema.sql` e clique em **Run**.
3. Em **Project Settings → API Keys**, copie a **Publishable key** (ou a `anon` em "Legacy API keys"). Em **Project Settings → Data API**, copie a **Project URL**.
4. Em `index.html`, preencha `SUPABASE_URL` e `SUPABASE_KEY`, suba a versão do `CACHE` em `sw.js` e publique.

Sem essas duas constantes, o cartão "Inscrição online" fica escondido e o resto do app funciona igual.

Projetos grátis do Supabase são pausados depois de um tempo sem uso. Se a inscrição parar de abrir, entre no painel e clique em **Restore project**.
