#!/usr/bin/env bash
# Toma capturas del simulador (iPhone Pro y iPad Pro 13", claro y noche) con simctl.
# Requiere la app ya compilada para simulador. Uso: capturas.sh <ruta .app> <carpeta de salida>
set -euo pipefail
APP="$1"; SALIDA="$2"; BUNDLE="com.lunacuento.app"
AQUI="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$SALIDA"

for TIPO in iphone ipad; do
  IFS=$'\t' read -r UDID NOMBRE < <(python3 "$AQUI/elegir-simulador.py" "$TIPO")
  echo "== $TIPO: $NOMBRE ($UDID)"
  xcrun simctl boot "$UDID" || true
  xcrun simctl bootstatus "$UDID" -b
  xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true
  xcrun simctl install "$UDID" "$APP"
  # Arranque en frío: la primera vez el simulador tarda; se calienta y se cierra
  xcrun simctl launch "$UDID" "$BUNDLE" >/dev/null; sleep 12; xcrun simctl terminate "$UDID" "$BUNDLE" || true
  for MODO in light dark; do
    xcrun simctl ui "$UDID" appearance "$MODO"
    for PANTALLA in inicio diseno cuento; do
      xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
      xcrun simctl launch "$UDID" "$BUNDLE" -pantalla "$PANTALLA" -AppleLanguages "(es)" -AppleLocale es_CL >/dev/null
      sleep 6
      xcrun simctl io "$UDID" screenshot --type=png "$SALIDA/${TIPO}-${MODO}-${PANTALLA}.png"
    done
  done
  # Pantalla de arranque real (UILaunchScreen): la app, en Debug, retrasa su primer cuadro con
  # -retrasoArranque, así el sistema mantiene a la vista el fondo LaunchFondo + la luna LaunchLuna.
  for MODO in light dark; do
    xcrun simctl ui "$UDID" appearance "$MODO"
    xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
    xcrun simctl launch "$UDID" "$BUNDLE" -retrasoArranque 8 >/dev/null
    sleep 3
    xcrun simctl io "$UDID" screenshot --type=png "$SALIDA/${TIPO}-arranque-${MODO}.png"
  done
  xcrun simctl shutdown "$UDID" || true
done
ls -la "$SALIDA"
