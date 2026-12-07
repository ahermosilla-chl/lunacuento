#!/usr/bin/env bash
# ESTRUCTURA PARA TESTFLIGHT. No se usa todavía: no firma ni sube nada hasta que el dueño lo autorice
# (requiere Apple Developer, US$99/año). Genera el .xcarchive y el .ipa solo si están las variables.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "${LUNACUENTO_TESTFLIGHT:-}" != "autorizado" ]; then
  echo "TestFlight sin autorizar: no se hace nada. (Ver docs/ios/DECISIONES.md)"; exit 0
fi
: "${APPLE_TEAM_ID:?Falta APPLE_TEAM_ID}"
xcodegen generate
xcodebuild archive -project Lunacuento.xcodeproj -scheme Lunacuento -destination 'generic/platform=iOS' \
  -archivePath build/Lunacuento.xcarchive DEVELOPMENT_TEAM="$APPLE_TEAM_ID" CODE_SIGN_STYLE=Automatic
sed "s/__TEAM_ID__/$APPLE_TEAM_ID/" ExportOptions.plist > build/ExportOptions.plist
xcodebuild -exportArchive -archivePath build/Lunacuento.xcarchive \
  -exportOptionsPlist build/ExportOptions.plist -exportPath build/export
# La subida (altool / xcrun notarytool no aplica; se usará una clave de App Store Connect) se agrega al autorizar.
echo "Exportado en build/export"
