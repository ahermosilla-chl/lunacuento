#!/usr/bin/env bash
# Comprobaciones por módulo. Uso: gate.sh [--only mod1,mod2,...]   (sin --only corre todo)
# Corre solo lo tocado: así cada prompt del "ciclo corto" gasta pocos minutos.
#
# Módulo     | Qué comprueba
# -----------|---------------------------------------------------------------------------
# contenido  | pruebas ContenidoTests (JSON, 6 páginas ES/EN, ilustraciones, textos)
# diseno     | pruebas DisenoTests (fuentes, paleta claro/noche, cielo)
# lector     | pruebas LectorTests (páginas, umbral del gesto, temporizador)   [F1]
# dibujo     | pruebas DibujoTests (relleno por píxeles, herramientas)         [F2]
# puzzle     | pruebas PuzzleTests (piezas, encaje, progreso)                  [F3]
# juegos     | pruebas JuegosTests (sesión de preguntas, estrellas, Mates; en 1.2 también Memorice y Letras)
# dormir     | pruebas DormirTests (síntesis, bucles, temporizador y fundido)  [1.2]
# compras    | pruebas AccesoTests (mapa de acceso gratis, regla de builds de la 1.0, decisión)  [1.2]
# app        | compila la app para simulador
# web        | npm run lint y npm run build (solo si se tocó código web)
set -euo pipefail
AQUI="$(cd "$(dirname "$0")" && pwd)"
RAIZ="$(cd "$AQUI/../.." && pwd)"
SOLO="todo"
if [ "${1:-}" = "--only" ]; then SOLO="${2:?Falta la lista de módulos}"; fi
quiere() { [ "$SOLO" = "todo" ] || [[ ",$SOLO," == *",$1,"* ]]; }

cd "$RAIZ/ios-nativo"
command -v xcodegen >/dev/null && xcodegen generate >/dev/null
# Las copias sueltas de los módulos (Products/<config>/<Modulo>.swiftmodule) a veces quedan viejas y las
# pruebas las toman antes que el framework recién compilado ("has no member …"). Se borran; Xcode las regenera.
PRODUCTOS=$(xcodebuild -project Lunacuento.xcodeproj -scheme Lunacuento -showBuildSettings 2>/dev/null | awk -F' = ' '/ BUILD_DIR /{print $2; exit}')
[ -n "$PRODUCTOS" ] && rm -rf "$PRODUCTOS"/Debug-iphonesimulator/*.swiftmodule
IFS=$'\t' read -r UDID NOMBRE < <(python3 scripts/elegir-simulador.py iphone)
DEST="platform=iOS Simulator,id=$UDID"
FALLOS=()

probar() { # probar <modulo> <clase>
  local mod="$1" clase="$2"
  if ! grep -rq "class $clase" LunacuentoTests 2>/dev/null; then echo "· $mod: aún no hay $clase (se crea en su fase)"; return; fi
  echo "== $mod ($clase)"
  xcodebuild test -project Lunacuento.xcodeproj -scheme Lunacuento -destination "$DEST" \
    -only-testing:"LunacuentoTests/$clase" CODE_SIGNING_ALLOWED=NO -quiet || FALLOS+=("$mod")
}

quiere contenido && probar contenido ContenidoTests
quiere diseno && probar diseno DisenoTests
quiere lector && probar lector LectorTests
quiere dibujo && probar dibujo DibujoTests
quiere puzzle && probar puzzle PuzzleTests
quiere juegos && probar juegos JuegosTests
quiere dormir && probar dormir DormirTests
quiere compras && probar compras AccesoTests
if quiere app; then
  echo "== app (compilación)"
  xcodebuild build -project Lunacuento.xcodeproj -scheme Lunacuento -sdk iphonesimulator \
    -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO -quiet || FALLOS+=(app)
fi
if quiere web; then
  echo "== web"
  (cd "$RAIZ" && npm run lint && npm run build) || FALLOS+=(web)
fi

if [ ${#FALLOS[@]} -gt 0 ]; then echo "FALLÓ: ${FALLOS[*]}"; exit 1; fi
echo "OK: $SOLO"
