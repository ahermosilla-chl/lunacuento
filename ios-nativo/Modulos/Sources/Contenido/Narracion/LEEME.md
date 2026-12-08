# Narración grabada (ElevenLabs, eleven_v4)

- Voces: **Lizy** (español) y **Deena** (inglés). Una página = un archivo `Narracion/<cuento>/<idioma>-<n>.m4a` (AAC 64 kbps mono).
- `narracion.json`: por cuento → idioma → página: `archivo`, `nombreGrabado` ("Emilia" / "Emma"), `voz`, `duracion` (s) y `palabras` [{palabra, inicio, fin}] en segundos, para iluminar palabra por palabra.
- Se grabó con el nombre por defecto. Si el nombre del niño es distinto de `nombreGrabado`, la app usa la voz del sistema (AVSpeechSynthesizer) como respaldo.
- Las palabras traen la puntuación pegada (p. ej. "—¿Quieres"); al iluminar, emparejar por orden con las palabras del texto, no por igualdad exacta.
