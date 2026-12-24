#!/usr/bin/env bash
# Toma capturas del simulador (iPhone Pro y iPad Pro 13", claro y noche) con simctl.
# Requiere la app ya compilada para simulador. Uso: capturas.sh <ruta .app> <carpeta de salida>
set -euo pipefail
APP="$1"; SALIDA="$2"; BUNDLE="com.lunacuento.app"
AQUI="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$SALIDA"

lanzar() { # udid nombre-salida args...
  local UDID="$1" OUT="$2"; shift 2
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE" "$@" -AppleLanguages "(es)" -AppleLocale es_CL >/dev/null
  sleep 14
  xcrun simctl io "$UDID" screenshot --type=png "$SALIDA/$OUT.png"
}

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
    P="$TIPO-$MODO"
    lanzar "$UDID" "$P-inicio" -pantalla inicio
    lanzar "$UDID" "$P-estante" -pantalla estante
    # 1.3: Jugar, treinta lunas y Ajustes.
    lanzar "$UDID" "$P-jugar" -pantalla jugar
    lanzar "$UDID" "$P-lunas" -pantalla lunas
    lanzar "$UDID" "$P-ajustes" -pantalla ajustes
    lanzar "$UDID" "$P-lector" -pantalla lector -pagina 1
    lanzar "$UDID" "$P-dormir" -pantalla dormir -pagina 1
    lanzar "$UDID" "$P-final" -pantalla final
    lanzar "$UDID" "$P-diseno" -pantalla diseno
    lanzar "$UDID" "$P-puzzle-selector" -pantalla puzzle
    lanzar "$UDID" "$P-puzzle-tablero" -pantalla puzzlejuego -dificultad 9 -piezasColocadas 4
    lanzar "$UDID" "$P-puzzle-24" -pantalla puzzlejuego -dificultad 24 -piezasColocadas 10
    # 1.2: Hora de dormir, Memorice, Letras y Mi biblioteca.
    lanzar "$UDID" "$P-dormir-sonidos" -pantalla dormirsonidos
    lanzar "$UDID" "$P-memorice" -pantalla memorice
    lanzar "$UDID" "$P-letras" -pantalla letras -letra L
    lanzar "$UDID" "$P-biblioteca" -pantalla biblioteca -favoritos '("un-dia-gris","la-lampara-de-la-luna")' -leidos '("tilo-y-las-moras")'
    if [ "$TIPO" = "ipad" ]; then
      # Inicio horizontal real: la app dibuja un lienzo apaisado girado 90° y aquí se endereza el PNG.
      lanzar "$UDID" "$P-inicio-horizontal" -pantalla inicio -forzarHorizontal YES
      sips -r 270 "$SALIDA/$P-inicio-horizontal.png" >/dev/null
      lanzar "$UDID" "$P-estante-horizontal" -pantalla estante -orientacion landscape
      lanzar "$UDID" "$P-lector-horizontal" -pantalla lector -pagina 1 -orientacion landscape
      lanzar "$UDID" "$P-dormir-horizontal" -pantalla dormir -pagina 1 -orientacion landscape
    fi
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
