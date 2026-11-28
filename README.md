# ODIN — Assistente pessoal sobre o Hermes Agent (Nous Research)
# Preparado para implantação permanente na ShardCloud Core.

## O que é

ODIN é um assistente pessoal e profissional. O motor de execução é o
Hermes Agent oficial da Nous Research (imagem Docker `nousresearch/hermes-agent:stable`).
Não recriamos o Hermes e não desenvolvemos um chatbot próprio.

## Versão 1 — escopo

- Canal principal: **Telegram** (apenas usuários em `TELEGRAM_ALLOWED_USERS`; long polling, sem porta de entrada).
- Provedor de IA: **Kilo Gateway** — provedor nativo `kilocode` do Hermes, modelo `kilo-auto/free` (sem modelos locais, sem navegador automatizado).
- Estado persistente: `/app` (config, `.env`, sessões, banco SQLite, memória, agendamentos, skills, `SOUL.md`).
- Limite de RAM planejado: **1 GB**.
- API server e painel: desabilitados por padrão.

## Estrutura do repositório

```
Dockerfile
.dockerignore
.gitignore
README.md
config/config.yaml.example   # configuração de exemplo (não commite o .env real)
config/SOUL.md               # identidade do ODIN (semente oficial do Hermes)
docs/ARCHITECTURE.md
docs/DEPLOY-SHARDCLOUD.md    # passo a passo na ShardCloud
docs/PROJECT-STATE.md        # estado real do projeto
scripts/healthcheck.sh       # healthcheck sem porta exposta
```

## Como funciona a inicialização (sem terminal interativo)

1. O `ENTRYPOINT` oficial é preservado (`entrypoint-dispatch.sh` → `/init` → árvore de supervisão s6).
2. O `CMD` é `["gateway", "run"]`: o CLI do Hermes registra o slot de gateway padrão sob supervisão do s6 e mantém o container vivo; não é necessário terminal interativo permanente.
3. No primeiro boot, o hook oficial de bootstrap (`stage2-hook.sh`) cria `/app`, ajusta a propriedade para o usuário `hermes` e semeia `.env`, `config.yaml` e `SOUL.md` **somente quando ausentes**. Redeploys nunca sobrescrevem dados existentes.
4. Credenciais (`KILOCODE_API_KEY`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_ALLOWED_USERS`) são injetadas como variáveis de ambiente pelo painel da ShardCloud — nunca entram no Git.

## Build e execução local (fumo, estado efêmero)

```sh
docker build -t odin-assistant .
docker run -d --name odin --restart unless-stopped --memory=1g \
  -e KILOCODE_API_KEY="..." \
  -e TELEGRAM_BOT_TOKEN="..." \
  -e TELEGRAM_ALLOWED_USERS="123456789" \
  odin-assistant
```

Localmente `/app` é a camada gravável do container (efêmera). Na ShardCloud `/app` é o volume persistente da aplicação.

## Implantação na ShardCloud

Veja `docs/DEPLOY-SHARDCLOUD.md`.

## Segurança

- Nenhuma credencial no Git: `.env`, bancos, backups, logs e sessões estão em `.gitignore` e `.dockerignore`.
- Telegram com autorização por usuário permitido (`GATEWAY_ALLOW_ALL_USERS` permanece desabilitado).
- API server e painel não são publicados; quando habilitados, escutam apenas em `127.0.0.1`.
- Imagem base imutável: `/opt/hermes` é de root e somente leitura para o usuário `hermes` em tempo de execução.

## Controle de recursos

Primeira execução sem: navegador automatizado, Chromium, modelos locais, subagentes, serviços secundários. RAM planejada: 1 GB. O healthcheck em `scripts/healthcheck.sh` não expõe portas.

## Roadmap (não implementar ainda)

Módulos financeiros, agenda e gestão de ideias serão desenvolvidos somente após a primeira versão do ODIN estar online e respondendo pelo Telegram.

## Estado real

Veja `docs/PROJECT-STATE.md`. A implantação na ShardCloud **não foi testada** neste repositório.
