# ARQUITETURA — ODIN (versão 1)

## Visão geral

```
Utilizador (Telegram)
      │ long polling (sem porta aberta)
      ▼
+-----------------------------+
|  Container Hermes (ShardCloud Core)       |
|                                             |
|  ENTRYPOINT: odin-entrypoint.sh             |
|         (sem s6-overlay; inicializacao direta) |
|               ├─ mkdir/chown /app (root)    |
|               └─ hermes gateway run         |
|                   (direto pelo venv;        |
|                    Hermes gerencia o        |
|                    processo em foreground)  |
|                                             |
|  Estado persistente em /app = HERMES_HOME   |
|  (config, .env, sessoes, memorias,          |
|   state.db, skills/, cron/, SOUL.md)        |
+-----------------------------+
      │ OpenAI-compatible (loopback apenas)
      ▼
Kilo Gateway: https://ai-gateway.kilo.ai/api/v1
  provedor nativo "kilocode", modelo kilo-auto/free
  (sem modelos locais na infraestrutura)
```

## Decisões de projeto

| Item | Decisão | Justificativa |
|------|---------|---------------|
| Imagem base | `nousresearch/hermes-agent:stable` | Regra 1: não recriar o Hermes; usar a imagem oficial |
| ENTRYPOINT | `docker/odin-entrypoint.sh` (simples, sem s6) | s6-overlay exige CAP_SETGID/CAP_SETUID nao concedidos pela ShardCloud Core; entrypoint direto preserva o Hermes e o CMD |
| CMD | `["gateway", "run"]` | Caminho oficial e documentado para gateway |
| Estado persistente | `/app` via `HERMES_HOME=/app` | Requisito ShardCloud: apenas `/app` persiste |
| Caminhos hardcoded `/opt/data` | symlink de build `/opt/data -> /app` | A imagem oficial referencia `/opt/data` (HOME, cd, PATH, ~hermes). O symlink é criado em build time e não altera ENTRYPOINT nem s6 |
| Sementes iniciais | Mecanismo oficial `stage2-hook.sh` (só se ausente) | Nunca sobrescreve dados em redeploy; sem scripts próprios |
| Provedor de IA | Kilo Gateway (`kilocode`, `kilo-auto/free`) | Provedor nativo do Hermes; sem modelos locais (regra 3) |
| Canal | Telegram (long polling) | Sem porta de entrada; `TELEGRAM_ALLOWED_USERS` restringe acesso |
| API server / painel | Desabilitados por padrão | Não publicados sem necessidade |
| Toolsets do Telegram | `memory, session_search, cronjob, todo, file, web, skills` | Sem browser/Chromium, visão, image-gen, TTS, terminal (regra 8) |
| Banco de dados | `journal_mode: delete` | Seguro em volumes de tipo desconhecido (sem corrupção WAL em rede/FUSE) |
| RAM | 1 GB planejado | Suficiente sem browser (docs oficiais: 1 GB mínimo sem browser) |
| Healthcheck | `scripts/healthcheck.sh` via pgrep + teste de gravacao em /app | Nao exige porta exposta na internet |

## O que não está na versão 1

- Dashboard (`HERMES_DASHBOARD`) e Webapp (porta 9119/9120 não publicadas).
- Endpoint 8642 (API server) não publicado; opcional, loopback apenas.
- Browser automatizado / Chromium em execução.
- Modelos de IA rodando na infraestrutura.
- Subagentes/delegação ativos (toolset não inclui delegation).
- Módulos financeiros, agenda e gestão de ideias (roadmap posterior).

## Persistência na ShardCloud

O diretório `/app` é persistente e gravável. Todo o estado do Hermes vive sob
`$HERMES_HOME` (= `/app`):

- `.env` — chaves e segredos (0600, usuário `hermes`)
- `config.yaml` — configuração
- `SOUL.md` — identidade do ODIN
- `sessions/` — histórico de conversas
- `memories/` — memória persistente
- `skills/` — skills instaladas
- `cron/` — agendamentos
- `state.db` — banco SQLite do Hermes
- `logs/` — logs de runtime

O restante da imagem (incluindo `/opt/hermes`) é somente leitura em tempo de
execução. Como o entrypoint s6-overlay foi substituído por inicialização
direta (incompatível com CAP_SETGID/CAP_SETUID negados pela ShardCloud), o
bootstrap oficial `stage2-hook.sh` não executa: o entrypoint do ODIN apenas
garante que `/app` exista e seja gravável (chown para `hermes` se rodando como
root) e inicia `hermes gateway run` diretamente. Os arquivos de configuração
(`config.yaml`, `SOUL.md`) são copiados para a imagem em build time a partir
de `config/`; credenciais (`.env`) são injetadas pelo painel da ShardCloud.

## Permissões de execução

O usuário de execução do Hermes é `hermes` (UID 10000 por padrão). O entrypoint
do ODIN roda como root (padrão da imagem) e faz chown de `/app` para
`hermes:hermes` antes de iniciar o Hermes, garantindo gravação no diretório
persistente. Isso requer CAP_CHOWN (tipicamente disponível para root na
ShardCloud Core); CAP_SETGID/CAP_SETUID não são necessários.
