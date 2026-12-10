#!/usr/bin/env bash
# Archiva Lunacuento (com.lunacuento.app) y lo SUBE a App Store Connect para TestFlight.
# Firma y sube con la cuenta de Apple ID ya iniciada en Xcode (Ajustes > Cuentas): sin claves de API
# ni secretos en el repo. Uso:
#   LUNACUENTO_TESTFLIGHT=autorizado APPLE_TEAM_ID=N35DDQ394B ios-nativo/scripts/testflight.sh
# Opcionales:
#   LUNACUENTO_SOLO_ARCHIVO=1  genera y revisa el .xcarchive, pero NO exporta ni sube nada.
#   LUNACUENTO_BUILD=2         número de build (CFBundleVersion); por defecto el de project.yml (1).
#                              App Store Connect rechaza un build repetido: súbelo en cada envío nuevo.
set -euo pipefail
cd "$(dirname "$0")/.."

BUNDLE="com.lunacuento.app"
ARCHIVO="build/Lunacuento.xcarchive"

falla() { echo "ERROR: $*" >&2; exit 1; }

if [ "${LUNACUENTO_TESTFLIGHT:-}" != "autorizado" ]; then
  echo "TestFlight sin autorizar: no se hace nada. Define LUNACUENTO_TESTFLIGHT=autorizado."; exit 0
fi
[ -n "${APPLE_TEAM_ID:-}" ] || falla "falta APPLE_TEAM_ID (el equipo de Apple Developer, por ejemplo N35DDQ394B)."
command -v xcodegen >/dev/null || falla "falta xcodegen (brew install xcodegen)."
command -v xcodebuild >/dev/null || falla "falta Xcode (xcodebuild)."

# 1. La cuenta de Apple ID tiene que estar iniciada en Xcode con ese equipo (de pago, no gratuito).
EQUIPOS="$(defaults read com.apple.dt.Xcode IDEProvisioningTeamByIdentifier 2>/dev/null || true)"
if ! printf '%s' "$EQUIPOS" | grep -q "teamID = \"\{0,1\}$APPLE_TEAM_ID\"\{0,1\};"; then
  falla "Xcode no tiene iniciada una cuenta de Apple ID con el equipo $APPLE_TEAM_ID.
       Abre Xcode > Ajustes > Cuentas, inicia sesión con el Apple ID de Apple Developer
       y comprueba que aparece el equipo $APPLE_TEAM_ID. Luego vuelve a ejecutar este script."
fi

# 2. Proyecto y archivo firmado para distribución.
xcodegen generate
rm -rf "$ARCHIVO"
EXTRA=()
[ -n "${LUNACUENTO_BUILD:-}" ] && EXTRA+=("CURRENT_PROJECT_VERSION=$LUNACUENTO_BUILD")
xcodebuild archive -project Lunacuento.xcodeproj -scheme Lunacuento -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVO" -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$APPLE_TEAM_ID" CODE_SIGN_STYLE=Automatic PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE" \
  ${EXTRA[@]+"${EXTRA[@]}"} \
  || falla "el archivo no se generó. Si el error habla de cuentas, perfiles o firma, revisa Xcode > Ajustes > Cuentas."

# 3. Revisión del archivo antes de subir.
APP="$ARCHIVO/Products/Applications/Lunacuento.app"
PL="$APP/Info.plist"
leer() { /usr/libexec/PlistBuddy -c "Print :$1" "$PL" 2>/dev/null || echo "(falta)"; }
ID="$(leer CFBundleIdentifier)"; VER="$(leer CFBundleShortVersionString)"; BUILD="$(leer CFBundleVersion)"
CIFRADO="$(leer ITSAppUsesNonExemptEncryption)"
echo "Bundle: $ID · versión $VER · build $BUILD · ITSAppUsesNonExemptEncryption=$CIFRADO"
[ "$ID" = "$BUNDLE" ] || falla "el bundle es $ID y debe ser $BUNDLE."
[ "$CIFRADO" = "false" ] || falla "ITSAppUsesNonExemptEncryption debe ser false."
[ -f "$APP/PrivacyInfo.xcprivacy" ] || falla "falta PrivacyInfo.xcprivacy dentro de la app."
[ -f "$APP/Assets.car" ] && [ "$(leer CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName)" = "AppIcon" ] \
  || falla "la app no lleva el AppIcon compilado."
codesign -dvv "$APP" 2>&1 | grep -E "^(Authority|TeamIdentifier)=" | head -3 || true

if [ "${LUNACUENTO_SOLO_ARCHIVO:-}" = "1" ]; then
  echo "Archivo listo en ios-nativo/$ARCHIVO (no se subió nada: LUNACUENTO_SOLO_ARCHIVO=1)."; exit 0
fi

# 4. Exportar y subir directamente a App Store Connect (destination=upload) con la cuenta de Xcode.
sed "s/__TEAM_ID__/$APPLE_TEAM_ID/" ExportOptions.plist > build/ExportOptions.plist
xcodebuild -exportArchive -archivePath "$ARCHIVO" -exportOptionsPlist build/ExportOptions.plist \
  -exportPath build/export -allowProvisioningUpdates \
  || falla "la subida falló. Revisa que la sesión de Xcode siga activa, que la app $BUNDLE exista en
       App Store Connect y que el build $BUILD no se haya subido antes (usa LUNACUENTO_BUILD=<n>)."
echo "Subido a App Store Connect: $BUNDLE $VER ($BUILD). Aparecerá en TestFlight tras el procesado de Apple."
