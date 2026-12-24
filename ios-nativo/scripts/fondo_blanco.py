#!/usr/bin/env python3
"""Fichas de los juegos (animal-*.jpg e item-*.jpg): lleva su fondo crema a blanco puro.

Las ilustraciones venían sobre un crema liso (≈ #FEF6DE) que en la app se veía como un recuadro beige pegado
sobre cada tarjeta. No se genera ni se redibuja nada: es un balance de blancos por canal (cada canal se escala
para que el color del borde quede en 255) y se vuelve a guardar el JPEG. Las sombras suaves pasan a gris neutro.
Es idempotente (un borde ya blanco no cambia). Si se vuelven a exportar las ilustraciones desde la web, correr de nuevo:
    python3 ios-nativo/scripts/fondo_blanco.py
"""
import glob, os, subprocess
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
CARPETA = os.path.join(AQUI, "..", "Modulos", "Sources", "Contenido", "Ilustraciones")

for ruta in sorted(glob.glob(os.path.join(CARPETA, "animal-*.jpg")) + glob.glob(os.path.join(CARPETA, "item-*.jpg"))):
    dim = subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", ruta], capture_output=True, text=True).stdout.split()
    w, h = int(dim[-3]), int(dim[-1])
    crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                           capture_output=True, check=True).stdout
    a = np.frombuffer(crudo, dtype=np.uint8).reshape(h, w, 3).astype(np.float32)
    borde = np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3), a[:, :6].reshape(-1, 3), a[:, -6:].reshape(-1, 3)])
    fondo = np.percentile(borde, 5, axis=0)  # el tono más oscuro del borde también queda blanco
    if fondo.min() >= 253:
        print(os.path.basename(ruta), "ya es blanco")
        continue
    b = np.clip(a * (255.0 / (fondo - 1.5)), 0, 255).astype(np.uint8)
    tmp = ruta + ".tmp.jpg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-i", "-",
                    "-q:v", "2", "-pix_fmt", "yuvj444p", tmp], input=b.tobytes(), check=True)
    os.replace(tmp, ruta)
    print(os.path.basename(ruta), "fondo", fondo.round().tolist(), "→ blanco")
