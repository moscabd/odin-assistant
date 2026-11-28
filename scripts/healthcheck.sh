# scripts/healthcheck.sh
#
# Healthcheck do ODIN. Nao exige nenhuma porta exposta na internet:
# 1. Verifica se o processo do gateway Hermes esta em execucao.
# 2. Verifica se o diretorio persistente /app esta gravavel.
#
# Use localmente com: docker run --health-cmd="/usr/local/bin/odin-healthcheck.sh" ...
# Na ShardCloud, configure o healthcheck no painel se a plataforma suportar;
# caso contrario, monitore pelos logs da aplicacao.

#!/bin/sh
set -e

ok=0

# Verifica se existe um processo de gateway em execucao (sem depender do s6).
if pgrep -f 'hermes.*gateway\|gateway run' >/dev/null 2>&1; then
    ok=1
fi

# Verifica se /app esta gravavel (persistencia funcionando).
if [ "$ok" -eq 1 ] && [ ! -w /app ]; then
    ok=0
fi

[ "$ok" -eq 1 ] || exit 1
exit 0
