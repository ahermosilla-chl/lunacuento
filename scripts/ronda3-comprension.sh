#!/usr/bin/env bash
# Ronda 3 (autorizada el 2026-12-08): 37 dibujos (11 animales + 26 objetos) para el juego Comprensión.
# Se ejecuta en la Mac del dueño. Pide la clave de OpenAI sin mostrarla; no se guarda en ningún archivo.
# Solo genera lo que falta. Costo estimado ~US$2,9 con factor 1,5 (real ~US$2); tope US$3,5.
set -euo pipefail
cd "$(dirname "$0")/.."
unset OPENAI_API_KEY
read -rs -p "Pega tu clave NUEVA de OpenAI y presiona Enter: " OPENAI_API_KEY; echo
[ -n "$OPENAI_API_KEY" ] || { echo "No pegaste ninguna clave."; exit 1; }
export OPENAI_API_KEY
[ -d node_modules/sharp ] || npm install --no-audit --no-fund
python3 -c "import PIL" 2>/dev/null || python3 -m pip install -q --user pillow
echo "== Generando 37 dibujos (unos 8–12 min) =="
node scripts/generar-ilustraciones.mjs --solo juegos --reiniciar-gasto --tope 3.5 --factor-costo 1.5
echo "== Convirtiendo para la app iOS =="
python3 scripts/ios-imagenes.py
git add public/ilustraciones ios-nativo/Modulos/Sources/Contenido/Ilustraciones
git commit -m "Dibujos del juego Comprensión: 11 animales y 26 objetos (gpt-image-2) [skip ci]" || true
git push origin HEAD:claude/lunacuento-ios-demo2
echo "Listo. Avisa a Claude."
