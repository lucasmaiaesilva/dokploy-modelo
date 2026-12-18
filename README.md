# Modelo do Lucas para Dokploy

Um push na `master` inicia o GitHub Actions. O runner entra na Tailscale como nó efêmero, chama o webhook da aplicação e o Dokploy clona o repositório público e faz o build. A página mostra o commit do código que entrou na imagem.

## Usar em um projeto novo

1. **GitHub.** Crie um repositório público a partir deste modelo ou copie os arquivos para um repositório novo. Use `master` como branch padrão. Se precisar publicar a branch antes de configurar o serviço, deixe o workflow desativado até concluir os próximos passos.
2. **Tailscale.** Aplique a regra de acesso e crie a identidade OIDC seguindo o [guia da tailnet](docs/tailscale.md). No GitHub, em **Settings → Secrets and variables → Actions → Variables**, cadastre `TS_OAUTH_CLIENT_ID` e `TS_AUDIENCE`.
3. **Dokploy.** Pela tailnet, abra o painel e crie uma **Application**. Selecione o provedor **Git**, informe a URL HTTPS pública do seu repositório (`https://github.com/SEU-USUARIO/SEU-REPO.git`), branch `master` e caminho de build `/`. Selecione **Dockerfile**, com arquivo `Dockerfile` e contexto na raiz. Deixe **Watch Paths** vazio e ative **Auto Deploy**. Para acessar a página, configure a rota privada do app para a porta interna `8080`, ou use a mesma porta que definir em `PORT`.
4. **Webhook.** Em **Deployments** no Dokploy, copie a URL do webhook da aplicação. Se precisar ajustar o endereço, mantenha o caminho e o token e use o endereço do painel na tailnet. No GitHub, em **Settings → Secrets and variables → Actions → Secrets**, salve a URL inteira como `DOKPLOY_WEBHOOK_URL`. O workflow faz a chamada pela tailnet. [Auto Deploy no Dokploy](https://docs.dokploy.com/docs/core/auto-deploy)
5. **Teste.** Ative o workflow e faça um push na `master` ou escolha **Run workflow** na `master`. Depois do aceite do webhook, acompanhe o build em **Deployments**. Abra a página e compare o SHA com o commit baixado pelo Dokploy.

No Dokploy v0.31.12, o webhook recebe um POST em JSON com `X-GitHub-Event: push` e `{"ref":"refs/heads/master"}`. Uma resposta 2xx confirma o aceite da solicitação. O build usa o HEAD do clone local do Dokploy. Em pushes próximos, o clone pode pegar um SHA mais recente que o da execução do workflow. [Código do webhook v0.31.12](https://github.com/Dokploy/dokploy/blob/v0.31.12/apps/dokploy/server/routes/deploy/refresh-token.ts)

Proteja a branch `master` nas configurações do GitHub. Quem consegue dar push nela dispara o deploy.

## Rodar localmente

```sh
docker build --build-arg BUILD_COMMIT=abc1234 -t dokploy-modelo .
docker run --rm -e PORT=9090 -p 127.0.0.1:9090:9090 dokploy-modelo
# Em outro terminal
curl -fsS http://127.0.0.1:9090/
```

Para fixar uma imagem base, use `imagem:tag@sha256:SEU_DIGEST` no Dockerfile. A tag continua legível e o digest mantém a mesma base entre builds. [Boas práticas do Docker](https://docs.docker.com/build/building/best-practices/#pin-base-image-versions)

## Segredos e login

**O repositório diz quais segredos existem, nunca quanto valem.** Use exemplos fictícios no `.env.example`. Guarde os valores reais do app na aba **Environment** do Dokploy ou em arquivos com acesso restrito em `/etc/dokploy/secrets` no servidor. Para arquivos, configure a montagem somente leitura e faça o app ler o caminho montado. Mantenha endereços e nomes privados da tailnet só no console da Tailscale e nas variáveis ou secrets do repositório. A URL do webhook fica no secret do GitHub Actions.

Se um segredo vazar, revogue ou troque o valor imediatamente, atualize os serviços que o usam e só depois limpe o histórico ou a gravação. Apagar o commit não revoga credenciais. Ao gravar a tela, esconda a URL do webhook, a aba de variáveis e os valores do Authentik, inclusive em logs e na barra de endereço.

Quando o app tiver login, no painel administrativo do Authentik crie uma aplicação vinculada a um provedor **OAuth2/OpenID Connect**, escolha **Confidential** para um app que guarda o segredo no servidor e cadastre a URL exata de callback do app. No provedor, copie **Client ID** e **Client Secret**. Abra o link **OpenID Configuration** do provedor e copie o campo `issuer` do JSON. Configure `OIDC_CLIENT_ID`, `OIDC_CLIENT_SECRET` e `OIDC_ISSUER` conforme os nomes que seu app espera. [Provedor OAuth2/OIDC do Authentik](https://docs.goauthentik.io/add-secure-apps/providers/oauth2/)
