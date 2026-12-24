#!/usr/bin/env python3
"""Narración 1.3: el niño de los cuentos se llama Nico.

Regraba con ElevenLabs (eleven_v4, Lizy en español y Deena en inglés) solo lo que cambió respecto de la
narración de la 1.2 y lo une a la grabación original en las pausas. Si la unión se nota en las medidas
(volumen o tono), o la página lleva indicaciones de carácter para los diálogos, regraba la página entera.

Uso:  ELEVENLABS_API_KEY=... python3 ios-nativo/scripts/voz_nico.py [--solo cuento:idioma:pagina] [--seco]
La clave se lee del entorno y no se escribe en ningún archivo. Las respuestas crudas se guardan fuera del
repositorio (~/lc-demo/voz-1.3/crudo) para no pagar dos veces la misma frase.
"""
import os, sys, json, base64, subprocess, difflib, re, urllib.request, urllib.error
import numpy as np

SR = 44100
REPO = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, check=True).stdout.strip()
CONT = f"{REPO}/ios-nativo/Modulos/Sources/Contenido"
BASE = "a833069"  # commit con la narración de la 1.2 (nombre grabado: Emilia / Emma)
FUERA = os.path.expanduser("~/lc-demo/voz-1.3")
CRUDO = f"{FUERA}/crudo"
TOPE = 4500  # créditos máximos para la voz en esta versión
VOCES = {"es": ("rrErIO88ehxTnspOjKvf", "Lizy", "Emilia"), "en": ("AxzMVtV7pDlw0UUh7wLx", "Deena", "Emma")}
os.makedirs(CRUDO, exist_ok=True)

