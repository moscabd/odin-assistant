# ARQUITETURA — ODIN (versão 1)

## Visão geral

```
Utilizador (Telegram)
      │ long polling (sem porta aberta)
      ▼
+-----------------------------+
|  Container Hermes (ShardCloud Core)       |
|                                             |
|  ENTRYPOINT: entrypoint-dispatch.sh         |
|         └─ /init (s6-overlay, supervision)  |
|               ├─ stage2-hook:               |
|               │   • mkdir/chown /app        |
|               │   • seed .env, config.yaml  |
|               │   • seed SOUL.md            |
|               │     (so somente, primeiro boot) |
|               ├─ s6-svscan: slot gateway-default |
|               │   └─ hermes gateway run     |
|               │       (supervisionado;      |
|               │        reinicia se travar)  |
|               └─ CMD ["gateway", "run"]     |
|                                             |
|  Estado persistente em /app = HERMES_HOME   |
|  (config, .env, sessions/, memories/,       |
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
| ENTRYPOINT | Preservado (oficial) | Regra 5: não quebrar supervisão s6 |
| CMD | `["gateway", "run"]` | Caminho oficial e documentado para gateway |
| Estado persistente | `/app` via `HERMES_HOME=/app` | Requisito ShardCloud: apenas `/app` persiste |
| Caminhos hardcoded `/opt/data` | symlink de build `/opt/data -> /app` | A imagem oficial referencia `/opt/data` (HOME, cd, PATH, ~hermes). O symlink é criado em build time e não altera ENTRYPOINT nem s6 |
| Sementes iniciais | Mecanismo oficial `stage2-hook.sh` (só se ausente) | Nunca sobrescreve dados em redeploy; sem scripts próprios |
| Provedor de IA | Kilo Gateway (`kilocode`, `kilo-auto/free`) | Provedor nativo do Hermes; sem modelos locais (regra 3) |
| Canal | Telegram (long polling) | Sem porta de entrada; `TELEGRAM_ALLOWED_USERS` restringe acesso |
| API server / painel | Desabilitados por padrão | Não publicados sem necessidade |
| Toolsets do Telegram | `terminal, file, web, skills, todo` | Sem browser/Chromium, visão, image-gen, TTS, cronjob (regra 8) |
| Banco de dados | `journal_mode: delete` | Seguro em volumes de tipo desconhecido (sem corrupção WAL em rede/FUSE) |
| RAM | 1 GB planejado | Suficiente sem browser (docs oficiais: 1 GB mínimo sem browser) |
| Healthcheck | `scripts/healthcheck.sh` via s6-svstat + pgrep + teste de gravação em /app | Não exige porta exposta na internet |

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
execução. O hook oficial de bootstrap roda como root no início, cria `/app`,
ajusta a propriedade para o usuário `hermes` (UID 10000, ajustável via
`HERMES_UID`/`HERMES_GID` se a plataforma permitir) e semeia os arquivos de
configuração somente quando ausentes.

## Permissões de execução

O usuário de execução do Hermes é `hermes` (UID 10000 por padrão). No primeiro
boot, o bootstrap da imagem oficial (`stage2-hook.sh`) chowns `/app` e seus
subdiretórios para `hermes:hermes`, garantindo gravação no diretório
persistente. Isso pressupõe que o container inicie com privilégios de root para
o bootstrap (padrão da imagem); validar na ShardCloud (ver PROJECT-STATE.md).
