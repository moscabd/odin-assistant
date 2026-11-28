# scripts/healthcheck.sh
#
# Healthcheck do ODIN. Não exige nenhuma porta exposta na internet:
# 1. Verifica se o slot de gateway padrão do s6 (/run/hermes-service/gateway-*)
#    está "up".
# 2. Fallback: verifica se existe um processo de gateway em execução.
# 3. Verifica se o diretório persistente /app está gravável.
#
# Use localmente com: docker run --health-cmd="/opt/hermes/scripts/healthcheck.sh" ...
# Na ShardCloud, configure o healthcheck no painel se a plataforma suportar;
# caso contrário, monitore pelos logs da aplicação.

#!/bin/sh
set -e

ok=0

if [ -d /run/hermes-service ] && [ -x /command/s6-svstat ]; then
    for slot in /run/hermes-service/gateway-*; do
        [ -d "$slot" ] || continue
        if /command/s6-svstat "$slot" 2>/dev/null | grep -q ' up '; then
            ok=1
            break
        fi
    done
fi

if [ "$ok" -eq 0 ] && pgrep -f 'gateway' >/dev/null 2>&1; then
    ok=1
fi

if [ "$ok" -eq 1 ] && [ ! -w /app ]; then
    ok=0
fi

[ "$ok" -eq 1 ] || exit 1
exit 0
