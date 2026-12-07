#!/usr/bin/env bash
# Cierre de fase en la Mac del dueño (OPCIONAL; el CI en la nube sigue siendo la puerta).
# Genera el proyecto con XcodeGen, compila, corre las pruebas y abre el simulador en iPad Pro 13"
# con la app lista para probar el gesto de pasar página. Uso: ./scripts/mac-gate.sh
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodegen >/dev/null || { echo "Falta XcodeGen: brew install xcodegen"; exit 1; }

xcodegen generate
IFS=$'\t' read -r UDID NOMBRE < <(python3 scripts/elegir-simulador.py ipad)
echo "== Simulador: $NOMBRE"
xcrun simctl boot "$UDID" 2>/dev/null || true
open -a Simulator

echo "== Compilar y probar"
xcodebuild test -project Lunacuento.xcodeproj -scheme Lunacuento \
  -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath build CODE_SIGNING_ALLOWED=NO -quiet

echo "== Instalar y abrir"
APP=build/Build/Products/Debug-iphonesimulator/Lunacuento.app
xcrun simctl install "$UDID" "$APP"
xcrun simctl launch "$UDID" com.lunacuento.app -pantalla inicio >/dev/null
echo "Listo. En el simulador: abre un cuento y arrastra la página (Opción + arrastrar simula dos dedos)."
