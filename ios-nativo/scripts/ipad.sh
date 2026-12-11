#!/usr/bin/env bash
# Instala y abre la app en tu iPad físico con un Apple ID gratis (Personal Team). Solo en Mac.
# Uso:  ./scripts/ipad.sh            (desde ios-nativo/)
# El Team ID NO se guarda en el repo: va en la variable DEVELOPMENT_TEAM o en ios-nativo/Local.xcconfig (ignorado por git).
set -uo pipefail
AQUI="$(cd "$(dirname "$0")" && pwd)"
cd "$AQUI/.."

BUNDLE_PRUEBAS="com.lunacuento.app.dev"   # solo pruebas: el com.lunacuento.app real queda libre para la cuenta de pago
CARPETA="${CARPETA_BUILD:-build-dispositivo}"   # iphone.sh usa otra carpeta para poder compilar a la vez que el iPad
TIPO="${TIPO_DISPOSITIVO:-iPad}"                 # iPad (por defecto) o iPhone
REGISTRO="$CARPETA/ipad.log"
mkdir -p "$CARPETA"

paso()  { printf '\n== %s\n' "$*"; }
falla() { printf '\n✗ %s\n' "$*" >&2; }

# ---------- Ayudas en español ----------
ayuda_modo_desarrollador() {
  cat <<'T'

El iPad tiene apagado el Modo de desarrollador. Haz esto:
  1. En el iPad: Ajustes → Privacidad y seguridad → Modo de desarrollador → actívalo.
  2. El iPad se reinicia. Al volver, confirma "Activar" e ingresa el código.
  3. Deja el iPad desbloqueado y conectado, y vuelve a correr ./scripts/ipad.sh
  (Si no ves la opción: conecta el iPad al Mac, abre Xcode y espera 1 minuto; aparece sola.)
T
}

ayuda_confianza() {
  cat <<'T'

La app se instaló, pero el iPad no confía aún en tu certificado. Haz esto:
  1. En el iPad: Ajustes → General → VPN y gestión de dispositivos.
  2. Toca tu Apple ID (bajo "App de desarrollador") → Confiar.
  3. Vuelve a correr ./scripts/ipad.sh (o abre Lunacuento desde la pantalla de inicio).
T
}

ayuda_firma() {
  cat <<T

Falló la firma. Revisa en este orden:
  1. Xcode → Settings → Accounts: tu Apple ID debe estar agregado y mostrar "(Personal Team)".
  2. Tu Team ID es "${TEAM:-?}": comprueba que sea el de ese Personal Team.
  3. Conecta el iPad por cable, desbloquéalo y toca "Confiar en este equipo".
  4. Si dice que el identificador ya existe o llegaste al límite: un Apple ID gratis permite 10
     identificadores nuevos por semana y 3 apps a la vez. Borra de tu iPad una app de prueba vieja
     o espera unos días, y reintenta.
  5. Si dice "Communication with Apple failed": revisa tu internet e inicia sesión de nuevo en Xcode → Accounts.
T
}

ayuda_bloqueado() {
  cat <<'T'

El iPad está bloqueado o dormido. Desbloquéalo (déjalo con la pantalla encendida) y vuelve a correr ./scripts/ipad.sh
T
}

explicar() { # explicar <archivo de registro>
  local log="$1"
  if grep -qiE "developer mode|modo de desarrollador" "$log"; then ayuda_modo_desarrollador; return; fi
  if grep -qiE "profile has not been explicitly trusted|not been trusted|untrusted|invalid code signature|inadequate entitlements" "$log"; then ayuda_confianza; return; fi
  if grep -qiE "device is locked|locked" "$log"; then ayuda_bloqueado; return; fi
  if grep -qiE "signing|provisioning|No Account|No profiles|development team|code sign|certificate|Failed Registering|bundle identifier" "$log"; then ayuda_firma; return; fi
  printf '\nNo reconocí el error. Mira el final de %s (%s).\n' "$REGISTRO" "$(pwd)/$REGISTRO"
}

# ---------- 0. Herramientas ----------
command -v xcodegen >/dev/null || { falla "Falta XcodeGen. Instálalo con: brew install xcodegen"; exit 1; }
command -v xcrun >/dev/null || { falla "Falta Xcode (xcrun). Instálalo desde la App Store."; exit 1; }