# Carácter de los diálogos: (texto delante del cual va la indicación, indicación). Sin indicación = narradora.
N = "[warmly]"
CARACTER = {
 "la-lampara-de-la-luna": {
  2: {"es": [("—¿Quieres", "[softly]"), ("—preguntó.", N)], "en": [("\"Do you want", "[softly]"), ("she asked.", N)]},
  4: {"es": [("—La noche", "[whispers]"), ("—dijo Lía—.", N), ("Está llena", "[whispers]")],
      "en": [("\"The night", "[whispers]"), ("said Lía.", N), ("\"It's full", "[whispers]")]},
  5: {"es": [("—Ella cuida", "[whispers]"), ("—susurró Lía.", N)], "en": [("\"She looks", "[whispers]"), ("Lía whispered.", N)]},
  6: {"es": [("Buenas noches, Nico.", "[softly]")], "en": [("Good night, Nico.", "[softly]")]},
 },
 "tilo-y-las-moras": {
  1: {"es": [("—¡Son todas", "[excited]"), ("—decía,", N)], "en": [("\"They're all", "[excited]"), ("he said,", N)]},
  3: {"es": [("—Tengo muchas", "[sad]"), ("—suspiró Tilo—,", N), ("pero nadie", "[sad]")],
      "en": [("\"I have lots", "[sad]"), ("Tilo sighed,", N), ("\"but no one", "[sad]")]},
  6: {"es": [("—Compartir", "[happy]"), ("—dijo Tilo, riendo—.", N), ("Gracias, Nico.", "[chuckles] [happy]")],
      "en": [("\"Sharing", "[happy]"), ("Tilo said with a laugh.", N), ("\"Thank you, Nico.", "[chuckles] [happy]")]},
 },
 "el-dragon-que-no-podia-dormir": {
  2: {"es": [("—Si cierro", "[tired]"), ("—dijo Brasa—.", N), ("Y me da miedo", "[tired]")],
      "en": [("\"If I close", "[tired]"), ("said Brasa.", N), ("\"And the dark", "[tired]")]},
  3: {"es": [("—Tu fuego", "[softly]"), ("Una vez.", "[softly] [slowly]")], "en": [("\"Your fire", "[softly]"), ("Once.", "[softly] [slowly]")]},
  5: {"es": [("—Mira", "[whispers]"), ("—susurró Nico—.", N), ("Tu fuego se volvió", "[whispers]"), ("Brasa sonrió,", N), ("y apoyó", "[yawns]")],
      "en": [("\"Look,\"", "[whispers]"), ("whispered Nico.", N), ("\"Your fire turned", "[whispers]"), ("Brasa smiled,", N), ("and rested", "[yawns]")]},
  6: {"es": [("Los ojos", "[softly]"), ("Buenas noches, Brasa.", "[whispers]")], "en": [("Brasa's eyes", "[softly]"), ("Good night, Brasa.", "[whispers]")]},
 },
 "primer-dia-de-jardin": {
  4: {"es": [("—A mí también", "[softly]"), ("—dijo—.", N), ("Pero mira,", "[happy]")], "en": [("\"My heart", "[softly]"), ("he said.", N), ("\"But look,", "[happy]")]},
  6: {"es": [("—Mañana vuelvo", "[excited]")], "en": [("\"I'll come back", "[excited]")]},
 },
 "un-hermanito-en-casa": {
  2: {"es": [("—Es chiquito", "[whispers]"), ("—le susurró Nico a Miel—.", N), ("¿Y si ya", "[whispers]"), ("Y abrazó", N)],
      "en": [("\"He's tiny", "[whispers]"), ("Nico whispered to Miel.", N), ("\"What if", "[whispers]"), ("And he hugged", N)]},
  3: {"es": [("—¿Nos ayudas", "[softly]"), ("Nico se acercó", N)], "en": [("\"Will you help", "[softly]"), ("Nico tiptoed", N)]},
  5: {"es": [("—Te está", "[softly]"), ("—dijeron.", N)], "en": [("\"He's saying", "[softly]"), ("they said.", N)]},
 },
 "adios-chupete": {
  3: {"es": [("—Gracias por", "[softly]")], "en": [("\"Thank you for", "[softly]")]},
  6: {"es": [("Cerró los ojos", "[softly]")], "en": [("He closed", "[softly]")]},
 },
 "el-doctor-de-peluche": {
  2: {"es": [("—Tú vienes", "[whispers]"), ("—le susurró.", N)], "en": [("\"You're coming", "[whispers]"), ("he whispered.", N)]},
  3: {"es": [("—Primero revisamos", "[happy]")], "en": [("\"First we check", "[happy]")]},
 },
 "un-dia-gris": {
  2: {"es": [("—Estoy un poquito", "[sad]"), ("—dijo Nico.", N)], "en": [("\"I'm a little sad,\"", "[sad]"), ("said Nico.", N)]},
  3: {"es": [("—Esa va a ganar", "[excited]")], "en": [("\"That one will win,\"", "[excited]")]},
 },
 "el-columpio-de-dos": {
  3: {"es": [("—Yo me llamo Teo", "[softly]"), ("—dijo el otro niño,", N), ("—Yo me llamo Nico.", "[happy]")],
      "en": [("\"My name is Teo,\"", "[softly]"), ("said the other child,", N), ("\"I'm Nico.", "[happy]")]},
  4: {"es": [("—¡Tengo una idea!", "[excited]")], "en": [("\"I have an idea!\"", "[excited]")]},
 },
 "la-sonrisa-de-la-luna": {
  2: {"es": [("—¡Los dientes!", "[surprised]"), ("—dijo Nico.", N)], "en": [("\"My teeth!\"", "[surprised]"), ("said Nico.", N)]},
  6: {"es": [("Nico se metió", "[softly]")], "en": [("Nico climbed", "[softly]")]},
 },
}

libro = f"{FUERA}/gasto.json"
gasto = json.load(open(libro)) if os.path.exists(libro) else {"creditos": 0, "llamadas": 0}


