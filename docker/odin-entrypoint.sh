#!/bin/sh
# odin-entrypoint.sh — Entry point simples para runtimes de container
# restritos (ex.: ShardCloud Core) que nao concedem CAP_SETGID/CAP_SETUID.
#
# O entrypoint oficial do Hermes (entrypoint-dispatch.sh -> /init s6-overlay)
# chama s6-setuidgid / s6-applyuidgid nos scripts cont-init.d, que falham
# com "Operation not permitted" quando o runtime nao permite setgroups().
# Este script substitui a supervisao s6 por uma inicializacao direta:
#   1. Garante que /app existe
#   2. Se rodando como root, ajusta dono de /app para hermes (melhor esforco)
#   3. Faz drop de privilegiios para o usuario hermes (UID 10000) e executa
#      o CMD (ex.: "gateway run") diretamente pelo binario do venv, sem
#      s6-setuidgid.
#
# A imagem oficial do Hermes (nousresearch/hermes-agent:stable) e preservada
# como base; apenas o mecanismo de inicializacao do container e alterado, nao
# o motor Hermes nem o CMD. O gateway nao e executado como root.
set -e

# Garante que /app existe (diretorio persistente montado pela ShardCloud)
mkdir -p /app

# Se rodando como root, garante que /app seja gravavel pelo usuario hermes.
# chown requer CAP_CHOWN (tipicamente disponivel para root), nao CAP_SETGID.
if [ "$(id -u)" = 0 ]; then
    chown hermes:hermes /app 2>/dev/null || true
fi

# Caminho do binario Hermes no venv da imagem oficial
HERMES_BIN="/opt/hermes/.venv/bin/hermes"

# Faz drop de privilegiios para hermes antes de rodar o gateway.
# O Hermes recusa executar o gateway como root (safer). Tentamos, em ordem:
# su-exec -> gosu -> setpriv -> runuser.
if [ "$(id -u)" = 0 ]; then
    if command -v su-exec >/dev/null 2>&1; then
        exec su-exec hermes:hermes "$HERMES_BIN" "$@"
    elif command -v gosu >/dev/null 2>&1; then
        exec gosu hermes:hermes "$HERMES_BIN" "$@"
    elif command -v setpriv >/dev/null 2>&1; then
        exec setpriv --reuid hermes --regid hermes --init-groups "$HERMES_BIN" "$@"
    elif command -v runuser >/dev/null 2>&1; then
        exec runuser -u hermes -- "$HERMES_BIN" "$@"
    else
        echo "ERRO: nenhum mecanismo de drop de privilegiios encontrado (su-exec/gosu/setpriv/runuser)" >&2
        exit 1
    fi
else
    exec "$HERMES_BIN" "$@"
fi
