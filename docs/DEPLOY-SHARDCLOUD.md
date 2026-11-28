# IMPLANTACAO NA SHARDCLOUD — ODIN

Plano: **Core** (obrigatório para imagens Docker personalizadas).

## Pré-requisitos

- Repositório GitHub privado: `odin-assistant`.
- Conta na ShardCloud com plano Core ou superior.
- Credenciais prontas (nunca subir ao GitHub):
  - `KILOCODE_API_KEY` — Kilo Gateway (app.kilo.ai)
  - `TELEGRAM_BOT_TOKEN` — @BotFather
  - `TELEGRAM_ALLOWED_USERS` — IDs de usuário do Telegram, separados por vírgula

## Passo a passo

1. **Importar imagem Docker do GitHub**
   - Painel ShardCloud → Imagens Docker → criar imagem a partir do repositório GitHub.
   - Selecionar o repositório `moscabd/odin-assistant` e a branch `main`.
   - Conferir o preview do `Dockerfile` (deve estar na **raiz** do repositório).
   - Iniciar o build; acompanhar os logs até o status "Pronta".
   - Contexto de build: apenas os arquivos do repositório (muito abaixo de 100 MB).

2. **Criar a aplicação a partir da imagem**
   - Painel da imagem → Criar app.
   - Nome: `odin`.
   - RAM: **1 GB** (plano Core oferece 4–8 GB; 1 GB é suficiente para a v1).
   - Subdomínio web: **não necessário** — o Telegram usa long polling (sem porta de entrada).
   - Não publicar porta 8642 nem 9119/9120.
   - Configurar variáveis de ambiente (checklist abaixo).

3. **Primeiro deploy**
   - O container inicia com o `ENTRYPOINT` oficial. O bootstrap (`stage2-hook.sh`)
     cria `/app`, ajusta permissões para o usuário `hermes` e semeia `.env`,
     `config.yaml` e `SOUL.md` somente quando ausentes.
   - Variáveis de ambiente do painel substituem/sobrescrevem valores do `.env`.

4. **Conectar o Telegram**
   - Criar o bot com @BotFather e obter o `TELEGRAM_BOT_TOKEN`.
   - Inserir `TELEGRAM_ALLOWED_USERS` com os IDs permitidos (somente esses usuários
     conversam com o ODIN; acesso irrestrito nunca é habilitado).
   - Reiniciar a aplicação para aplicar as variáveis.

5. **Verificar persistência após reinicialização**
   - Enviar uma mensagem pelo Telegram e confirmar que o ODIN responde.
   - Reiniciar a aplicação no painel da ShardCloud.
   - Confirmar que sessão, memória, banco SQLite e configurações persistem em `/app`.

6. **Após novos pushes no GitHub**
   - Cada push na branch `main` inicia o rebuild automático da imagem.
   - A aplicação em execução continua na versão atual até um novo deploy ou reinício.

## Checklist de variáveis de ambiente (painel da ShardCloud)

| Variável | Obrigatório | Descrição |
|----------|-------------|-----------|
| `KILOCODE_API_KEY` | Sim | Chave do Kilo Gateway (provedor `kilocode` do Hermes) |
| `TELEGRAM_BOT_TOKEN` | Sim | Token do bot do @BotFather |
| `TELEGRAM_ALLOWED_USERS` | Sim | IDs de usuário do Telegram permitidos (vírgula) |
| `TELEGRAM_HOME_CHANNEL` | Não | Chat padrão para avisos/cron |
| `HERMES_HOME` | Não | Já fixado como `/app` pelo Dockerfile |
| `API_SERVER_ENABLED` | Não | `true` habilita API server em `127.0.0.1:8642` (loopback apenas) |

## Saúde da aplicação

- Acompanhar pelos logs da aplicação no painel da ShardCloud.
- `scripts/healthcheck.sh` está disponível para execução local (`docker run --health-cmd`)
  e pode ser configurado no painel da ShardCloud se a plataforma suportar healthchecks
  de container. Não expõe nenhuma porta.

## Rebuild

Cada push no GitHub dispara o rebuild automático da imagem. A aplicação em execução
não é atualizada automaticamente: reinicie-a ou faça um novo deploy para usar a nova
imagem.

## Pontos que ainda exigem validação na ShardCloud

1. O container iniciar como root (o bootstrap s6 exige root) ou o painel permitir
   `HERMES_UID`/`HERMES_GID`.
2. Comportamento do `VOLUME ["/opt/data"]` da imagem oficial na plataforma (pode
   criar um volume anônimo em `/opt/data`; o estado crítico está em `/app`, então
   não há perda de dados).
3. Suporte a `HEALTHCHECK` da plataforma; caso não suporte, monitorar pelos logs.
4. Permissão de gravação em `/app` para o usuário `hermes` (UID 10000) após o
   bootstrap.
5. Conectividade de saída para `ai-gateway.kilo.ai` e `api.telegram.org`.
6. A implantação descrita neste documento **não foi executada/testada** na
   ShardCloud (ver `docs/PROJECT-STATE.md`).

## Segurança

- Nenhuma credencial no GitHub (`.env`, bancos, backups, logs e sessões estão
  em `.gitignore` e `.dockerignore`).
- Telegram com autorização por usuário permitido (`GATEWAY_ALLOW_ALL_USERS`
  permanece desabilitado).
- API server e painel não publicados; se habilitados futuramente, escutam apenas
  em `127.0.0.1`.
