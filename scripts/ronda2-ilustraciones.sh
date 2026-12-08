#!/usr/bin/env bash
# Ronda 2 de ilustraciones (autorizada el 2026-12-08): 42 páginas + 4 portadas + 7 dibujos para colorear.
# Se ejecuta en la Mac del dueño. Pide la clave de OpenAI sin mostrarla; no se guarda en ningún archivo.
# Solo genera lo que falta (lo que ya existe se salta). Tope estimado 6 US$ con factor de costo 1,5.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -z "${OPENAI_API_KEY:-}" ]; then
  read -rs -p "Pega tu clave de OpenAI y presiona Enter: " OPENAI_API_KEY; echo
  export OPENAI_API_KEY
fi
[ -d node_modules/sharp ] || npm install --no-audit --no-fund
python3 -c "import PIL" 2>/dev/null || python3 -m pip install -q --user pillow
echo "== Generando (puede tardar 15–25 min) =="
node scripts/generar-ilustraciones.mjs --solo portadas,colorear,paginas --reiniciar-gasto --tope 6 --factor-costo 1.5
echo "== Convirtiendo para la app iOS =="
python3 scripts/ios-imagenes.py
git add public/ilustraciones ios-nativo/Modulos/Sources/Contenido/Ilustraciones ios-nativo/Modulos/Sources/Diseno/Imagenes
git commit -m "Ilustraciones de los 7 cuentos restantes, 4 portadas y 7 dibujos para colorear (gpt-image-2) [skip ci]" || true
git push origin HEAD:claude/lunacuento-ios-demo2
echo "Listo. Avisa a Claude para conectar los dibujos para colorear."
