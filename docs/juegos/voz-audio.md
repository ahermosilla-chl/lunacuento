# Voz de los juegos (ElevenLabs, siempre grabada)

Regla del dueño (2026-12-08): **en los juegos la voz es siempre ElevenLabs**; nunca la voz del sistema.
Voces: ES **Lizy** (`rrErIO88ehxTnspOjKvf`), EN **Deena** (`AxzMVtV7pDlw0UUh7wLx`), modelo `eleven_v4`, como en la narración de los cuentos.

## Archivos
`ios-nativo/Modulos/Sources/Juegos/Resources/Voz/<es|en>/<id>.m4a` (AAC mono 64 kbps, normalizados a -18 LUFS, recortados; 202 clips de Juegos + 79 de la 1.2 (letras, instrucciones y secciones; ver `docs/ios/voz-1.2.md`)).
Textos exactos por id: `docs/juegos/voz-manifiesto.json`.

## Ids y cómo se componen las frases
| Pregunta | Clips en orden |
|---|---|
| Comprensión (cualquiera) | `comp-<id de la pregunta>` (ej. `comp-come-3`, `comp-cuento-7`). Un solo clip. |
| Mates · contar | `m-contar-<estrella|manzana|globo|flor>` |
| Mates · sumar `a + b` | `m-cuanto-es`, `m-num-<a>`, `m-mas`, `m-fin-<b>` |
| Mates · restar `a − b` | `m-cuanto-es`, `m-num-<a>`, `m-menos`, `m-fin-<b>` |
| Mates · mayor | `m-mayor` |
| Mates · serie | `m-sigue` |
| Acierto | `fb-ok-1` … `fb-ok-4` (alternar) |
| Reintento tras error | `fb-reintento-1`, `fb-reintento-2` |

`m-num-N` (N = 0–20) dice el número con entonación de lista; `m-fin-N` lo dice con entonación de pregunta (solo para el último número de la frase). Reproducir en cola (AVQueuePlayer o encadenar al terminar cada clip) con ~60 ms de aire entre clips.

## Nombres
Las preguntas no llevan el nombre del niño (no se puede grabar un nombre arbitrario). En el banco de Comprensión se quitó `{n}`.

## Si cambia un texto
Regenerar solo ese clip (≈5–20 créditos) con la misma voz y recortarlo igual: loudnorm -18 LUFS, quitar silencio de bordes (-40 dB), AAC 64k mono 44,1 kHz.
