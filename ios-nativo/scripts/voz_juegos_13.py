#!/usr/bin/env python3
"""Clips de voz nuevos de la 1.3 para Jugar: los objetos ilustrados de Mates y los nombres "Pintar" y "Jugar".

Misma voz de la narración (ES Lizy, EN Deena, eleven_v4), AAC mono 64 kbps a −18 LUFS, bordes recortados.
Necesita ELEVENLABS_API_KEY en el entorno (nunca en el repo). Cada clip se graba una sola vez: el crudo queda en
~/lc-demo/voz-1.3/crudo y el gasto se suma a ~/lc-demo/voz-1.3/gasto.json (el mismo libro de voz_nico.py).
Uso: python3 ios-nativo/scripts/voz_juegos_13.py
"""
import base64, json, os, subprocess, urllib.request, urllib.error

AQUI = os.path.dirname(os.path.abspath(__file__))
VOZ = os.path.join(AQUI, "..", "Modulos", "Sources", "Juegos", "Resources", "Voz")
MANIFIESTO = os.path.join(AQUI, "..", "..", "docs", "juegos", "voz-manifiesto.json")
FUERA = os.path.expanduser("~/lc-demo/voz-1.3")
VOCES = {"es": "rrErIO88ehxTnspOjKvf", "en": "AxzMVtV7pDlw0UUh7wLx"}
TOPE = 4500
CLIPS = {
    "m-contar-banana": {"es": "¿Cuántas bananas hay?", "en": "How many bananas are there?"},
    "m-contar-zanahoria": {"es": "¿Cuántas zanahorias hay?", "en": "How many carrots are there?"},
    "m-contar-pelota": {"es": "¿Cuántas pelotas hay?", "en": "How many balls are there?"},
    "sec-pintar": {"es": "Pintar.", "en": "Paint."},
    "sec-jugar": {"es": "Jugar.", "en": "Play."},
}
RETIRADOS = ["m-contar-estrella", "m-contar-globo", "m-contar-flor"]

libro = f"{FUERA}/gasto.json"
gasto = json.load(open(libro))
manifiesto = json.load(open(MANIFIESTO))
for clave, textos in CLIPS.items():
    for idioma, texto in textos.items():
        crudo = f"{FUERA}/crudo/juegos-{clave}-{idioma}.mp3"
        if not os.path.exists(crudo):
            if gasto["creditos"] > TOPE: raise SystemExit("Tope de créditos de voz alcanzado")
            req = urllib.request.Request(
                f"https://api.elevenlabs.io/v1/text-to-speech/{VOCES[idioma]}/with-timestamps?output_format=mp3_44100_128",
                data=json.dumps(dict(text=texto, model_id="eleven_v4", language_code=idioma)).encode(),
                headers={"xi-api-key": os.environ["ELEVENLABS_API_KEY"], "Content-Type": "application/json"})
            try:
                with urllib.request.urlopen(req, timeout=120) as f:
                    costo = int(f.headers.get("character-cost", 0)); d = json.load(f)
            except urllib.error.HTTPError as e:
                raise SystemExit(f"ElevenLabs respondió {e.code}: {e.read().decode()[:200]}")
            open(crudo, "wb").write(base64.b64decode(d["audio_base64"]))
            gasto["creditos"] += costo; gasto["llamadas"] += 1
            json.dump(gasto, open(libro, "w"))
        destino = os.path.join(VOZ, idioma, clave + ".m4a")
        # recorta silencios de los bordes, deja 30 ms de aire y lleva a −18 LUFS
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", crudo, "-af",
                        "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.03,areverse,"
                        "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.03,areverse,"
                        "loudnorm=I=-18:TP=-1.5:LRA=11", "-ac", "1", "-ar", "44100", "-c:a", "aac", "-b:a", "64k", destino], check=True)
        dur = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", destino],
                             capture_output=True, text=True).stdout.strip()
        print(clave, idioma, dur, "s")
    manifiesto["clips"][clave] = textos
for clave in RETIRADOS:
    manifiesto["clips"].pop(clave, None)
    for idioma in VOCES:
        ruta = os.path.join(VOZ, idioma, clave + ".m4a")
        if os.path.exists(ruta): os.remove(ruta)
open(MANIFIESTO, "w").write(json.dumps(manifiesto, indent=1, ensure_ascii=False) + "\n")
print("gasto acumulado de voz:", gasto)
