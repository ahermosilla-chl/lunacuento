"""Genera las fuentes estáticas (Baloo 2 y Nunito) para la app iOS a partir de las variables de Google Fonts (OFL).
Uso: python3 scripts/ios-fuentes.py <Baloo2[wght].ttf> <Nunito[wght].ttf>"""
import sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools import subset

ORDEN = {"Medium": 500, "SemiBold": 600, "Bold": 700, "Regular": 400, "ExtraBold": 800}
JOBS = [(sys.argv[1], "Baloo2", "Baloo 2", ["Medium", "SemiBold", "Bold"]),
        (sys.argv[2], "Nunito", "Nunito", ["Regular", "SemiBold", "Bold", "ExtraBold"])]
OUT = "ios-nativo/Modulos/Sources/Diseno/Fuentes"
for src, ps, fam, pesos in JOBS:
    for p in pesos:
        f = TTFont(src)
        inst = instancer.instantiateVariableFont(f, {"wght": ORDEN[p]}, inplace=False)
        n = inst["name"]
        for rec in list(n.names):
            if rec.nameID in (1, 2, 3, 4, 6, 16, 17, 21, 22, 25):
                n.removeNames(nameID=rec.nameID)
        full = f"{fam} {p}"
        for nid, val in ((1, full), (2, "Regular"), (3, f"{ps}-{p}"), (4, full), (6, f"{ps}-{p}")):
            n.setName(val, nid, 3, 1, 0x409)
            n.setName(val, nid, 1, 0, 0)
        opt = subset.Options(); opt.layout_features = ["*"]; opt.name_IDs = ["*"]; opt.notdef_outline = True
        sub = subset.Subsetter(opt)
        sub.populate(unicodes=list(range(0x20, 0x17F)) + list(range(0x2010, 0x2050)) + [0x20AC, 0x2122, 0x2190, 0x2192])
        sub.subset(inst)
        inst.save(f"{OUT}/{ps}-{p}.ttf")
        print(f"{ps}-{p}.ttf")