def tts(clave, texto, idioma, **extra):
    ruta = f"{CRUDO}/{clave}.json"
    if not os.path.exists(ruta):
        if "--seco" in sys.argv: raise SystemExit(f"(seco) faltaría grabar {clave}: {texto[:70]}")
        if gasto["creditos"] > TOPE: raise SystemExit(f"Tope de {TOPE} créditos de voz alcanzado")
        cuerpo = dict(text=texto, model_id="eleven_v4", language_code=idioma, **{k: v for k, v in extra.items() if v})
        req = urllib.request.Request(
            f"https://api.elevenlabs.io/v1/text-to-speech/{VOCES[idioma][0]}/with-timestamps?output_format=mp3_44100_128",
            data=json.dumps(cuerpo).encode(), headers={"xi-api-key": os.environ["ELEVENLABS_API_KEY"], "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=180) as f:
                costo = int(f.headers.get("character-cost", 0)); d = json.load(f)
        except urllib.error.HTTPError as e:
            raise SystemExit(f"ElevenLabs respondió {e.code}: {e.read().decode()[:300]}")
        d["_costo"], d["_texto"] = costo, texto
        json.dump(d, open(ruta, "w"))
        gasto["creditos"] += costo; gasto["llamadas"] += 1
        json.dump(gasto, open(libro, "w"))
    d = json.load(open(ruta))
    mp3 = f"{CRUDO}/{clave}.mp3"
    open(mp3, "wb").write(base64.b64decode(d["audio_base64"]))
    return leer(mp3), d["alignment"]


def leer(ruta):
    crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(crudo, dtype=np.float32).copy()


def escribir(ruta, x):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "aac", "-b:a", "64k", ruta],
                   input=np.clip(x, -1, 1).astype(np.float32).tobytes(), check=True)


def energia(x, ms=10):
    n = int(SR * ms / 1000); m = len(x) // n
    return np.sqrt((x[: m * n].reshape(m, n) ** 2).mean(axis=1) + 1e-12), n


def bordes(x, umbral_db=-45, aire_ms=20):
    e, n = energia(x)
    v = np.where(20 * np.log10(e) > umbral_db)[0]
    aire = int(SR * aire_ms / 1000)
    return max(0, v[0] * n - aire), min(len(x), (v[-1] + 1) * n + aire)


def rms_voz(x):
    e, _ = energia(x, 20)
    v = e[20 * np.log10(e) > -40]
    return float(np.sqrt((v ** 2).mean())) if len(v) else 1e-6


def tono(x):
    n, paso, f0 = int(SR * 0.04), int(SR * 0.02), []
    for i in range(0, len(x) - n, paso):
        t = x[i:i + n]
        if np.sqrt((t ** 2).mean()) < 0.02: continue
        t = t - t.mean()
        ac = np.correlate(t, t, "full")[n - 1:]
        lo, hi = SR // 400, SR // 120
        k = lo + int(np.argmax(ac[lo:hi]))
        if ac[k] > 0.45 * ac[0]: f0.append(SR / k)
    return float(np.median(f0)) if f0 else 0.0


def valle(x, t0, t1):
    a, b = int(t0 * SR), max(int(t1 * SR), int(t0 * SR) + 882)
    e, n = energia(x[a:b], 5)
    return (a + (int(np.argmin(e)) + 0.5) * n) / SR if len(e) else (t0 + t1) / 2


def unir(*trozos, ms=8):
    f = int(SR * ms / 1000); fuera = []
    for t in trozos:
        t = t.copy()
        if len(t) > 2 * f: t[:f] *= np.linspace(0, 1, f); t[-f:] *= np.linspace(1, 0, f)
        fuera.append(t)
    return np.concatenate(fuera)


def silencio(s): return np.zeros(max(0, int(s * SR)), dtype=np.float32)


def palabras_de(al, desde=0.0):
    """Alineación por caracteres → [{palabra, inicio, fin}], sin las indicaciones entre corchetes."""
    fuera, act, ini, fin, dentro = [], "", None, None, False
    def cerrar():
        nonlocal act, ini
        if act: fuera.append({"palabra": act, "inicio": round(max(0.0, ini + desde), 3), "fin": round(max(0.0, fin + desde), 3)})
        act, ini = "", None
    for c, a, b in zip(al["characters"], al["character_start_times_seconds"], al["character_end_times_seconds"]):
        if c == "[": dentro = True; continue
        if c == "]": dentro = False; continue
        if dentro: continue
        if c.isspace(): cerrar()
        else:
            if ini is None: ini = a
            act, fin = act + c, b
    cerrar()
    return fuera


def con_caracter(texto, marcas):
    for delante, marca in marcas:
        if texto.count(delante) != 1: raise SystemExit(f"Indicación mal puesta: «{delante}» aparece {texto.count(delante)} veces en: {texto}")
        texto = texto.replace(delante, f"{marca} {delante}")
    return texto


