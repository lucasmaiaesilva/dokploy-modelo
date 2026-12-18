# Tailscale para o deploy

## Acesso ao painel

No console da Tailscale, em **Access controls**, adicione o trecho à política HuJSON existente. Substitua `100.x.y.z` pelo IP Tailscale do seu Dokploy no console. Mantenha os endereços e nomes reais só no console da Tailscale e nas variáveis ou secrets do repositório.

```jsonc
{
  "tagOwners": {
    "tag:ci": [], // Proprietários e administradores da tailnet têm permissão implícita.
  },
  "hosts": {
    "servidor": "100.x.y.z",
  },
  "grants": [
    {
      "src": ["tag:ci"],
      "dst": ["servidor"],
      "ip": ["tcp:3000"],
    },
  ],
}
```

**Confirmado na documentação.** As permissões de grants e ACLs são somadas. Confira se a política atual tem uma regra `* → *`, pois ela se soma ao grant mínimo. Restrinja regras amplas que também permitam conexões de `tag:ci`. Um grant de rede também permite ping ao destino. [Tags](https://tailscale.com/docs/features/tags) · [Como os grants se somam](https://tailscale.com/docs/features/access-control/grants/grants-explained) · [Sintaxe dos grants](https://tailscale.com/docs/reference/syntax/grants)

## Identidade federada do GitHub

1. No console da Tailscale, abra **Trust credentials → Credential → OpenID Connect**. Escolha **GitHub Actions** como issuer (`https://token.actions.githubusercontent.com`).
2. No campo **Subject**, use o valor exato `repo:SEU-USUARIO@ID_DO_DONO/SEU-REPO@ID_DO_REPO:ref:refs/heads/master`. Troque os dois marcadores pelos IDs numéricos reais, que aparecem como `owner.id` e `id` na API de metadados (`https://api.github.com/repos/SEU-USUARIO/SEU-REPO`) após a criação. Use o formato `repo:SEU-USUARIO/SEU-REPO:ref:refs/heads/master` para um repositório que ainda use o formato anterior. O subject deve corresponder **exatamente** ao seu repositório e à branch `master`. Nunca use curingas como `repo:*` ou `org/*`: com uma identidade frouxa, qualquer repositório que copie o workflow e satisfaça os filtros restantes pode entrar na tailnet.
3. Em **Custom claims**, adicione `workflow_ref` com o valor exato `SEU-USUARIO/SEU-REPO/.github/workflows/deploy.yml@refs/heads/master`. Em permissões, selecione **Auth Keys → Write** (`auth_keys`) e restrinja à `tag:ci`.
4. Gere a credencial e copie **Client ID** e **Audience** para as variáveis `TS_OAUTH_CLIENT_ID` e `TS_AUDIENCE` do GitHub. O job pede um token OIDC de curta duração com `id-token: write`. A credencial federada fica em **Trust credentials** e o acesso de rede na política HuJSON.

**Confirmado na documentação.** A action aceita `oauth-client-id`, `audience` e `tags`, e usa nós efêmeros. O GitHub passou a incluir os IDs no subject padrão para repositórios criados após 15 de julho de 2026. O workflow evita declarar um GitHub Environment para que o subject padrão inclua a branch. [Action oficial](https://github.com/tailscale/github-action/tree/v4.4.0) · [Federação na Tailscale](https://tailscale.com/docs/features/workload-identity-federation?tab=github+actions) · [Claims OIDC do GitHub](https://docs.github.com/en/actions/reference/security/oidc)

**Configuração deste modelo.** A porta 3000 vem do painel Dokploy e os exemplos de claims seguem os formatos documentados. Valide a política no console e confira a troca OIDC e o acesso ao webhook na primeira execução.
