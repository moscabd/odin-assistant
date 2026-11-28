FROM nousresearch/hermes-agent:stable

# ODIN armazena todo o estado (config, .env, sessoes, memoria, banco SQLite,
# agendamentos, skills, SOUL.md) no diretorio persistente /app da ShardCloud,
# mapeado via HERMES_HOME. A imagem oficial grava tudo em $HERMES_HOME
# (/opt/data por padrao); aqui redefinimos para /app.
ENV HERMES_HOME=/app
ENV HERMES_WRITE_SAFE_ROOT=/app
ENV HOME=/app

# A imagem oficial referencia /opt/data em caminhos hardcoded (HOME, cd do
# programa principal, ~hermes, PATH). Como na ShardCloud apenas /app e
# persistente e gravavel, criamos um symlink de build para que essas
# referencas caiam em /app sem alterar o mecanismo de inicializacao do Hermes.
RUN rm -rf /opt/data && ln -s /app /opt/data

# Fontes de semente oficiais: copiados para $HERMES_HOME somente quando
# ausentes, pelo hook de bootstrap da propria imagem (primeiro boot apenas).
# Redeploys nunca sobrescrevem dados existentes.
COPY config/SOUL.md /opt/hermes/docker/SOUL.md
COPY config/config.yaml.example /opt/hermes/cli-config.yaml.example

# Entrypoint simples que substitui a supervisao s6-overlay (incompativel com
# o runtime restrito da ShardCloud Core: CAP_SETGID/CAP_SETUID nao concedidos,
# s6-setuidgid / s6-applyuidgid falham com Operation not permitted).
# O motor Hermes oficial e preservado: o CMD e executado diretamente pelo
# binario do venv, sem s6-setuidgid, preservando gateway + Telegram.
RUN cat > /usr/local/bin/odin-entrypoint.sh << 'ENTRYPOINT'
#!/bin/sh
set -e

mkdir -p /app

for d in config sessions memories skills cron logs home; do
    mkdir -p "/app/$d" 2>/dev/null || true
    chmod 0777 "/app/$d" 2>/dev/null || true
done

touch /app/gateway.lock 2>/dev/null || true
chmod 0666 /app/gateway.lock 2>/dev/null || true

exec /opt/hermes/.venv/bin/hermes "$@"
ENTRYPOINT
RUN chmod +x /usr/local/bin/odin-entrypoint.sh

ENTRYPOINT ["/usr/local/bin/odin-entrypoint.sh"]

# Gateway supervisionado pelo Hermes (sem s6; a plataforma ShardCloud gerencia
# o restart do container). Sem terminal interativo, sem painel, sem porta
# publica. O Telegram usa long polling (sem webhook).
CMD ["gateway", "run"]

LABEL org.opencontainers.image.title="ODIN"
LABEL org.opencontainers.image.description="Assistente pessoal sobre o Hermes Agent (Nous Research). Canal: Telegram. IA: Kilo Gateway (kilocode / kilo-auto/free). Estado persistente em /app."
