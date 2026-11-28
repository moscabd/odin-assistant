# ESTADO DO PROJETO — ODIN

## Resumo

- **Versão:** 0.1.0-prep (primeira versão, não lançada)
- **Objetivo:** base funcional, simples, persistente, segura e econômica do ODIN para hospedagem na ShardCloud Core, respondendo pelo Telegram com o Hermes Agent (Nous Research) + Kilo Gateway (`kilo-auto/free`).
- **Status:** preparado localmente e publicado no GitHub (commit `874549e`, branch `main`; push realizado); **não implantado e não testado na ShardCloud** (Docker indisponível neste ambiente).
- **Data:** 2026-11-28

## O que foi entregue (esta preparação)

- `Dockerfile` — `FROM nousresearch/hermes-agent:stable`, `HERMES_HOME=/app`, `HOME=/app`, symlink de build `/opt/data -> /app`, entrypoint custom `docker/odin-entrypoint.sh` (substitui s6-overlay incompativel com CAP_SETGID/CAP_SETUID negados pela ShardCloud Core), sementes oficiais de `SOUL.md` e `config.yaml.example`, `CMD ["gateway", "run"]`.
- `.dockerignore` / `.gitignore` — excluem credenciais, bancos, logs, sessões, backups.
- `README.md` — identidade, escopo, build local, deploy na ShardCloud, segurança, recursos, roadmap.
- `config/config.yaml.example` — provedor `kilocode`, modelo `kilo-auto/free`, esquema oficial `memory:` (memory_enabled, user_profile_enabled, memory_char_limit, user_char_limit, nudge_interval), `agent.max_turns: 30`, toolsets Telegram sem `terminal` (memory, session_search, cronjob, todo, file, web, skills), `database.journal_mode: delete`, sem modelos locais.
- `config/SOUL.md` — identidade ODIN (português brasileiro); semente oficial do Hermes (só se ausente).
- `docs/ARCHITECTURE.md` — diagrama, decisões, persistência, permissões.
- `docs/DEPLOY-SHARDCLOUD.md` — passo a passo, checklist de variáveis de ambiente, pontos pendentes.
- `docs/PROJECT-STATE.md` — este arquivo.
- `docker/odin-entrypoint.sh` — entrypoint simples: garante `/app`, faz chown para `hermes` se root, executa `hermes gateway run` diretamente pelo binario do venv (bypassa s6-setuidgid bloqueado).
- `scripts/healthcheck.sh` — healthcheck sem porta exposta (pgrep + teste de gravacao em /app; nao depende do s6).

## O que foi validado (estaticamente — Docker indisponível neste ambiente)

- Imagem base oficial `nousresearch/hermes-agent:stable` e entrypoint custom `docker/odin-entrypoint.sh` (substitui s6-overlay incompativel com CAP_SETGID/CAP_SETUID da ShardCloud Core).
- `CMD ["gateway", "run"]`: caminho oficial documentado para gateway (executado diretamente pelo binario do Hermes, sem s6).
- `HERMES_HOME=/app` compatível com a persistência da ShardCloud; symlink de build `/opt/data -> /app` captura caminhos hardcoded da imagem oficial.
- Provedor nativo `kilocode` confirmado no Hermes; modelo `kilo-auto/free` confirmado no catálogo oficial da Kilo Gateway (`kilo.ai/docs/gateway/models-and-providers`).
- Estrutura do projeto: 10 arquivos, todos no lugar exigido pela ShardCloud (Dockerfile na raiz, `.dockerignore`, `.gitignore`, `README.md`, `config/`, `docs/`, `scripts/`).
- Nenhuma credencial real no repositório (grep negativo para padrões de chave; apenas placeholders de exemplo no README).
- `.gitignore` / `.dockerignore` excluem `.env`, bancos (`*.db`), backups, logs, sessões e memórias.
- Contexto de build: arquivos de texto, muito abaixo do limite de 100 MB da ShardCloud.
- Economia de recursos: 1 agente, apenas Telegram (long polling, sem porta aberta), sem subagentes, sem navegador/Chromium, sem modelos locais, sem painel/API server públicos, `journal_mode: delete`, toolset Telegram enxuto, RAM planejada ~1 GB.

## Risco documentado — persistência /opt/data vs /app

A imagem oficial do Hermes declara `VOLUME ["/opt/data"]` e o Dockerfile do ODIN define
`HERMES_HOME=/app` com um symlink de build `/opt/data -> /app`. Isso **não foi provado**
na ShardCloud. Pontos de incerteza:

