# Plan de la versión 1.2 (iOS)

> Plan aprobado por el dueño el 10-dic-2026, con los ajustes de la sección "Ajustes del dueño". La 1.0 (build 2) está en revisión de Apple.
> Reglas: ciclo corto de `CLAUDE.md` (un objetivo y un PR por prompt, ≤30 min), `gate.sh --only <módulos>` y CI en la nube.
> Sin red, sin SDK de terceros, sin créditos de OpenAI ni ElevenLabs.

## Ajustes del dueño (10-dic-2026)

1. **Ramas.**
   - `claude/lunacuento-ios-demo2` queda **congelada en la 1.0 (build 2)**, solo para arreglos que pida la revisión de Apple.
   - Toda la 1.2 se hace en **`claude/lunacuento-ios-1.2`**, creada desde demo2 en el commit del plan.
2. **Audio en segundo plano de la 1.0.** Comprobado en el código; aún no en un dispositivo.
   - **La sesión de audio queda en `.playback` durante el lector.**
     - La narración y la música llaman a `PreparacionSesionPublica.preparar()`.
     - `PreparacionSesion` pone `.playback` y comenta "sigue con la pantalla bloqueada: noche de cuentos".
     - `UIBackgroundModes: [audio]` está declarado.
     - Nada pausa el audio al pasar a segundo plano: no hay `scenePhase`, `didEnterBackground` ni `willResignActive`.
   - **Con la pantalla bloqueada sigue sonando:**
     - la música del lector (`AVAudioEngine`);
     - la página narrada en curso (`AVAudioPlayer` o `AVSpeechSynthesizer`).
   - **No está garantizado el paso a la página siguiente.** `alTerminar` pone `solicitud = .adelante` en estado de SwiftUI y la narración de la nueva página arranca desde la vista. Con la escena en segundo plano, SwiftUI puede no procesar ese cambio hasta volver. Así que la música sigue, pero la narración puede quedarse en la página actual.
   - **Conclusión:** sí hay audio real que continúa (música y página en curso), y eso justifica el modo de fondo ante la guía 2.5.4. Hay que probarlo en un dispositivo.
   - **Plan B si Apple rechaza por 2.5.4:** un arreglo de la 1.0 que quita `UIBackgroundModes` (build 3 de la 1.0, en demo2). En ese caso la 1.2 renumera sus builds a partir de 4.
   - **No se toca demo2 todavía.**
3. **Sin edad en Memorice ni Letras.**
   - Selector de nivel **fácil / medio / difícil**, como `NivelComprension`.
   - En Memorice: 4, 6 y 8 pares.
   - En Letras:
     - fácil: tolerancia amplia y flecha siempre visible;
     - medio: tolerancia normal;
     - difícil: sin flecha tras el primer trazo.
   - No se pide ni se guarda la edad.
4. **Orden de los PR:**
   - 1 y 2;
   - Dormir (7–9);
   - Memorice (10–11);
   - Letras (12–14);
   - al final Mi biblioteca, Ajustes y la prueba de puzzles (3–6);
   - cierre (15).

   Si no alcanza el tiempo, **Mi biblioteca y Ajustes pasan a la 1.3**.

**Ajustes menores:**
- **Voz de Letras: solo voz grabada (ElevenLabs), sin `AVSpeechSynthesizer`** (decisión del dueño, 10-dic-2026). Se mantiene la regla de `DECISIONES.md` para todos los juegos.
  - Los clips los genera el auditor (Claude chat) con la voz de la narración y los entrega antes del PR 14.
  - Si faltan al llegar al PR 14, la vista no lee nada, como Juegos hoy.
- En el PR 9, "Buenas noches, {nombre}" **reutiliza el texto (`reader.goodnight`) y el estilo** de la pantalla de buenas noches del modo dormir del lector. Se extrae a un componente compartido en vez de copiarlo.

## 0. Estado de partida (revisado en el código, 10-dic-2026)

Tres puntos del encargo cambian al mirar el código:

