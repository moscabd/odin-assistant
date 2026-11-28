#!/bin/sh
# odin-entrypoint.sh — Entry point simples para runtimes de container
# restritos (ex.: ShardCloud Core) que nao concedem CAP_SETGID/CAP_SETUID.
#
# O entrypoint oficial do Hermes (entrypoint-dispatch.sh -> /init s6-overlay)
# chama s6-setuidgid / s6-applyuidgid nos scripts cont-init.d, que falham
# com "Operation not permitted" quando o runtime nao permite setgroups().
# Este script substitui a supervisao s6 por uma inicializacao direta:
#   1. Garante que /app existe e e gravavel
#   2. Cria a estrutura de diretorios do Hermes sob /app (cron, sessions,
#      memories, skills, logs, home, config) com permissao de gravacao
#   3. Executa o CMD (ex.: "gateway run") diretamente como root pelo binario
#      do venv, confiando em HERMES_ALLOW_ROOT_GATEWAY=1 (definida no
#      painel da ShardCloud) para permitir o gateway como root.
#
# A imagem oficial do Hermes (nousresearch/hermes-agent:stable) e preservada
# como base; apenas o mecanismo de inicializacao do container e alterado, nao
# o motor Hermes nem o CMD.
set -e

# Garante que /app existe (diretorio persistente montado pela ShardCloud)
mkdir -p /app

# Se rodando como root, garante que /app seja gravavel pelo usuario hermes.
# chown requer CAP_CHOWN (tipicamente disponivel para root), nao CAP_SETGID.
if [ "$(id -u)" = 0 ]; then
    chown hermes:hermes /app 2>/dev/null || true
fi

# Estrutura de diretorios que o Hermes precisa sob $HERMES_HOME (/app)
for d in config sessions memories skills cron logs home; do
    mkdir -p "/app/$d" 2>/dev/null || true
    if [ "$(id -u)" = 0 ]; then
        chown hermes:hermes "/app/$d" 2>/dev/null || true
        chmod 0755 "/app/$d" 2>/dev/null || true
    fi
done

# Executa o CMD diretamente como root pelo binario Hermes do venv.
# O Hermes recusa gateway como root a menos que HERMES_ALLOW_ROOT_GATEWAY=1,
# que deve estar definida no painel da ShardCloud.
exec /opt/hermes/.venv/bin/hermes "$@"
