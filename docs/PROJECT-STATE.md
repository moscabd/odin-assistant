# ESTADO DO PROJETO — ODIN

## Resumo

- **Versão:** 0.1.0-prep (primeira versão, não lançada)
- **Objetivo:** base funcional, simples, persistente, segura e econômica do ODIN para hospedagem na ShardCloud Core, respondendo pelo Telegram com o Hermes Agent (Nous Research) + Kilo Gateway (`kilo-auto/free`).
- **Status:** preparação concluída; **não construído, não implantado e não testado** na ShardCloud.
- **Data:** 2026-11-28

## O que foi entregue (esta preparação)

- `Dockerfile` — `FROM nousresearch/hermes-agent:stable`, `HERMES_HOME=/app`, symlink de build `/opt/data -> /app`, sementes oficiais de `SOUL.md` e `config.yaml.example`, `CMD ["gateway", "run"]`, `ENTRYPOINT` oficial preservado.
- `.dockerignore` / `.gitignore` — excluem credenciais, bancos, logs, sessões, backups.
- `README.md` — identidade, escopo, build local, deploy na ShardCloud, segurança, recursos, roadmap.
- `config/config.yaml.example` — provedor `kilocode`, modelo `kilo-auto/free`, toolset Telegram enxuto (sem browser/Chromium), `database.journal_mode: delete`, sem modelos locais.
- `config/SOUL.md` — identidade ODIN (português brasileiro); semente oficial do Hermes (só se ausente).
- `docs/ARCHITECTURE.md` — diagrama, decisões, persistência, permissões.
- `docs/DEPLOY-SHARDCLOUD.md` — passo a passo, checklist de variáveis de ambiente, pontos pendentes.
- `docs/PROJECT-STATE.md` — este arquivo.
- `scripts/healthcheck.sh` — healthcheck sem porta exposta (s6-svstat + pgrep + teste de gravação em /app).

## O que NÃO foi feito (intencionalmente)

- Nenhum módulo financeiro, agenda ou gestão de ideias (roadmap pós-v1).
- Nenhum chatbot próprio; nenhuma recriação do Hermes.
- Nenhuma instalação de modelos de IA na infraestrutura.
- Nenhuma porta administrativa publicada (sem dashboard, sem API server público).
- Nenhum commit/push automático; as alterações foram deixadas no working tree para revisão.

## Validações pendentes na ShardCloud

- [ ] Build da imagem a partir do GitHub conclui com sucesso (contexto < 100 MB).
- [ ] Dockerfile na raiz e preview aprovado no painel da ShardCloud.
- [ ] Container inicia com privilégios suficientes para o bootstrap s6 (root) ou `HERMES_UID`/`HERMES_GID` disponíveis no painel.
- [ ] `/app` fica gravável para o usuário `hermes` (UID 10000) após o bootstrap.
- [ ] Primeira execução semeia `.env`, `config.yaml` e `SOUL.md` somente quando ausentes; redeploys não sobrescrevem dados.
- [ ] `KILOCODE_API_KEY` + `kilo-auto/free` funcionam com o provedor nativo `kilocode` do Hermes.
- [ ] Telegram conecta via long polling com `TELEGRAM_ALLOWED_USERS` restrito.
- [ ] Persistência de sessões, banco SQLite (`state.db`), memória, agendamentos, skills e config em `/app` sobrevive a reinícios.
- [ ] `scripts/healthcheck.sh` passa (ou equivalente da plataforma) sem porta exposta.
- [ ] Nenhuma credencial no repositório GitHub.
- [ ] Rebuild automático após push no GitHub.

**Não afirmar que a implantação foi testada na ShardCloud enquanto não for executada.**