- **Puzzles y láminas ya cubren los 10 cuentos.**
  - `CatalogoPuzzle.imagenes()` ofrece la portada y las 6 páginas de cada cuento, es decir, 70 imágenes. Las 10 portadas y las 60 páginas están en `Contenido/Ilustraciones`.
  - `laminas.json` tiene 25 láminas. Diez son de los cuentos: luna, tilo, dragón, jardín, hermanito, chupete, doctor, lluvia (un día gris), columpio y sonrisa.
  - La mejora queda en **comprobar y fijarlo con una prueba**, no en añadir imágenes (PR 6).
- **`AccesoPuzzles.swift` no está vacío.** Contiene `CatalogoPuzzle`, que usan `SelectorPuzzleView`, `RaizView` y `PuzzleTests`. Hay que **mover su contenido** a `CatalogoPuzzle.swift` y luego borrar el archivo; borrarlo sin más rompe la compilación.
- **"Mi biblioteca" no existe en iOS.**
  - `Contenido/Biblioteca.swift` solo carga `cuentos.json`.
  - `AlmacenProgreso` guarda la página y el último cuento. No guarda favoritos ni leídos, y borra el progreso al terminar.
  - Hay que crear el modelo (favoritos y leídos) antes de la pantalla.

Otros datos útiles:

- El audio en segundo plano ya está declarado: `UIBackgroundModes: [audio]` en `project.yml`.
- `MusicaFondo` ya usa un `AVAudioEngine` propio con `PreparacionSesion`.
- El sonido on/off ya existe (`Sonidos.claveAjuste = "lc_sound"`).
- El portón para adultos ya existe (`Diseno/PortonAdultos.swift`) y hoy solo se usa en la galería de dibujos.
- PencilKit vive en `Dibujo` (`LienzoPencil`, `ZoomLienzo`). `Juegos` no depende de `Dibujo`.
- Voz existente: 101 audios en `Juegos/Resources/Voz/{es,en}` (Comprensión y Mates) y la narración de los 10 cuentos. No hay voz grabada de letras ni de palabras sueltas.
- Peso actual del `.app` (archivo build 2): **37 MB**.

## 1. Dónde entra cada cosa en la navegación

Hoy hay 5 pestañas: Inicio, Cuentos, Puzzle, Dibujo y Juegos. En iPhone una sexta pestaña crea el menú "Más", que es mala experiencia para un niño. **No se añaden pestañas.**

| Qué | Dónde | Motivo |
|---|---|---|
| **Memorice** | Tarjeta en **Juegos** (junto a Mates y Comprensión) | Es un juego con partidas y progreso, como los otros dos. Reusa `Sesion`, `Voz` y la celebración del módulo. |
| **Letras** | Tarjeta en **Juegos** | Es una actividad de aprendizaje por rondas, como Mates. La rejilla pasa de 2 a 4 tarjetas (2×2 en iPad, columna en iPhone). |
| **Sonidos para dormir** | Tarjeta grande **"Hora de dormir"** en **Inicio** y botón de luna en la cabecera de **Cuentos** | Lo usa el adulto al acostar al niño, cerca de los cuentos y del modo dormir. No es un juego: en Juegos daría energía al momento equivocado. |
| **Mi biblioteca** | Dentro de **Cuentos**: botón "Mi biblioteca" en la cabecera del estante, que abre una pantalla con Sigue leyendo, Favoritos y Leídos | Son cuentos y no hace falta otra pestaña. Inicio sigue mostrando solo "Sigue leyendo". |
| **Ajustes para adultos** | Botón de engranaje pequeño en la cabecera de **Inicio**, que abre primero el **portón** | Fuera del alcance del niño; mismo patrón que la galería de dibujos. |

Módulos nuevos del paquete:

- **`Dormir`** (depende de `Diseno` y `Contenido`): motor y pantalla de sonidos. Se separa porque tiene su propia sesión de audio y sus pruebas, y para que `gate.sh --only dormir` sea barato.
- **Memorice y Letras van dentro de `Juegos`**. Letras necesita el lienzo PencilKit; por eso `LienzoPencil` se mueve a `Diseno` (PR 13) y `Juegos` no pasa a depender de `Dibujo`.

## 2. PRs en orden

Cada PR es un objetivo de ≤30 min con commits pequeños. Pruebas con `gate.sh --only …`; si se tocan vistas, también `app`. Los textos nuevos van en `Contenido/Localizable.xcstrings` (ES y EN), editados a mano. **Nunca** se ejecuta `scripts/exportar-contenido-ios.mjs`.

