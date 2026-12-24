# Narración grabada (ElevenLabs, eleven_v4)

- Voces: **Lizy** (español) y **Deena** (inglés). Una página = un archivo `Narracion/<cuento>/<idioma>-<n>.m4a` (AAC 64 kbps mono).
- `narracion.json`: por cuento → idioma → página: `archivo`, `voz`, `duracion` (s) y `palabras` [{palabra, inicio, fin}] en segundos, para iluminar palabra por palabra.
- Desde la 1.3 el niño de los cuentos se llama **Nico** en los dos idiomas: no hay nombre personalizado ni voz del sistema. Una prueba exige que las 120 páginas tengan audio y que sus palabras sean las del texto.
- Regrabación de la 1.3: `ios-nativo/scripts/voz_nico.py` (solo las frases que cambian, unidas en las pausas; página entera si la unión se nota en las medidas o si la página lleva indicaciones de carácter para los diálogos).
- Las palabras traen la puntuación pegada (p. ej. "—¿Quieres"); al iluminar, se emparejan por orden con las palabras del texto.
