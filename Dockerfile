FROM nousresearch/hermes-agent:stable

# ODIN armazena todo o estado (config, .env, sessoes, memoria, banco SQLite,
# agendamentos, skills, SOUL.md) no diretorio persistente /app da ShardCloud,
# mapeado via HERMES_HOME. A imagem oficial grava tudo em $HERMES_HOME
# (/opt/data por padrão); aqui redefinimos para /app.
ENV HERMES_HOME=/app
ENV HERMES_WRITE_SAFE_ROOT=/app

# A imagem oficial referencia /opt/data em caminhos hardcoded (HOME, cd do
# programa principal, ~hermes, PATH). Como na ShardCloud apenas /app e
# persistente e gravavel, criamos um symlink de build para que essas
# referencas caiam em /app sem alterar o ENTRYPOINT nem a supervisao s6.
RUN rm -rf /opt/data && ln -s /app /opt/data

# Fontes de semente oficiais: copiados para $HERMES_HOME somente quando
# ausentes, pelo hook de bootstrap da propria imagem (primeiro boot apenas).
# Redeploys nunca sobrescrevem dados existentes.
COPY config/SOUL.md /opt/hermes/docker/SOUL.md
COPY config/config.yaml.example /opt/hermes/cli-config.yaml.example

# Gateway supervisionado pelo s6. Sem terminal interativo, sem painel, sem
# porta publica. O Telegram usa long polling (sem webhook).
CMD ["gateway", "run"]

LABEL org.opencontainers.image.title="ODIN"
LABEL org.opencontainers.image.description="Assistente pessoal sobre o Hermes Agent (Nous Research). Canal: Telegram. IA: Kilo Gateway (kilocode / kilo-auto/free). Estado persistente em /app."