Tabla de `gate.sh` (se actualiza en el PR 1):

- se quita `compras`;
- se añade `dormir | pruebas DormirTests (síntesis, bucles, temporizador y fundido)`;
- `juegos` pasa a incluir Memorice y Letras.

### Limpieza y base

**PR 1 · Limpieza, versión 1.2 y gate**
- Borrar `Modulos/Sources/Compras/` y su producto y target en `Package.swift`, y la dependencia en `project.yml` si la hay.
- Mover `ImagenPuzzle` y `CatalogoPuzzle` de `AccesoPuzzles.swift` a `CatalogoPuzzle.swift`, sin cambios, y borrar `AccesoPuzzles.swift`.
- `MARKETING_VERSION: "1.2"` y `CURRENT_PROJECT_VERSION: "3"` en `project.yml`.
- Tabla de `gate.sh` actualizada y entrada `dormir` preparada.
- Pruebas: las de Puzzle sin cambios.
- Gate: `--only puzzle,app`.

**PR 2 · `docs/AUDITORIA-IOS.md` reescrita para el modelo de US$4,99**
- Fuera Compras, StoreKit, "Biblioteca completa" y candados.
- Nueva sección "Modelo de pago al descargar": sin compras dentro de la app, sin anuncios, sin enlaces externos en vistas infantiles y portón para lo sensible.
- Marcar lo ya cumplido en F0–F4 y en la 1.0.
- Añadir secciones vacías para Dormir, Memorice, Letras, Mi biblioteca y Ajustes.
- Solo documentación, sin gate (`[skip ci]`).

### Mejoras

**PR 3 · Modelo de Mi biblioteca (`Contenido`)**
- `AlmacenBiblioteca` en UserDefaults: `favoritos: Set<String>`, `leidos: Set<String>`, `alternarFavorito` y `marcarLeido`.
- `AlmacenProgreso.terminar` también marca el cuento como leído.
- Pruebas con `UserDefaults(suiteName:)` propio:
  - favorito sí/no;
  - leído al terminar;
  - ids de cuentos inexistentes ignorados;
  - "borrar todo".
- Gate: `--only contenido`.

**PR 4 · Pantalla Mi biblioteca y botón de favorito**
- Pantalla con las secciones Sigue leyendo, Favoritos y Leídos, con portadas grandes y estado vacío ilustrado.
- Botón de corazón de ≥44 pt en la pantalla final del lector y en el lector. VoiceOver dice "Favorito, activado o desactivado".
- Entrada desde la cabecera de Cuentos.
- Pruebas: Lector, que guarde el favorito.
- Gate: `--only lector,app`.

**PR 5 · Ajustes para adultos**
- Pantalla detrás de `PortonAdultos`:
  - cambiar el nombre (mismo `@AppStorage("nombre")`, con un límite de largo);
  - sonido on/off (`lc_sound`, que también apaga `MusicaFondo`);
  - borrar progreso, con confirmación.
- "Borrar progreso" borra la lectura, los favoritos y leídos, el progreso de Puzzle, Memorice y Letras, y pregunta aparte si borrar también "Mis dibujos".
- Engranaje en Inicio.
- Pruebas (Contenido): `Restablecer.todo(defaults:)` deja vacías todas las claves conocidas y no toca otras.
- Gate: `--only contenido,diseno,app`.

**PR 6 · Puzzles y láminas de los 10 cuentos (comprobar)**
- Pruebas nuevas:
  - cada cuento del catálogo tiene ≥1 puzzle (`CatalogoPuzzle`);
  - cada cuento tiene ≥1 lámina en `laminas.json`, con un mapa explícito cuento → lámina.
- Si el selector no agrupa por cuento, agrupar por cuento con su título.
- No se genera nada.
- Gate: `--only puzzle,dibujo`.

### Sonidos para dormir

**PR 7 · Síntesis de los 5 sonidos (`Dormir`, sin vista)**
- Generadores puros, sembrados y deterministas:
  - lluvia: ruido rosa filtrado con gotas;
  - grillos: chirridos AM a ~4 kHz en ráfagas;
  - mar: ruido marrón con envolvente lenta de olas de 8–12 s;
  - ruido blanco: filtrado suave, no blanco puro;
  - caja de música: una nana propia en pentatónica con timbre de campana. No es una melodía con derechos.
