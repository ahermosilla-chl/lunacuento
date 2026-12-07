"""Dibuja el ícono (1024, sin transparencia) y la luna de la pantalla de inicio de la app iOS. Mismo motivo que public/icon.svg."""
from PIL import Image, ImageDraw
A = "ios-nativo/Lunacuento/Assets.xcassets"
NOCHE, SOL, LUNA = (45, 40, 119), (255, 201, 77), (255, 248, 231)

def luna(tam, fondo=None, margen=0.0):
    s = 4; n = tam * s
    im = Image.new("RGBA", (n, n), fondo + (255,) if fondo else (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # creciente = círculo grande menos círculo desplazado
    m = Image.new("L", (n, n), 0); md = ImageDraw.Draw(m)
    r = n * 0.31
    cx, cy = n * 0.47, n * 0.53
    md.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    md.ellipse([cx - r * 0.62 + n * 0.17, cy - r * 0.62 - n * 0.13, cx + r * 0.62 + n * 0.17, cy + r * 0.62 - n * 0.13], fill=0)
    im.paste(Image.new("RGBA", (n, n), SOL + (255,)), (0, 0), m)
    for (x, y, rr) in ((0.74, 0.27, 0.035), (0.62, 0.17, 0.02), (0.82, 0.42, 0.018)):
        d.ellipse([n * (x - rr), n * (y - rr), n * (x + rr), n * (y + rr)], fill=LUNA + (255,))
    return im.resize((tam, tam), Image.LANCZOS)

luna(1024, NOCHE).convert("RGB").save(f"{A}/AppIcon.appiconset/icono-1024.png")
luna(240).save(f"{A}/LaunchLuna.imageset/luna@2x.png")
luna(360).save(f"{A}/LaunchLuna.imageset/luna@3x.png")
