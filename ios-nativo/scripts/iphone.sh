#!/usr/bin/env bash
# Instala y abre la app en tu iPhone físico (misma mecánica que ipad.sh). Solo en Mac.
# Uso:  ./scripts/iphone.sh            (desde ios-nativo/)
export TIPO_DISPOSITIVO=iPhone CARPETA_BUILD=build-dispositivo-iphone
exec "$(cd "$(dirname "$0")" && pwd)/ipad.sh" "$@"