- Cada uno se renderiza como un bucle de 20–30 s con fundido cruzado en la costura, en memoria y no en el bundle: **+0 MB**.
- Pruebas:
  - sin NaN;
  - pico ≤ −3 dBFS;
  - salto en la costura del bucle por debajo de un umbral;
  - la misma semilla da las mismas muestras;
  - RMS dentro del rango por sonido.
- Gate: `--only dormir`.

**PR 8 · Motor, temporizador y pantalla bloqueada**
- `MotorDormir` con `AVAudioEngine`, `AVAudioPlayerNode` en bucle y la sesión en `.playback`.
- Al empezar se pausa `MusicaFondo`; al terminar se restaura la sesión ambiente.
- Temporizador de 10/20/30 min. Los últimos 60 s se funden en el volumen del mezclador, por pasos calculados desde `hostTime` o desde el contador de muestras, no con un `Timer` que se pueda dormir.
- `MPNowPlayingInfoCenter` y `MPRemoteCommandCenter` (play/pausa) para controlarlo desde la pantalla bloqueada.
- Interrupciones (llamada o alarma): pausar y no reanudar solo.
- Pruebas de la lógica pura del temporizador:
  - el volumen en t = 0, a mitad del fundido y al final;
  - la pausa congela el tiempo restante;
  - cambiar de sonido no reinicia el temporizador.
- Gate: `--only dormir,diseno`.

**PR 9 · Pantalla "Hora de dormir"**
- Cielo nocturno con luna `--sun` y 5 sonidos en tarjetas grandes con ícono SF Symbol. Sin emojis.
- Chips de 10/20/30 min y botón grande de pausa/reproducir (≥88 pt).
- Al terminar, la luna se apaga (baja su brillo hasta quedar en contorno) y queda "Buenas noches, {nombre}". Usa el mismo texto (`reader.goodnight`) y el mismo estilo que el modo dormir del lector, extraído a un componente compartido.
- "Reducir movimiento": cambio directo, sin pulso.
- VoiceOver: "Lluvia, reproduciendo, quedan 12 minutos".
- Tarjeta en Inicio y botón en Cuentos. `-pantalla dormirsonidos` para las capturas de CI.
- Gate: `--only dormir,app`.

### Memorice

**PR 10 · Modelo de Memorice (`Juegos`)**
- `NivelMemorice` (fácil, medio y difícil, como `NivelComprension`) y `TableroMemorice(nivel:semilla:)` con 4, 6 u 8 pares. Sin edad.
- Personajes tomados de las portadas y páginas de los 10 cuentos. Recorte cuadrado de la ilustración existente, con un recurso fijo por personaje en una lista curada en código y sin imágenes nuevas.
- Lógica:
  - voltear;
  - comparar;
  - bloquear durante 0,8 s si fallan;
  - fin de partida.
- Progreso guardado en UserDefaults: partidas ganadas por nivel y mejor número de intentos.
- Pruebas:
  - cada carta aparece exactamente 2 veces;
  - barajado determinista con semilla;
  - no se pueden voltear 3 cartas;
  - una pareja queda resuelta;
  - termina con todos los pares;
  - el progreso persiste.
- Gate: `--only juegos`.

**PR 11 · Vista de Memorice**
- Rejilla adaptable de 2×4, 3×4 o 4×4, que cabe sin scroll en iPhone y en iPad, en vertical y en horizontal.
- Volteo 3D con `rotation3DEffect` y resorte. Con "Reducir movimiento", cambio directo.
- Háptica ligera al voltear, `chispa` al acertar y `Confeti` y trofeo al ganar.
- VoiceOver:
  - "Carta 3, boca abajo";
  - "Carta 3, Tilo";
  - "Pareja encontrada".
- Tarjeta en Juegos con ilustración propia hecha con formas, como `IlustracionMates`.
- Gate: `--only juegos,app`.

### Letras

**PR 12 · Datos de trazo y evaluador (`Juegos`, sin vista)**
- `TrazosLetras`: para cada letra, sus trazos como listas de puntos normalizados (0–1), en orden y con dirección.
  - ES: A–Z más **Ñ** (27).
  - EN: A–Z (26).
  - Mayúsculas en la 1.2; minúsculas, después.