def pagina_entera(clave, texto, marcado, idioma, objetivo, viejo):
    """Graba la página completa. Si las indicaciones dan un resultado raro, repite sin ellas."""
    for intento, t in (("c", marcado), ("s", texto)):
        if intento == "s" and marcado == texto: break
        x, al = tts(f"{clave}-{intento}", t, idioma)
        w = palabras_de(al)
        a, b = bordes(x)
        dur = (b - a) / SR
        ritmo = (dur / len(texto)) / (viejo["duracion"] / viejo["car"])
        ok = [p["palabra"] for p in w] == texto.split() and 0.6 <= ritmo <= 1.75
        if ok or intento == "s":
            w = palabras_de(al, -a / SR)
            y = x[a:b]; g = objetivo / rms_voz(y)
            return y * g, w, dict(modo="pagina" + ("" if intento == "c" and marcado != texto else "-sin-indicaciones") if marcado != texto else "pagina",
                                  ritmo=round(ritmo, 2), ajuste_db=round(20 * np.log10(g), 1), tono_hz=round(tono(y)), texto_igual=[p["palabra"] for p in w] == texto.split())
    raise SystemExit("no debería llegar aquí")


def empalme(clave, viejas, nuevas, W, orig, idioma):
    """Regraba solo los tramos que cambian, ampliados hasta la pausa más cercana a cada lado."""
    PAUSA = 0.2
    def borde(k): return k == 0 or k == len(viejas) or W[k]["inicio"] - W[k - 1]["fin"] >= PAUSA
    tramos = []
    for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, viejas, nuevas, autojunk=False).get_opcodes():
        if op == "equal": continue
        L = i1
        while not borde(L): L -= 1
        R = max(i2, i1 + 1) if i2 > i1 else i2
        while not borde(R): R += 1
        ns, ne = j1 - (i1 - L), j2 + (R - i2)
        if tramos and L <= tramos[-1][1]: tramos[-1] = (tramos[-1][0], R, tramos[-1][2], ne)
        else: tramos.append((L, R, ns, ne))
    trozos, palabras, t, cursor, kprev, medidas = [], [], 0.0, 0.0, 0, []
    resto = np.concatenate([orig[int(W[a]["inicio"] * SR):int(W[b - 1]["fin"] * SR)] for a, b in
                            zip([0] + [x[1] for x in tramos], [x[0] for x in tramos] + [len(viejas)]) if b > a] or [orig])
    for n, (L, R, ns, ne) in enumerate(tramos):
        c1 = valle(orig, W[L - 1]["fin"], W[L]["inicio"]) if L > 0 else 0.0
        c2 = valle(orig, W[R - 1]["fin"], W[R]["inicio"]) if R < len(viejas) else len(orig) / SR
        if L > kprev:
            trozo = orig[int(cursor * SR):int(c1 * SR)]
            palabras += [dict(palabra=w["palabra"], inicio=round(w["inicio"] - cursor + t, 3), fin=round(w["fin"] - cursor + t, 3)) for w in W[kprev:L]]
            trozos.append(trozo); t += len(trozo) / SR
        x, al = tts(f"{clave}-t{n}", " ".join(nuevas[ns:ne]), idioma, previous_text=" ".join(nuevas[:ns]), next_text=" ".join(nuevas[ne:]))
        a, b = bordes(x); y = x[a:b]
        g = rms_voz(resto) / rms_voz(y)
        medidas.append(dict(ajuste_db=round(20 * np.log10(g), 1), tono_nuevo=round(tono(y)), tono_original=round(tono(resto))))
        w = palabras_de(al, t - a / SR)
        if [p["palabra"] for p in w] != nuevas[ns:ne]: medidas[-1]["texto_distinto"] = True
        palabras += w
        pausa = max(0.0, (W[R]["inicio"] - c2) if R < len(viejas) else 0.0)
        antes = max(0.0, c1 - W[L - 1]["fin"] - 0.02) if L > 0 else 0.0
        trozos.append(y * g); t += len(y) / SR
        if R < len(viejas):
            hueco = max(0.12, W[R]["inicio"] - W[R - 1]["fin"] - pausa)
            trozos.append(silencio(hueco)); t += hueco
        cursor, kprev = c2, R
    if kprev < len(viejas):
        trozo = orig[int(cursor * SR):]
        palabras += [dict(palabra=w["palabra"], inicio=round(w["inicio"] - cursor + t, 3), fin=round(w["fin"] - cursor + t, 3)) for w in W[kprev:]]
        trozos.append(trozo)
    se_nota = any(abs(m["ajuste_db"]) > 2.5 or abs(m["tono_nuevo"] - m["tono_original"]) > 12 or m.get("texto_distinto") for m in medidas)
    return unir(*trozos), palabras, dict(modo="empalme", tramos=medidas, se_nota=se_nota)