# ---------- 1. Team ID (variable de entorno o Local.xcconfig, nunca en el repo) ----------
leer_team_de_xcconfig() {
  [ -f Local.xcconfig ] || return 0
  sed -n 's/^[[:space:]]*DEVELOPMENT_TEAM[[:space:]]*=[[:space:]]*\([A-Za-z0-9]\{10\}\)[[:space:]]*$/\1/p' Local.xcconfig | head -1
}

detectar_team_en_xcode() { # sugiere el Personal Team que Xcode ya conoce (puede no encontrar nada)
  defaults export com.apple.dt.Xcode - 2>/dev/null | python3 -I -c '
import plistlib, sys
try:
    datos = plistlib.loads(sys.stdin.buffer.read())
except Exception:
    sys.exit(0)
equipos = []
def buscar(x):
    if isinstance(x, dict):
        if "teamID" in x:
            equipos.append((bool(x.get("isFreeProvisioningTeam")), x["teamID"], x.get("teamName", "")))
        for v in x.values(): buscar(v)
    elif isinstance(x, list):
        for v in x: buscar(v)
buscar(datos.get("IDEProvisioningTeams", {}))
libres = [e for e in equipos if e[0]] or equipos
vistos = []
for _, tid, nombre in libres:
    if tid not in vistos:
        vistos.append(tid); print(tid + "\t" + nombre)
' 2>/dev/null
}

TEAM="${DEVELOPMENT_TEAM:-$(leer_team_de_xcconfig)}"
if [ -z "$TEAM" ]; then
  paso "Falta tu Team ID"
  SUGERIDO="$(detectar_team_en_xcode | head -1)"
  if [ -n "$SUGERIDO" ]; then
    IFS=$'\t' read -r SUG_ID SUG_NOMBRE <<<"$SUGERIDO"
    echo "Xcode conoce este equipo: ${SUG_NOMBRE:-sin nombre} ($SUG_ID)"
    if [ -t 0 ]; then
      read -r -p "¿Es el tuyo y lo guardo en ios-nativo/Local.xcconfig (ignorado por git)? [S/n] " R
      if [[ ! "$R" =~ ^[nN] ]]; then
        printf 'DEVELOPMENT_TEAM = %s\n' "$SUG_ID" > Local.xcconfig
        TEAM="$SUG_ID"
      fi
    fi
  fi
fi
if [ -z "$TEAM" ]; then
  cat >&2 <<'T'

✗ No encontré tu Team ID. Dos formas de darlo (nunca va al repo):
  A) Variable de entorno:   DEVELOPMENT_TEAM=ABCDE12345 ./scripts/ipad.sh
  B) Archivo ios-nativo/Local.xcconfig (ya está en .gitignore) con esta línea:
         DEVELOPMENT_TEAM = ABCDE12345
Cómo conseguirlo:
  1. Xcode → Settings → Accounts → agrega tu Apple ID (queda un "Personal Team").
  2. En Terminal:  security find-certificate -c "Apple Development" -p | openssl x509 -noout -subject
     El Team ID son los 10 caracteres de "OU=...". (Si no hay certificado aún, abre cualquier proyecto en Xcode,
     elige tu Personal Team en Signing & Capabilities y compila una vez en tu iPad.)
T
  exit 1
fi
if ! [[ "$TEAM" =~ ^[A-Za-z0-9]{10}$ ]]; then falla "El Team ID debe tener 10 letras o números (recibí: $TEAM)."; exit 1; fi

# ---------- 2. Proyecto ----------
paso "Generando el proyecto con XcodeGen"
xcodegen generate >/dev/null || { falla "XcodeGen falló."; exit 1; }

# ---------- 3. Detectar el iPad ----------
paso "Buscando tu iPad (xcrun devicectl list devices)"
JSON="$CARPETA/dispositivos.json"
rm -f "$JSON"
xcrun devicectl list devices --json-output "$JSON" >"$CARPETA/dispositivos.txt" 2>&1 || true
if [ ! -s "$JSON" ]; then
  falla "No pude listar dispositivos. ¿Tienes Xcode 15 o superior? Salida:"; cat "$CARPETA/dispositivos.txt" >&2; exit 1
fi