- Se a ShardCloud respeita o `VOLUME` da imagem base, pode criar um volume anônimo em
  `/opt/data`, ocultando o symlink de build (montagens Docker ocultam o conteúdo do
  caminho no momento da execução).
- Se `/opt/data` for um volume anônimo separado de `/app`, configurações, credenciais,
  sessões, banco SQLite (`state.db`), memórias e agendamentos gravados em `/app`
  (via `HERMES_HOME`) permanecem no armazenamento persistente da ShardCloud; apenas
  referências hardcoded que caiam em `/opt/data` poderiam gravar no volume anônimo
  efêmero.
- O Dockerfile foi alterado para substituir o entrypoint s6-overlay por `docker/odin-entrypoint.sh`
  (incompatível com CAP_SETGID/CAP_SETUID da ShardCloud Core). Teste específico
  após o primeiro deploy: executar dentro do container `ls -la /opt/data` (deve
  apontar para `/app`), criar um arquivo de teste em `/app`, reiniciar a aplicação
  e confirmar que o arquivo persiste. Se `/app` não persistir, revisar o mapeamento
  de armazenamento no painel da ShardCloud.

## O que NÃO foi feito (intencionalmente)

- Nenhum módulo financeiro, agenda ou gestão de ideias (roadmap pós-v1).
- Nenhum chatbot próprio; nenhuma recriação do Hermes.
- Nenhuma instalação de modelos de IA na infraestrutura.
- Nenhuma porta administrativa publicada (sem dashboard, sem API server público).
- Implantação na ShardCloud não executada/testada (Docker indisponível neste ambiente).

## Validações pendentes na ShardCloud (requerem a plataforma real)

- [ ] Build da imagem a partir do GitHub conclui com sucesso (contexto < 100 MB).
- [ ] Dockerfile na raiz e preview aprovado no painel da ShardCloud.
- [ ] Container inicia como root (padrao da imagem) com CAP_CHOWN para chown de /app.
- [ ] `/app` fica gravavel para o usuario `hermes` (UID 10000) apos o entrypoint do ODIN.
- [ ] Arquivos de configuracao (`config.yaml`, `SOUL.md`) estao presentes em `/app` apos o primeiro boot (copiados em build time).
- [ ] `KILOCODE_API_KEY` + `kilo-auto/free` funcionam com o provedor nativo `kilocode` do Hermes.
- [ ] Telegram conecta via long polling com `TELEGRAM_ALLOWED_USERS` restrito.
- [ ] Persistencia de sessoes, banco SQLite (`state.db`), memoria, agendamentos, skills e config em `/app` sobrevive a reinícios.
- [ ] `scripts/healthcheck.sh` passa (ou equivalente da plataforma) sem porta exposta.
- [ ] Rebuild automatico apos push no GitHub.

## Como iniciar a implantação na ShardCloud

1. Painel ShardCloud → Imagens Docker → criar imagem a partir do repositório `moscabd/odin-assistant`, branch `main`.
2. Conferir o preview do `Dockerfile` (raiz do repositório) e iniciar o build.
3. Criar a aplicação a partir da imagem: nome `odin`, RAM 1 GB, sem subdomínio web (Telegram usa long polling).
4. Configurar variáveis de ambiente no painel (checklist abaixo).
5. Criar o bot com @BotFather e definir `TELEGRAM_ALLOWED_USERS` com os IDs permitidos.
6. Reiniciar a aplicação para aplicar as variáveis.

## Variáveis de ambiente necessárias (painel da ShardCloud)

| Variável | Obrigatório | Descrição |
|----------|-------------|-----------|
| `KILOCODE_API_KEY` | Sim | Chave do Kilo Gateway (provedor `kilocode` do Hermes) |
| `TELEGRAM_BOT_TOKEN` | Sim | Token do bot do @BotFather |
| `TELEGRAM_ALLOWED_USERS` | Sim | IDs de usuário do Telegram permitidos (vírgula) |
| `TELEGRAM_HOME_CHANNEL` | Não | Chat padrão para avisos/cron |
| `HERMES_HOME` | Não | Já fixado como `/app` pelo Dockerfile |

## Próximo passo exato

Fazer o primeiro build da imagem no painel da ShardCloud a partir do GitHub (`moscabd/odin-assistant`, branch `main`) e criar a aplicação `odin` com as variáveis de ambiente acima. Cada push na `main` dispara o rebuild automático da imagem.

**Não afirmar que a implantação foi testada na ShardCloud enquanto não for executada.**
