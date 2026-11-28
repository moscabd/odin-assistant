# ESTADO DO PROJETO — ODIN

## Resumo

- **Versão:** 0.1.0-prep (primeira versão, não lançada)
- **Objetivo:** base funcional, simples, persistente, segura e econômica do ODIN para hospedagem na ShardCloud Core, respondendo pelo Telegram com o Hermes Agent (Nous Research) + Kilo Gateway (`kilo-auto/free`).
- **Status:** preparado localmente e publicado no GitHub (commit `d34800c`, branch `main`; push realizado); **não implantado e não testado na ShardCloud** (Docker indisponível neste ambiente).
- **Data:** 2026-11-28

## O que foi entregue (esta preparação)

- `Dockerfile` — `FROM nousresearch/hermes-agent:stable`, `HERMES_HOME=/app`, symlink de build `/opt/data -> /app`, sementes oficiais de `SOUL.md` e `config.yaml.example`, `CMD ["gateway", "run"]`, `ENTRYPOINT` oficial preservado.
- `.dockerignore` / `.gitignore` — excluem credenciais, bancos, logs, sessões, backups.
- `README.md` — identidade, escopo, build local, deploy na ShardCloud, segurança, recursos, roadmap.
- `config/config.yaml.example` — provedor `kilocode`, modelo `kilo-auto/free`, esquema oficial `memory:` (memory_enabled, user_profile_enabled, memory_char_limit, user_char_limit, nudge_interval), `agent.max_turns: 30`, toolsets Telegram sem `terminal` (memory, session_search, cronjob, todo, file, web, skills), `database.journal_mode: delete`, sem modelos locais.
- `config/SOUL.md` — identidade ODIN (português brasileiro); semente oficial do Hermes (só se ausente).
- `docs/ARCHITECTURE.md` — diagrama, decisões, persistência, permissões.
- `docs/DEPLOY-SHARDCLOUD.md` — passo a passo, checklist de variáveis de ambiente, pontos pendentes.
- `docs/PROJECT-STATE.md` — este arquivo.
- `scripts/healthcheck.sh` — healthcheck sem porta exposta (s6-svstat + pgrep + teste de gravação em /app).

## O que foi validado (estaticamente — Docker indisponível neste ambiente)

- Imagem base oficial `nousresearch/hermes-agent:stable` e `ENTRYPOINT` oficial preservado (`entrypoint-dispatch.sh` → `/init` → s6).
- `CMD ["gateway", "run"]`: caminho oficial documentado para gateway supervisionado pelo s6.
- `HERMES_HOME=/app` compatível com o bootstrap oficial (`stage2-hook.sh` respeita a variável; symlink de build `/opt/data -> /app` captura caminhos hardcoded sem alterar ENTRYPOINT nem s6).
- Provedor nativo `kilocode` confirmado no Hermes; modelo `kilo-auto/free` confirmado no catálogo oficial da Kilo Gateway (`kilo.ai/docs/gateway/models-and-providers`).
- Estrutura do projeto: 10 arquivos, todos no lugar exigido pela ShardCloud (Dockerfile na raiz, `.dockerignore`, `.gitignore`, `README.md`, `config/`, `docs/`, `scripts/`).
- Nenhuma credencial real no repositório (grep negativo para padrões de chave; apenas placeholders de exemplo no README).
- `.gitignore` / `.dockerignore` excluem `.env`, bancos (`*.db`), backups, logs, sessões e memórias.
- Contexto de build: arquivos de texto, muito abaixo do limite de 100 MB da ShardCloud.
- Economia de recursos: 1 agente, apenas Telegram (long polling, sem porta aberta), sem subagentes, sem navegador/Chromium, sem modelos locais, sem painel/API server públicos, `journal_mode: delete`, toolset Telegram enxuto, RAM planejada ~1 GB.

## Risco documentado — persistência /opt/data vs /app (etapa 5, não resolvido)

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
- O symlink de build não altera o `ENTRYPOINT` nem a supervisão s6 (regra 5 preservada).

**Não foi alterado o Dockerfile por não haver solução comprovada.** Teste específico
após o primeiro deploy na ShardCloud: executar dentro do container
`ls -la /opt/data` (deve apontar para `/app`), criar um arquivo de teste em `/app`,
reiniciar a aplicação e confirmar que o arquivo persiste. Se `/app` não persistir,
revisar o mapeamento de armazenamento no painel da ShardCloud.

## O que NÃO foi feito (intencionalmente)

- Nenhum módulo financeiro, agenda ou gestão de ideias (roadmap pós-v1).
- Nenhum chatbot próprio; nenhuma recriação do Hermes.
- Nenhuma instalação de modelos de IA na infraestrutura.
- Nenhuma porta administrativa publicada (sem dashboard, sem API server público).
- Nenhum commit/push automático; as alterações foram deixadas no working tree para revisão.

## Validações pendentes na ShardCloud (requerem a plataforma real)

- [ ] Build da imagem a partir do GitHub conclui com sucesso (contexto < 100 MB).
- [ ] Dockerfile na raiz e preview aprovado no painel da ShardCloud.
- [ ] Container inicia com privilégios suficientes para o bootstrap s6 (root) ou `HERMES_UID`/`HERMES_GID` disponíveis no painel.
- [ ] `/app` fica gravável para o usuário `hermes` (UID 10000) após o bootstrap.
- [ ] Primeira execução semeia `.env`, `config.yaml` e `SOUL.md` somente quando ausentes; redeploys não sobrescrevem dados.
- [ ] `KILOCODE_API_KEY` + `kilo-auto/free` funcionam com o provedor nativo `kilocode` do Hermes.
- [ ] Telegram conecta via long polling com `TELEGRAM_ALLOWED_USERS` restrito.
- [ ] Persistência de sessões, banco SQLite (`state.db`), memória, agendamentos, skills e config em `/app` sobrevive a reinícios.
- [ ] `scripts/healthcheck.sh` passa (ou equivalente da plataforma) sem porta exposta.
- [ ] Rebuild automático após push no GitHub.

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
