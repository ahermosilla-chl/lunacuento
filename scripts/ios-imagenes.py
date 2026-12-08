"""Convierte las ilustraciones WebP de public/ilustraciones a JPEG para la app iOS (Xcode/UIKit lo leen sin sorpresas).
No genera nada con IA: solo reutiliza lo que ya está en el repo."""
import json, os
from PIL import Image
SRC, DST = "public/ilustraciones", "ios-nativo/Modulos/Sources/Contenido/Ilustraciones"
datos = json.load(open("ios-nativo/Modulos/Sources/Contenido/cuentos.json"))
nombres = []
for c in datos["cuentos"]:
    nombres += [(c["portada"], 672), (c["colorear"], 1200)] + [(p["imagen"], 1152) for p in c["paginas"]]
nombres += [(b["portada"], 672) for b in datos["pronto"]]
# Juego Comprensión: animales y objetos (docs/juegos/comprension-banco.json), solo si ya fueron generados
banco = json.load(open("docs/juegos/comprension-banco.json"))
for grupo in ("animales", "items"):
    for d in banco[grupo].values():
        if os.path.exists(f"{SRC}/{d['imagen']}-512.webp"):
            nombres.append((d["imagen"], 512))
os.makedirs(DST, exist_ok=True)
total = 0
for nombre, w in nombres:
    im = Image.open(f"{SRC}/{nombre}-{w}.webp").convert("RGB")
    out = f"{DST}/{nombre}.jpg"
    im.save(out, "JPEG", quality=84, optimize=True, progressive=False)
    total += os.path.getsize(out)
print(len(nombres), "imágenes,", round(total / 1e6, 1), "MB")

# Ilustración del cielo (hero de la web, 2304 px) para el módulo Diseno
import os
os.makedirs("ios-nativo/Modulos/Sources/Diseno/Imagenes", exist_ok=True)
Image.open(f"{SRC}/hero-inicio-2304.webp").convert("RGB").save(
    "ios-nativo/Modulos/Sources/Diseno/Imagenes/hero-inicio.jpg", "JPEG", quality=82, optimize=True)
print("hero-inicio.jpg listo")
