# Operaciones iOS

## Cómo se prueba
- **Cada push** (`.github/workflows/ios.yml`): XcodeGen → compilar para simulador → pruebas unitarias. Unos 10 min. Sin capturas.
- **Capturas** (iPhone 16 Pro e iPad Pro 13", claro y noche + arranque): solo con *Run workflow* (`workflow_dispatch`, casilla "capturas") o con `[capturas]` en el mensaje del último commit. Se publican en la rama `ios-capturas` y se comentan en el PR.
- **Ver el resultado desde la sesión**: `gh api repos/ahermosilla-chl/lunacuento/actions/runs?branch=<rama>` y `.../jobs`; los registros están en el artefacto `registros-ios`.
- **Solo lo tocado** (solo en Mac; en la nube la verificación es el CI): `ios-nativo/scripts/gate.sh --only diseno,contenido`.

| Módulo | Comprobación (`gate.sh --only`) |
|---|---|
| contenido | `ContenidoTests`: JSON, 6 páginas ES/EN, ilustraciones, textos |
| diseno | `DisenoTests`: fuentes, paleta claro/noche, cielo |
| lector | `LectorTests` (F1): páginas, umbral del gesto, temporizador |
| dibujo | `DibujoTests` (F2): relleno por píxeles, herramientas |
| puzzle | `PuzzleTests` (F3): piezas, encaje, progreso |
| juegos | `JuegosTests`: sesión de preguntas (puntaje, reintento, estrellas guardadas) y generador de Mates (rangos, una sola correcta, distractores) |
| dormir | `DormirTests` (1.2): síntesis de sonidos, bucles, temporizador y fundido |
| compras | `AccesoTests` (1.2): mapa de acceso gratis, y compra con `SKTestSession` |
| app | compila la app para simulador |
| web | `npm run lint` + `npm run build` |

## Cierre de fase en la Mac (opcional)
Solo cuando el dueño esté en casa y quiera sentir el gesto. **No es requisito para fusionar**: el CI en la nube es la puerta.
```bash
brew install xcodegen   # una vez
cd ios-nativo && ./scripts/mac-gate.sh
```
Genera el proyecto, compila, corre las pruebas y abre el simulador en iPad Pro 13" con la app instalada para probar el gesto de pasar página.

## TestFlight
Lo sube el dueño desde su Mac, con la cuenta de Apple ID iniciada en Xcode. Para la **1.3 (6)**, desde la raíz del repo:

```bash
unset LUNACUENTO_BUILD
```

```bash
LUNACUENTO_TESTFLIGHT=autorizado APPLE_TEAM_ID=N35DDQ394B ios-nativo/scripts/testflight.sh
```

El `unset` va antes para que el build sea el de `project.yml` (6) y no uno heredado de la terminal. Para revisar el archivo sin subir nada, añade `LUNACUENTO_SOLO_ARCHIVO=1`.

## Registro de builds
| Fecha | Fase / commit | Resultado | Notas |
|---|---|---|---|
| 2026-12-07 | F0 · `068f339` | verde (~13 min) | primera compilación en macOS |
| 2026-12-07 | F0 · `85f6320` | verde | texto de ayuda, calentamiento del simulador |
| 2026-12-07 | F0 · `1c60cde` | verde | ajustes de auditoría, cielo con la ilustración |
| 2026-12-07 | F0 · `2cb839c` | verde en el 3.er intento (~25 min con capturas) | encabezado legible, arranque real. Los 2 primeros intentos se cancelaron a los 15 min sin runner de macOS (cola de GitHub), sin ejecutar pasos: relanzar con `gh api -X POST repos/<repo>/actions/runs/<id>/rerun` |
| 2026-12-07 | F0 · PR #9 fusionado con rebase | — | main en `56e6b0d` |
| 2026-12-10 | 1.2 · PR #17, #15, #16, #20 (PR 7), #21 (PR 8) | gate local OK; CI verde en #17 y #21 | pruebas de música más robustas; síntesis y motor de Dormir con fin garantizado |
| 2026-12-10 | 1.2 · PR #22–#28 (PR 9, 10–11, 12, 13, 14, 3–4, 6, 5) | gate local OK por módulo; CI verde en `994e3cf` (PR 5) | Hora de dormir, Memorice, Letras, LienzoPencil en Diseno, Mi biblioteca, Ajustes. Las corridas intermedias se cancelaron por concurrencia (gana la última) |
| 2026-12-10 | 1.2 · PR #29 (uso sin leer) | gate local OK | fondos decorados, manito, nombres e instrucciones hablados |
| 2026-12-10 | 1.2 · PR #32–#36 (compra única, enlaces legales, voz "Puzle", build 5 sin regla de la 1.0, `.storekit` USA) | gate local OK (`compras,app` y módulos tocados) | acceso completo solo por la compra `lunacuento_completo` |
| 2026-12-11 | **1.2 (5) · `fe7e247`, etiqueta `v1.2-build5`** | **aprobada por Apple y publicada el 11-dic-2026** | primera versión pública (la 1.0 de pago se retiró de revisión sin venderse). Ficha: https://apps.apple.com/cl/app/lunacuento/id6845275845 |
| 2026-12-24 | **1.3 (6)** · rama `claude/lunacuento-ios-1.3` | gate local y CI: ver la nota del PR | Nico, inicio a pantalla completa, sin pestañas, modo dormir con nana y treinta lunas, música nueva. **Sin subir a TestFlight ni enviar a revisión** |

### Notas de la 1.2

- **Módulos viejos en DerivedData.** En la Mac, las pruebas a veces tomaban una copia vieja de un módulo (`Build/Products/Debug-iphonesimulator/<Modulo>.swiftmodule`) en vez del framework recién compilado. El síntoma es un "has no member …" en un método que sí existe. Desde la 1.2, `gate.sh` borra esas copias antes de compilar (Xcode las regenera).
- **`ipad.sh` e `iphone.sh`.** Ahora consideran solo los dispositivos físicos: `devicectl` también lista los simuladores, y con un iPad y un simulador de iPad el script pedía elegir y fallaba sin terminal.
- **Voz de la 1.2.** Los 79 clips (letras, instrucciones y nombres de secciones) están en `docs/ios/voz-1.2.md`. Mientras no lleguen, la app no dice nada en esos puntos.
