#!/usr/bin/env python3
"""Música de la 1.3: convierte las piezas generadas (ElevenLabs Music) en bucles sin unión audible.

Uso: python3 ios-nativo/scripts/musica_13.py <carpeta con tema.mp3 inicio.mp3 cuento-dia.mp3 cuento-noche.mp3 nana.mp3>
Para cada bucle busca el par (inicio, fin) cuyo contenido espectral se parece más, funde 3 s el final sobre
el comienzo, iguala la sonoridad a OBJETIVO LUFS y codifica AAC mono con afconvert. Imprime las medidas.
No llama a ninguna API: solo procesa archivos locales.
"""
import json, os, subprocess, sys
import numpy as np

SR = 44100
OBJETIVO = -21.0  # LUFS integrados de todas las pistas (con −18 las más ralas chocaban con el techo de pico)
FUNDIDO = 3.0
AQUI = os.path.dirname(os.path.abspath(__file__))
SONIDOS = os.path.join(AQUI, "..", "Modulos", "Sources", "Diseno", "Resources", "Sonidos")
# nombre de entrada → (archivo del paquete, duración mínima del bucle en segundos; 0 = no es bucle)
PIEZAS = {
    "tema": ("tema_lunacuento", 0),
    "inicio": ("musica_inicio", 90),
    "cuento-dia": ("musica_cuento_dia", 150),
    "cuento-noche": ("musica_cuento_noche", 150),
    "nana": ("musica_nana", 150),
}


def leer(ruta):
    crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                           capture_output=True, check=True).stdout
    return np.frombuffer(crudo, dtype=np.float32).copy()


def escribir_wav(x, ruta):
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                          "-c:a", "pcm_s24le", ruta], stdin=subprocess.PIPE)
    p.communicate(x.astype(np.float32).tobytes())


def lufs(ruta):
    s = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", ruta, "-af", "ebur128=peak=true", "-f", "null", "-"],
                       capture_output=True, text=True).stderr.split("Summary:")[-1]
    val = lambda clave: float(s.split(clave)[1].split()[0])
    return {"I": val("I:"), "LRA": val("LRA:"), "pico": val("Peak:")}


def espectro(x, paso=2048):
    n = (len(x) - 4096) // paso
    v = np.hanning(4096)
    m = np.empty((n, 64), dtype=np.float32)
    bordes = np.unique(np.geomspace(4, 2048, 65).astype(int))
    for i in range(n):
        e = np.abs(np.fft.rfft(x[i * paso:i * paso + 4096] * v))
        m[i, :len(bordes) - 1] = [e[a:b].mean() for a, b in zip(bordes[:-1], bordes[1:])]
        m[i, len(bordes) - 1:] = 0
    return np.log1p(m * 50), paso


def recortar(x):
    """Quita el silencio inicial y la cola que se apaga (por debajo de −32 dB respecto de la mediana)."""
    v = SR // 2
    rms = np.array([np.sqrt(np.mean(x[i:i + v] ** 2)) for i in range(0, len(x) - v, v)])
    umbral = np.median(rms) * 10 ** (-12 / 20)
    vivos = np.where(rms > umbral)[0]
    return x[vivos[0] * v:(vivos[-1] + 1) * v]


def bucle(x, minimo):
    """Devuelve el bucle (de al menos `minimo` segundos) y las medidas de la unión."""
    m, paso = espectro(x)
    cps = SR / paso
    w = int(FUNDIDO * cps)
    mejor = None
    # el comienzo en los primeros segundos; el final, lo bastante lejos para cumplir la duración mínima
    for a in range(0, int(10 * cps), 2):
        A = m[a:a + w]
        for b in range(a + int((minimo + 0.5) * cps), len(m) - w - 1, 2):
            d = float(np.mean((A - m[b:b + w]) ** 2))
            if mejor is None or d < mejor[0]:
                mejor = (d, a, b)
    if mejor is None:
        raise SystemExit("La pieza es demasiado corta para un bucle de %d s" % minimo)
    d, a, b = mejor
    a, b, F = a * paso, b * paso, int(FUNDIDO * SR)
    y = x[a:b].copy()
    t = np.linspace(0, np.pi / 2, F)
    y[:F] = x[a:a + F] * np.sin(t) + x[b:b + F] * np.cos(t)  # potencia constante
    # medidas de la unión: nivel 2 s antes y 2 s después del punto de bucle, y del resto
    db = lambda s: 20 * np.log10(max(1e-7, float(np.sqrt(np.mean(s ** 2)))))
    antes, despues = db(y[-2 * SR:]), db(y[:2 * SR])
    v = SR
    por_segundo = np.array([db(y[i:i + v]) for i in range(0, len(y) - v, v)])
    union = np.concatenate([y[-3 * SR:], y[:3 * SR]])
    salto = float(np.max(np.abs(np.diff(union[3 * SR - 5:3 * SR + 5]))))
    return y, {"desde_s": round(a / SR, 2), "hasta_s": round(b / SR, 2), "duracion_s": round(len(y) / SR, 1),
               "distancia_espectral": round(d, 4), "nivel_antes_db": round(antes, 1), "nivel_despues_db": round(despues, 1),
               "salto_muestra": round(salto, 4), "p10_p90_db": [round(float(np.percentile(por_segundo, 10)), 1),
                                                                round(float(np.percentile(por_segundo, 90)), 1)]}


def main():
    origen, salida = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None
    informe = {}
    for nombre, (archivo, minimo) in PIEZAS.items():
        es_bucle = minimo > 0
        x = recortar(leer(os.path.join(origen, nombre + ".mp3")))
        med = {}
        if es_bucle:
            x, med = bucle(x, minimo)
        else:
            F = int(1.5 * SR)
            x[-F:] *= np.linspace(1, 0, F)
            med = {"duracion_s": round(len(x) / SR, 1)}
        tmp = os.path.join(origen, "_" + nombre + ".wav")
        escribir_wav(x, tmp)
        g = 10 ** ((OBJETIVO - lufs(tmp)["I"]) / 20)
        pico = float(np.max(np.abs(x))) * g
        if pico > 0.89:  # deja −1 dB de techo
            g *= 0.89 / pico
        x *= g
        escribir_wav(x, tmp)
        med.update(lufs(tmp))
        destino = os.path.join(SONIDOS, archivo + ".m4a")
        subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "80000", "-q", "127", tmp, destino], check=True)
        med["kb"] = os.path.getsize(destino) // 1024
        if salida:
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-b:a", "160k", os.path.join(salida, archivo + ".mp3")], check=True)
            if es_bucle:  # dos vueltas seguidas con la unión en medio, para oírla
                escribir_wav(np.concatenate([x[-12 * SR:], x[:12 * SR]]), tmp)
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-b:a", "160k",
                                os.path.join(salida, archivo + "__union-a-los-12s.mp3")], check=True)
        os.remove(tmp)
        informe[archivo] = med
        print(archivo, json.dumps(med, ensure_ascii=False))
    if salida:
        json.dump(informe, open(os.path.join(salida, "medidas.json"), "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