- `EvaluadorTrazo`: muestrea el trazo del niño y comprueba que pasa por los puntos de control de cada trazo guía en orden, dentro de una tolerancia generosa (~12 % del lado). Es tolerante con el temblor y con las letras grandes o pequeñas. **No usa aprendizaje automático.**
- `PalabrasLetra`: letra → palabra ES/EN + recurso de ilustración existente (por ejemplo L de Luna, T de Tilo, D de Dragón, C de Columpio, M de Moras). Las letras sin ilustración propia quedan sin imagen (ver §3).
- Pruebas:
  - todas las letras tienen trazo;
  - la Ñ existe solo en ES;
  - el trazo guía exacto aprueba;
  - el trazo invertido o el garabato no aprueban;
  - el trazo con ruido de ±5 % aprueba;
  - toda ilustración nombrada existe.
- **`docs/ios/voz-1.2.md`** (antes `voz-letras.md`): la lista final de clips de Letras, instrucciones y nombres de secciones.
  - Para cada clip: id, texto exacto en ES y en EN (por ejemplo "L de Luna" / "L for Luna") y nombre de archivo según la convención de `Juegos/Resources/Voz/{es,en}/<id>.m4a`.
  - Las letras sin palabra de los cuentos (Ñ, K, W, X…) llevan una palabra simple igual de corta (por ejemplo "K de koala"), sin ilustración.
  - Una prueba comprueba que cada letra tiene su id de clip en la lista.
- Gate: `--only juegos`.

**PR 13 · Lienzo compartido y pantalla de trazar**
- Mover `LienzoPencil` de `Dibujo` a `Diseno`, sin cambios de comportamiento. Dibujo lo importa.
- Pantalla Letras:
  - letra grande con puntos guía numerados y una flecha animada del siguiente trazo (fija con "Reducir movimiento");
  - dedo o Pencil (`drawingPolicy = .anyInput`);
  - botón "Otra vez" y avance por trazo.
- Gate: `--only dibujo,juegos,app`. Dibujo se prueba porque se movió el lienzo.

**PR 14 · "L de Luna" y la tarjeta en Juegos**
- Tras trazar bien: tarjeta "L de Luna" con la ilustración del cuento y la palabra resaltada.
- La palabra suena con `VozGrabada` y los clips de `docs/ios/voz-1.2.md` (`Juegos/Resources/Voz/{es,en}`). Si falta un clip, no se lee nada y queda un log, como en Juegos. Sin `AVSpeechSynthesizer`.
- Prueba: si los clips ya llegaron, cada letra tiene su clip en ES y en EN (como la prueba de clips de Mates y Comprensión).
- `NivelLetras` (fácil, medio y difícil) cambia la tolerancia y las ayudas. Sin edad.
- Selector de letras (abecedario en rejilla de botones de ≥44 pt) y progreso de letras trazadas.
- Tarjeta Letras en Juegos.
- Pruebas: lógica del progreso de letras.
- Gate: `--only juegos,app`.

### Cierre

**PR 15 · Cierre de la 1.2**
- Capturas de CI con `[capturas]`: Hora de dormir, Memorice, Letras, Mi biblioteca y Ajustes, en iPhone 16 Pro y iPad Pro 13", claro y noche.
- `AUDITORIA-IOS.md` marcada.
- Decisiones en `DECISIONES.md`.
- Registro en `operaciones.md`, con el peso del `.app`.
- `testflight.sh` solo archivando (`LUNACUENTO_SOLO_ARCHIVO=1`). La subida, cuando lo autorice el dueño.

**Orden aprobado:** 1 → 2 → 7–9 → 10–11 → 12–14 → 3–6 → 15. Si falta tiempo, 3–5 (Mi biblioteca y Ajustes) pasan a la 1.3.

## Compra dentro de la app (al final de la 1.2)

**Solo pendiente.** Sin detalle ni código todavía; se detalla cuando terminen Dormir, Memorice y Letras.

- **Modelo:** app gratis y una compra única no consumible, "Lunacuento completo", de US$4,99.
  - Con Compartir en familia y con Restaurar compras.
  - Todo detrás del portón para adultos.
- **Quien compró la versión de pago** recibe todo desbloqueado.
  - Se decide con `AppTransaction.originalAppVersion`.
  - En iOS ese valor es el **número de build** (`CFBundleVersion`, por ejemplo "2"), **no** la versión de marketing ("1.0").
