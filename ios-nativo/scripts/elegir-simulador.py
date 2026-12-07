#!/usr/bin/env python3
"""Elige un simulador disponible. Uso: elegir-simulador.py iphone|ipad  ->  imprime "UDID<TAB>nombre".
iPhone: el "iPhone NN Pro" más nuevo. iPad: el "iPad Pro 13-inch" más nuevo. Solo runtimes iOS >= 18."""
import json, re, subprocess, sys

tipo = sys.argv[1]
datos = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"]))
candidatos = []
for runtime, equipos in datos["devices"].items():
    m = re.search(r"iOS-(\d+)-(\d+)", runtime)
    if not m or int(m.group(1)) < 18:
        continue
    version = (int(m.group(1)), int(m.group(2)))
    for e in equipos:
        nombre = e["name"]
        if tipo == "iphone":
            mm = re.fullmatch(r"iPhone (\d+) Pro", nombre)
        else:
            mm = re.fullmatch(r"iPad Pro 13-inch.*", nombre)
        if mm:
            candidatos.append((version, int(mm.group(1)) if tipo == "iphone" else len(nombre), e["udid"], nombre))
if not candidatos:
    sys.exit(f"No hay simulador de {tipo} con iOS 18 o más")
candidatos.sort()
_, _, udid, nombre = candidatos[-1]
print(f"{udid}\t{nombre}")
