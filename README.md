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
