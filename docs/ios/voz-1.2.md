# Voz grabada de la 1.2: lista de clips

Frases nuevas de la 1.2: las letras, las instrucciones de cada juego y los nombres de las secciones. Antes este archivo se iba a llamar `voz-letras.md`; se renombró porque reúne todas las frases.

**Estado (2026-12-10):** los 79 clips están generados y en el repo (ES Lizy, EN Deena, `eleven_v4`, AAC mono 64 kbps, −18 LUFS, bordes recortados). Las letras se leyeron por su nombre ("Ele de Luna", "Ka de koala"; en inglés "L, for Luna") para que la voz no deletree raro; los textos exactos están en `docs/juegos/voz-manifiesto.json`.

**Reglas**

- Solo voz grabada (ElevenLabs), con la misma voz de la narración. Sin `AVSpeechSynthesizer` ni voz del sistema.
- Si falta un clip, no suena nada y queda un log (`Logger`, categoría `VozJuegos`).
- Los clips los genera el auditor (Claude chat) y los entrega en el repo.

**Archivos**

- Ruta: `ios-nativo/Modulos/Sources/Juegos/Resources/Voz/es/<id>.m4a` y `…/Voz/en/<id>.m4a`.
- El id es el mismo en los dos idiomas.
- Formato: `.m4a` (AAC), mono. Que el clip empiece y termine sin silencio largo: la app agrega 60 ms de aire entre clips.
- Para comprobar qué falta, en Swift: `VozGrabada.faltantes([ids], idioma: .es)`.

## 1. Letras: "L de Luna" (54 clips: 27 ES + 26 EN)

Lee el texto tal cual, con la letra dicha por su nombre ("ele de Luna").

- Las letras sin palabra en los cuentos llevan una palabra simple y no tienen ilustración (columnas "—").
- La Ñ no tiene clip en inglés: el alfabeto inglés no la incluye.
- Las palabras están en `Modulos/Sources/Juegos/Letras.swift` (`PalabraLetra`); una prueba verifica que cada palabra empiece con su letra.

| id | Texto ES | Texto EN | Ilustración ES | Ilustración EN |
|---|---|---|---|---|
| `let-a` | A de abeja | A for apple | animal-abeja | item-manzana |
| `let-b` | B de banana | B for bee | item-banana | animal-abeja |
| `let-c` | C de conejo | C for cat | animal-conejo | animal-gato |
| `let-d` | D de dragón | D for dog | portada-dragon-que-no-podia-dormir | animal-perro |
| `let-e` | E de estrella | E for egg | — | — |
| `let-f` | F de flor | F for fish | — | animal-pez |
| `let-g` | G de gato | G for goat | animal-gato | — |
| `let-h` | H de hueso | H for honey | item-hueso | item-miel |
| `let-i` | I de isla | I for igloo | — | — |
| `let-j` | J de jabón | J for juice | item-jabon | — |
| `let-k` | K de koala | K for kite | — | — |
| `let-l` | L de Luna | L for Luna | portada-lampara-de-la-luna | portada-lampara-de-la-luna |
| `let-m` | M de manzana | M for monkey | item-manzana | animal-mono |
| `let-n` | N de nido | N for nest | item-nido | item-nido |
| `let-enie` | Ñ de ñandú | — (no hay Ñ en inglés) | — | — |
| `let-o` | O de oso | O for octopus | animal-oso | — |
| `let-p` | P de perro | P for pacifier | animal-perro | portada-adios-chupete |
| `let-q` | Q de queso | Q for queen | item-queso | — |
| `let-r` | R de ratón | R for rabbit | animal-raton | animal-conejo |
| `let-s` | S de semillas | S for scarf | item-semillas | item-bufanda |
| `let-t` | T de Tilo | T for Tilo | portada-tilo-y-las-moras | portada-tilo-y-las-moras |
| `let-u` | U de uva | U for umbrella | — | item-paraguas |
| `let-v` | V de vaca | V for violin | animal-vaca | — |
| `let-w` | W de wafle | W for whale | — | — |
| `let-x` | X de xilófono | X for xylophone | — | — |
| `let-y` | Y de yoyó | Y for yo-yo | — | — |
| `let-z` | Z de zanahoria | Z for zebra | item-zanahoria | — |

## 2. Instrucciones al entrar a cada juego (8 clips: 4 ES + 4 EN)

Suenan al abrir el juego, como en Mates y Comprensión. Deben ser cortas y en un tono cálido.

| id | Texto ES | Texto EN | Dónde suena |
|---|---|---|---|
| `mem-instruccion` | Busca las parejas iguales. | Find the matching pairs. | Memorice |
| `let-instruccion` | Sigue la línea con el dedo. | Follow the line with your finger. | Letras |
| `puz-instruccion` | Arrastra las piezas a su lugar. | Drag the pieces into place. | Puzzle (al empezar a armar) |
| `dib-instruccion` | Elige un color y pinta. | Pick a color and paint. | Dibujo (al abrir una lámina) |

## 3. Nombres de secciones (18 clips: 9 ES + 9 EN)

Suenan al tocar una pestaña o una tarjeta de la vista infantil; después se abre la sección. Leer solo la palabra.

| id | Texto ES | Texto EN | Dónde |
|---|---|---|---|
| `sec-inicio` | Inicio | Home | Pestaña |
| `sec-cuentos` | Cuentos | Stories | Pestaña y tarjeta de Inicio |
| `sec-puzzle` | Puzzle (grabado como "Puzle.": con "Puzzle" la voz ES lo decía en inglés; regrabado el 11-dic) | Puzzle | Pestaña y tarjeta |
| `sec-dibujo` | Dibujo | Drawing | Pestaña y tarjeta |
| `sec-juegos` | Juegos | Games | Pestaña |
| `sec-mates` | Mates | Math | Tarjeta (Inicio y Juegos) |
| `sec-comprension` | Comprensión | Quiz | Tarjeta (Inicio y Juegos) |
| `sec-memorice` | Memorice | Memory | Tarjeta de Juegos |
| `sec-letras` | Letras | Letters | Tarjeta de Juegos |

Lo de adultos (Ajustes, Hora de dormir, portón) no lleva voz.

## Totales

| Grupo | ES | EN |
|---|---|---|
| Letras | 27 | 26 |
| Instrucciones | 4 | 4 |
| Secciones | 9 | 9 |
| **Total** | **40** | **39** |

Los aciertos al terminar Memorice y cada letra reutilizan los clips que ya existen: `fb-ok-1` … `fb-ok-4`.