# macOS trae bash 3.2: nada de mapfile. Líneas: udid <TAB> nombre <TAB> iOS <TAB> modo de desarrollador <TAB> conexión
LISTA="$(python3 -I - "$JSON" <<'PY'
import json, os, sys
datos = json.load(open(sys.argv[1]))
for d in datos.get("result", {}).get("devices", []):
    hw, props, con = d.get("hardwareProperties", {}), d.get("deviceProperties", {}), d.get("connectionProperties", {})
    if hw.get("deviceType") != os.environ.get("TIPO_DISPOSITIVO", "iPad"):
        continue
    # devicectl también lista los simuladores: solo cuentan los dispositivos físicos.
    if hw.get("reality", "physical") != "physical":
        continue
    udid = hw.get("udid") or d.get("identifier", "")
    print("\t".join([udid, props.get("name", "iPad"), props.get("osVersionNumber", "?"),
                     props.get("developerModeStatus", "?"), con.get("tunnelState", con.get("pairingState", "?"))]))
PY
)"
IPADS=()
while IFS= read -r LINEA; do [ -n "$LINEA" ] && IPADS+=("$LINEA"); done <<<"$LISTA"

if [ "${#IPADS[@]}" -eq 0 ]; then
  falla "No veo ningún iPad."
  cat >&2 <<'T'
  1. Conéctalo al Mac con cable y desbloquéalo.
  2. Si pregunta "¿Confiar en este equipo?", toca Confiar.
  3. Revisa que aparezca en Xcode → Window → Devices and Simulators.
T
  exit 1
fi

ELEGIDO=0
if [ "${#IPADS[@]}" -gt 1 ]; then
  [ -t 0 ] || { falla "Hay varios iPad y no puedo preguntar (no hay terminal)."; exit 1; }
  echo "Hay varios iPad. ¿Cuál usas?"
  for i in "${!IPADS[@]}"; do
    IFS=$'\t' read -r U N V M C <<<"${IPADS[$i]}"
    printf '  %d) %s (iPadOS %s, %s)\n' "$((i + 1))" "$N" "$V" "$C"
  done
  read -r -p "Número: " NUM
  [[ "$NUM" =~ ^[0-9]+$ ]] && [ "$NUM" -ge 1 ] && [ "$NUM" -le "${#IPADS[@]}" ] || { falla "Número no válido."; exit 1; }
  ELEGIDO=$((NUM - 1))
fi
IFS=$'\t' read -r UDID NOMBRE VERSION MODO CONEXION <<<"${IPADS[$ELEGIDO]}"
echo "iPad: $NOMBRE (iPadOS $VERSION), Modo de desarrollador: $MODO"

if [ "$MODO" = "disabled" ]; then ayuda_modo_desarrollador; exit 1; fi

# ---------- 4. Compilar con firma automática (bundle de pruebas) ----------
paso "Compilando para $NOMBRE con $BUNDLE_PRUEBAS (firma automática, Personal Team)"
xcodebuild build \
  -project Lunacuento.xcodeproj -scheme Lunacuento -configuration Debug \
  -destination "platform=iOS,id=$UDID" -derivedDataPath "$CARPETA" \
  -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
  CODE_SIGN_STYLE=Automatic DEVELOPMENT_TEAM="$TEAM" \
  PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_PRUEBAS" \
  >"$REGISTRO" 2>&1
if [ $? -ne 0 ]; then
  falla "La compilación falló."
  grep -E "error:|Error:" "$REGISTRO" | head -8 >&2
  explicar "$REGISTRO"
  exit 1
fi

APP="$CARPETA/Build/Products/Debug-iphoneos/Lunacuento.app"
[ -d "$APP" ] || { falla "No encontré $APP después de compilar."; exit 1; }

# ---------- 5. Instalar y abrir ----------
paso "Instalando en $NOMBRE"
if ! xcrun devicectl device install app --device "$UDID" "$APP" >"$CARPETA/instalar.log" 2>&1; then
  falla "No se pudo instalar."
  tail -8 "$CARPETA/instalar.log" >&2
  explicar "$CARPETA/instalar.log"
  exit 1
fi

paso "Abriendo la app"
if ! xcrun devicectl device process launch --device "$UDID" --terminate-existing "$BUNDLE_PRUEBAS" >"$CARPETA/abrir.log" 2>&1; then
  falla "Se instaló, pero no se pudo abrir."
  tail -8 "$CARPETA/abrir.log" >&2
  explicar "$CARPETA/abrir.log"
  exit 1
fi

printf '\n✓ Lunacuento (%s) abierta en %s.\n' "$BUNDLE_PRUEBAS" "$NOMBRE"
echo "Con Apple ID gratis la app caduca a los 7 días: vuelve a correr este script para renovarla."