def main():
    viejo_c = {c["id"]: c for c in json.loads(subprocess.run(["git", "show", f"{BASE}:ios-nativo/Modulos/Sources/Contenido/cuentos.json"], capture_output=True, text=True, check=True).stdout)["cuentos"]}
    viejo_n = json.loads(subprocess.run(["git", "show", f"{BASE}:ios-nativo/Modulos/Sources/Contenido/Narracion/narracion.json"], capture_output=True, text=True, check=True).stdout)
    nuevo_c = json.load(open(f"{CONT}/cuentos.json"))["cuentos"]
    narr = json.load(open(f"{CONT}/Narracion/narracion.json"))
    solo = sys.argv[sys.argv.index("--solo") + 1] if "--solo" in sys.argv else None
    informe = json.load(open(f"{FUERA}/informe.json")) if os.path.exists(f"{FUERA}/informe.json") else {}
    for c in nuevo_c:
        for idioma in ("es", "en"):
            _, voz, grabado = VOCES[idioma]
            origs = {}
            for i in range(1, 7):
                ruta = f"{FUERA}/original/{c['id']}/{idioma}-{i}.m4a"
                if not os.path.exists(ruta):
                    os.makedirs(os.path.dirname(ruta), exist_ok=True)
                    open(ruta, "wb").write(subprocess.run(["git", "show", f"{BASE}:ios-nativo/Modulos/Sources/Contenido/{viejo_n[c['id']][idioma][str(i)]['archivo']}"], capture_output=True, check=True).stdout)
                origs[i] = leer(ruta)
            objetivo = float(np.median([rms_voz(x) for x in origs.values()]))
            for i in range(1, 7):
                clave = f"{c['id']}-{idioma}-{i}"
                if solo and solo != f"{c['id']}:{idioma}:{i}": continue
                texto = c["paginas"][i - 1]["texto"][idioma]
                antes = viejo_c[c["id"]]["paginas"][i - 1]["texto"][idioma].replace("{n}", grabado)
                V = viejo_n[c["id"]][idioma][str(i)]; W = V["palabras"]
                marcas = CARACTER.get(c["id"], {}).get(i, {}).get(idioma, [])
                viejas, nuevas = antes.split(), texto.split()
                datos_viejos = dict(duracion=W[-1]["fin"] - W[0]["inicio"], car=len(antes))
                if not marcas and viejas == nuevas:
                    informe[clave] = dict(modo="original"); continue
                cambio = 1 - difflib.SequenceMatcher(None, viejas, nuevas, autojunk=False).ratio()
                if marcas or cambio > 0.5 or len(W) != len(viejas):
                    x, w, m = pagina_entera(clave, texto, con_caracter(texto, marcas), idioma, objetivo, datos_viejos)
                else:
                    x, w, m = empalme(clave, viejas, nuevas, W, origs[i], idioma)
                    if m["se_nota"] or [p["palabra"] for p in w] != nuevas:
                        m0 = m
                        x, w, m = pagina_entera(clave, texto, texto, idioma, objetivo, datos_viejos)
                        m["empalme_descartado"] = m0["tramos"]
                escribir(f"{CONT}/{V['archivo']}", x)
                narr[c["id"]][idioma][str(i)] = dict(archivo=V["archivo"], voz=voz, duracion=round(len(x) / SR, 2), palabras=w)
                informe[clave] = m
                print(clave, json.dumps(m, ensure_ascii=False))
    for c in narr.values():
        for l in c.values():
            for p in l.values(): p.pop("nombreGrabado", None)
    json.dump(narr, open(f"{CONT}/Narracion/narracion.json", "w"), ensure_ascii=False, separators=(",", ":"))
    informe["_gasto"] = gasto
    json.dump(informe, open(f"{FUERA}/informe.json", "w"), ensure_ascii=False, indent=1)
    print("gasto acumulado de voz:", gasto)


if __name__ == "__main__":
    main()