- **Publicación:** la 1.2 se publica en modo manual y la app pasa a Gratis **el mismo día, nunca antes**.

## 3. Riesgos

| Riesgo | Qué puede pasar | Mitigación |
|---|---|---|
| **Audio en segundo plano** | Apple rechaza `UIBackgroundModes: audio` si no hay audio real que continúe (guía 2.5.4). | Ya está declarado y ahora se justifica de verdad. Explicarlo en las notas de revisión: "sonidos para dormir que siguen sonando con la pantalla bloqueada". |
| | Choque de sesiones con `MusicaFondo` y la narración. | Un único dueño de la sesión. Pruebas de `PreparacionSesion` con el protocolo falso que ya existe. |
| | El temporizador no se cumple en segundo plano. | Fundido calculado por tiempo de audio, no por `Timer`. |
| | Batería y calor con el motor 30 min. | Búferes en bucle ya renderizados, sin síntesis en tiempo real. Probar 30 min en un dispositivo real antes del cierre. |
| **Reconocimiento de trazo** | Demasiado estricto frustra a niños de 3 años; demasiado laxo no enseña. | Tolerancia generosa ajustable por constante y aprobación por trazo (no por letra entera). Tras 3 intentos se muestra el trazo animado y se da por bueno. |
| | El Pencil y el dedo generan puntos muy distintos. | Remuestreo por distancia, no por evento. Pruebas con ruido. |
| | Letras sin ilustración de los cuentos (por ejemplo Ñ, K, W, X). | Se muestra la palabra sin imagen y se anota como pendiente. No se genera nada. |
| **Peso de la app** | Hoy pesa 37 MB. | Sonidos sintetizados en memoria (0 MB); Memorice y Letras reutilizan ilustraciones (0 MB); trazos en código (≈KB). Objetivo: crecer < 1 MB. Medir en el PR 15. |
| **Arranque del audio de fondo** | La pista de fondo grabada (~23 MB en memoria) se decodifica entera antes de sonar: ~4 s en el simulador (4,28 s medido; la prueba de música fallaba en el CI por esperar solo 4 s). Dormir usa el mismo patrón (búferes en bucle). | En el PR 8 se miden la memoria y el tiempo de arranque del motor de Dormir **en un dispositivo real**. Si son altos: búferes sintetizados más cortos, decodificar por partes o en streaming (programar el primer trozo y seguir decodificando). |
| **Voz de Letras** | Los clips grabados pueden no llegar a tiempo para el PR 14. | La vista funciona sin voz (no lee nada y deja un log). Los clips se añaden después en un PR pequeño con su prueba de clips completos. |
| **Tamaño de los PR** | El PR 8 (motor y pantalla bloqueada) es el más arriesgado para 30 min. | Si no alcanza, partir en 8a (motor y temporizador) y 8b (Now Playing e interrupciones). |
| **Revisión de Apple de la 1.0** | Si Apple pide cambios en la 1.0, hay que arreglar sobre la 1.0. | Los arreglos van en `claude/lunacuento-ios-demo2` (congelada), con build 3 de la 1.0. La 1.2 (`claude/lunacuento-ios-1.2`) renumera sus builds desde 4 si hace falta. Plan B para 2.5.4: ver "Ajustes del dueño", punto 2. |

## 4. Versión y build

- `MARKETING_VERSION: "1.2"` y `CURRENT_PROJECT_VERSION: "3"` en `settings.base` de `project.yml` (PR 1). El Info.plist ya los toma de ahí (commit f0ffcf3).
- No hay 1.1 publicada: se salta directo a 1.2 por decisión del encargo.
- Cada subida a TestFlight sube el build (`LUNACUENTO_BUILD=4`, …) o se fija en `project.yml`.

## 5. Queda para después (no en la 1.2)

- Letras en minúsculas y en cursiva (con sus clips de voz).
- Más sonidos para dormir (viento, fuego, latido), mezcla de dos sonidos y volumen por sonido.
- Memorice con modo de dos jugadores.
- **Backlog del dueño:** Rutina de noche, Emociones, Encuentra las diferencias, canciones de cuna narradas y cuentos nuevos.
