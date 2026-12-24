# Decisiones no obvias (iOS)

Una entrada por decisión, agrupada por fase. Si algo "raro" del código tiene una razón, va aquí.

## Proceso
- **Todo en la nube.** No hay Mac propia: el CI de macOS (GitHub Actions, gratis en repos públicos) compila, prueba y toma las capturas. Se lee con `gh` desde la sesión.
- **Ciclo corto** (ver CLAUDE.md): un objetivo por prompt, 30 min, pruebas de lo tocado.
- **PRs con rebase**, historia lineal, sin merge commits ni `--force`.
- **Capturas solo al cerrar la fase** (`workflow_dispatch` o `[capturas]` en el commit), para que cada push cueste ~10 min y no ~25.
- **TestFlight (pendiente, lo decide el dueño).** Cuando exista Apple Developer (US$99/año), el CI subirá cada build a TestFlight para probar el tacto (arrastre de página, háptica, Pencil) desde el iPhone y el iPad. Ya está la estructura (`ios-nativo/ExportOptions.plist`, `scripts/testflight.sh`, `.github/workflows/testflight.yml`), **desactivada**: no firma nada ni usa credenciales hasta que el dueño lo autorice y defina `TESTFLIGHT_AUTORIZADO=true`, `APPLE_TEAM_ID` y la clave de App Store Connect como secretos.

## F0
- **XcodeGen (`project.yml`)**: el `.xcodeproj` no se versiona; no se puede abrir Xcode aquí y el archivo generado es frágil.
- **Swift 5 como modo de lenguaje** (`swiftLanguageModes: [.v5]`, `SWIFT_VERSION 5.0`) con herramientas 6.0: evita errores de concurrencia estricta en código simple.
- **Fuentes estáticas y recortadas a latín** (Baloo 2, Nunito; 376 KB): `Font.custom` con pesos exactos es más fiable que fuentes variables, y se registran por código (`CTFontManagerRegisterFontsForURL`).
- **Ilustraciones en JPEG** dentro del paquete `Contenido` (carpeta copiada, 3,5 MB): ImageIO las lee sin sorpresas y pesan poco. El cielo (`hero-inicio.jpg`, 2304 px) vive en `Diseno`.
- **Textos con `{n}`** en el String Catalog y JSON (igual que la web); se sustituyen en código con `personalizar`.
- **Cielo = ilustración del hero a sangre**, con estrellas y luciérnagas encima (Canvas). La luna es la de la ilustración. En iPhone vertical no cabe todo el cuadro: se prioriza al niño y al zorro (enfoque a la izquierda, anclado abajo) y la luna queda fuera.
- **Captura de la pantalla de arranque**: en Debug, el argumento `-retrasoArranque N` bloquea el primer cuadro N s, así el sistema mantiene visible la pantalla de arranque real (`LaunchFondo` + `LaunchLuna`) para capturarla.
- **Capturas con `simctl`** (no XCUITest): más simple y rápido; las pantallas se abren con `-pantalla inicio|diseno|cuento`.
- **Privacidad**: `PrivacyInfo.xcprivacy` declara solo UserDefaults (CA92.1); el CI falla si el archivo no llega al paquete.

## Simulador en Xcode 27
- La app **Simulator ya no existe en Xcode 27**: la reemplazó **Device Hub**. Los scripts no usan `open -a Simulator`; para mostrar el simulador hacen `open "devices://device/open?id=$UDID"` y, si falla, `open -a DeviceHub`. Si ninguno funciona, el script **no aborta** (`simctl` boot/install/launch/io screenshot/ui appearance funciona sin ventana).
- **Los gestos del libro (arrastrar la página) hay que verificarlos en Device Hub**; las capturas de CI son estáticas y no prueban el tacto.

## F1
- **Hoja que gira** (`HojaGiratoria`, `Animatable`): `rotation3DEffect` con ancla en el lomo; el dorso se espeja con `scaleEffect(x: -1)`. Doble página solo en iPad horizontal con ancho ≥ 700 pt; en iPhone y iPad vertical, página única (giro de -90°).
- **Gesto**: `DragGesture` con umbral 35 % o velocidad > 600 pt/s (lógica pura en `GestoPagina`, con pruebas). Con Reducir movimiento no hay giro: se decide al soltar y el cambio es directo.
- **Voz**: `AVSpeechSynthesizer` con `willSpeakRange` ilumina la palabra; al terminar la página, pasa sola. Premium: candado con aviso, no abre (compra en F4). *(Reemplazado: ver "Modelo: app de pago al descargar".)*
- **Progreso** solo en `UserDefaults` (`AlmacenProgreso`). Argumentos de depuración para capturas: `-pantalla inicio|estante|lector|dormir|final|diseno`, `-pagina N`, `-progresoDemo id:N`, `-orientacion landscape`.

## F3 (Puzzle)
- **Todo en unidades de pieza**: el tablero va de (0,0) a (columnas, filas) y cada pieza se guarda por su esquina superior izquierda. El progreso no depende del tamaño de pantalla (iPhone ↔ iPad, giro). La vista escala con un único `lado`.
- **Rejillas**: 4 = 2×2 (lengüeta redonda sencilla, 2–3 años), 9 = 3×3 (4 años), 16 = 4×4 (5 años), 24 = 6×4 (6–7 años). Las piezas son cuadradas; la imagen se recorta a la proporción del tablero (`aspectRatio(.fill)`).
- **Bordes que encajan**: cada corte se dibuja con un perfil simétrico (u → 1−u). La pieza vecina recorre el mismo corte al revés y con el signo contrario, así que ambos contornos coinciden exactamente (hay prueba que compara los segmentos). Lengüeta máx. 0,26 del lado < margen de 0,3.
- **Determinista por semilla** (SplitMix64). La semilla de cada puzzle sale de imagen + dificultad con FNV-1a (`hashValue` cambia en cada arranque, no sirve). En 4 piezas las lengüetas se alternan en tablero de ajedrez; en el resto, al azar por semilla.
- **Imán** por dificultad: 0,35 (4 piezas), 0,28 (9), 0,2 (16 y 24); distancia euclídea (no por eje). Al encajar la pieza se pega exacta y queda bloqueada (no se mueve ni se vuelve a soltar).
- **Bandeja** en rejilla de paso 1,0 lado (una columna por columna del tablero, sin vaivén): cero solape en todas las dificultades; el mundo crece en alto (bandeja debajo) o en ancho (a la derecha cuando la pantalla es más ancha que alta). Al girar, las sueltas se vuelven a repartir (las encajadas no se tocan). "Bordes primero" y la disposición se guardan con el avance.
- **Dedo y Apple Pencil**: un solo `DragGesture` (sin distinguir entrada) en un espacio de coordenadas con nombre para que la pieza no tiemble al moverse. Háptica con `UIImpactFeedbackGenerator`; sonido con sonidos del sistema (sin archivos de audio nuevos).
- **Accesibilidad**: cada pieza suelta es un botón con la acción "Colocar en su lugar" (alternativa al arrastre para VoiceOver y Control por botón). Con Reducir movimiento no hay animación de encaje y el confeti queda quieto.
- **Acceso**: protocolo `AccesoPuzzles`; `AccesoPuzzlesTemporal` desbloquea todo en DEBUG y en Release solo deja el primer puzzle. El acceso real (compra) llega en F4. *(Reemplazado: ya no hay acceso por compra; ver "Modelo: app de pago al descargar".)*
- **Imágenes**: portadas y páginas de los cuentos (JPEG ya incluidos en Contenido): 7 por cuento. El hero de inicio no está en el paquete (solo existe en WebP para la web), así que no se ofrece.
- **Progreso**: `lc_puzzle.<imagen>.<piezas>` (JSON de `EstadoPuzzle`) y `lc_puzzle_hechos`. Al terminar se borra el avance y se anota como hecho.
- **Argumentos de depuración**: `-pantalla puzzle|puzzlejuego`, `-puzzleImagen id`, `-dificultad N`, `-piezasColocadas N` (solo DEBUG).
- **Arrastre sin reescribir el estado**: la posición de la pieza que se mueve vive en el `@State` de su propia vista (`PiezaArrastrable`); `EstadoPuzzle` se escribe una sola vez al soltar. Medición con 24 piezas en simulador de iPad: pendiente (ver PR).
- **Ayuda visual**: "Guía" muestra la imagen al 35 % y el contorno sólido de las piezas sin colocar (con lengüetas). "Pista" elige siempre una pieza suelta: esquinas, luego bordes, luego interior (menor número primero, determinista), la resalta con su hueco ~3 s con pulso (quieto con Reducir movimiento) y la anuncia con VoiceOver. Sin límite ni puntaje.

## F2 Dibujo

- **Un solo historial** (`Historial<EstadoDibujo>`) con instantáneas de trazos PencilKit + rellenos: deshacer/rehacer cubre pincel y balde en orden. No se usa el `undoManager` de PencilKit.
- **Capas**: papel blanco → rellenos del balde (por etiqueta, `RellenoRaster.swift`) → trazos PencilKit → línea de la lámina con *multiplicar* encima. Así el color nunca tapa la línea.
- **Tocar la línea no pinta**: a diferencia de la web, `region(x:y:)` devuelve 0 sobre píxeles de línea originales, aunque la etiqueta se extienda debajo para el color.
- El análisis de la lámina corre en segundo plano al abrirla; el balde funciona cuando termina (fracción de segundo).
- Los trazos se escalan si el lienzo cambia de tamaño (girar el iPad).
- El papel y los colores son siempre claros (también de noche): el dibujo es una hoja.
- `PortonAdultos` mínimo en Diseno (suma escrita con palabras, 4 respuestas). F4 lo reutiliza para ajustes (ya no hay compras).
- `AccesoLaminasTemporal`: en DEBUG todo libre; en Release solo `gratis` (3 láminas) hasta F4. *(Reemplazado: eliminado; ver "Modelo: app de pago al descargar".)*

## Modelo: app de pago al descargar (decisión del dueño)

- **iOS = app de pago al descargar, sin compras dentro de la app.** No hay "Biblioteca completa", ni cuentos gratis vs. premium, ni candados, en ninguna build (DEBUG y Release).
- Quitados: candado en portadas (`LibroPortada` ya no tiene parámetro `premium`), avisos `cuento.bloqueadoAviso` / `puzzle.bloqueado` / "Esta lámina viene con la Biblioteca completa", etiquetas de accesibilidad "bloqueada", y los tipos `AccesoPuzzles*` / `AccesoLaminas*`, `ImagenPuzzle.esGratis` y `Lamina.gratis`. La Noche de cuentos recorre todos los cuentos (`ColaNoche.siguiente(despues:en:)` sin filtro).
- `Cuento.premium` se sigue leyendo de `cuentos.json` (lo comparte la web) pero la app lo ignora. El campo `gratis` de `laminas.json` también se ignora.
- El módulo `Compras` queda vacío: no se implementa StoreKit ni portón de compra.
- **F4 pasa a ser solo ajustes, portón para adultos si aplica, y preparación de TestFlight/App Store.**
- Precio: **por definir por el dueño**. La web no cambia (sigue como vitrina).

## Juegos: base de sesiones de preguntas y Mates (diciembre 2026)

- **Módulo `Juegos` genérico**: `Pregunta<Escena>` y `Sesion<Escena>` no saben de Mates; la escena es un tipo propio de cada juego (Mates: `EscenaMates`; Comprensión usará otro). `SesionPreguntasView` recibe la sesión y un `@ViewBuilder` para dibujar la escena.
- **Puntaje = preguntas resueltas al primer intento.** Estrellas: 5/5 = 3, ≥ 60 % = 2, si no 1 (nunca 0: siempre hay premio). Se guarda la mejor por juego y nivel en UserDefaults (`lc_juegos_estrellas_<juego>_<nivel>`), solo en el dispositivo.
- **Error sin castigo**: la opción se apaga y no cuenta de nuevo; tras 2 errores se resalta la correcta con borde `sun`. Tocar una opción apagada se ignora.
- **Voz**: `VozJuegos.lector` (protocolo `LectorEnunciados`). Hoy `VozSistema` con AVSpeechSynthesizer (es-MX / en-US, como el narrador); `Pregunta.idAudio` queda para audio grabado. El enunciado se lee solo al aparecer y con el botón de altavoz; con el sonido apagado no habla.
- **Generador con semilla** (`Azar`, SplitMix64) para pruebas reproducibles. Distractores: primero ±1 y ±2 al azar, luego ±3…; en contar nunca 0, en el resto ≥ 0. "¿Cuál es mayor?" usa números menores cercanos como distractores. Series con paso 1, 2 o 5 y respuesta ≤ 20. "No repetir seguida" = mismo enunciado y misma escena.
- **Suma**: dos grupos con "+" que viajan a un solo grupo (`matchedGeometryEffect`). **Resta**: los que se van suben, se achican y quedan apagados (no desaparecen del todo, para poder contar). Con "Reducir movimiento": aparición directa, la suma queda en dos grupos con "+" y la resta aparece ya con los apagados.
- **Cuadrícula de objetos**: el mayor lado que quepa (≤ 72 pt), prefiriendo formas cuadradas (una columna de 6 cuesta contarla).
- **Entrada**: Mates es la quinta pestaña (iPhone y iPad, al lado de Dibujo) y una tarjeta ancha en Inicio. Esa tarjeta no tiene ilustración generada: se dibuja con los mismos objetos del juego y "1 2 3" (`IlustracionMates`). La sesión se abre a pantalla completa (sin barra de pestañas), como un juego.
- La clave `inicio.mates` se agregó a mano en `Localizable.xcstrings` (no se usó `exportar-contenido-ios.mjs`). Los textos del módulo usan `T("es", "en")`.

## Voz de los juegos: siempre grabada (ElevenLabs) — regla del dueño

- `VozSistema` (AVSpeechSynthesizer) se eliminó. `VozGrabada` reproduce los clips `Juegos/Resources/Voz/<es|en>/<id>.m4a` en cola, con 60 ms de aire entre clips. Respeta `Sonidos.activado`. **Si falta un clip no lee nada** y deja un log (`Logger`, categoría `VozJuegos`): no hay respaldo con la voz del sistema.
- `Pregunta.clips` reemplaza a `idAudio`. Mates compone la frase desde la escena (`GeneradorMates.clips`): contar = `m-contar-<objeto>`; suma/resta = `m-cuanto-es` + `m-num-a` + `m-mas|m-menos` + `m-fin-b`; mayor = `m-mayor`; serie = `m-sigue`. Comprensión = `comp-<id>`.
- Retroalimentación: `fb-ok-1…4` alternados al acertar (la siguiente pregunta espera a que termine el clip) y `fb-reintento-1/2` alternados solo tras el **primer** error.
- Prueba: todas las escenas posibles de Mates (contar 1–10 × 4 objetos, todas las sumas y restas hasta 20, mayor, serie), las 44 preguntas del banco y los clips de retroalimentación tienen su clip en ES y EN.

## Comprensión

- **Una pestaña "Juegos"** (reemplaza a la pestaña Mates) con dos tarjetas grandes: Mates y Comprensión. Así quedan 5 pestañas en iPhone y crece sin agregar más. En Inicio, Mates y Comprensión son tarjetas cuadradas (2×2 con Puzzle y Dibujo en iPhone) que abren el juego dentro de la pestaña Juegos (`rutaJuegos`).
- El banco se copia tal cual a `Juegos/Resources/comprension.json`. Una prueba exige que sea idéntico a `docs/juegos/comprension-banco.json` (si se edita uno, hay que copiar el otro).
- Niveles: 1 = come (10), 2 = vive + usa (14), 3 = cuentos (20). Se eligen 5 distintas al azar (con semilla) y se barajan sus opciones. Dos preguntas distintas tienen el mismo enunciado (`come-1` y `come-10`, "¿Qué come el conejo?"): pueden salir en la misma sesión, pero nunca seguidas.
- Escena: animal grande con respiración, balanceo y saltito periódico. Acierto en "come": el ítem vuela desde abajo, se achica y el animal mastica 3 veces; en "idle": doble salto de alegría. Error: cabeza que dice "no". Sin animal: signo de pregunta. Cuento: **la portada** (la página correcta delataría la respuesta). Con "Reducir movimiento": sin respiración, saltos ni vuelos; solo un cambio de escala mínimo al acertar.
- La "sonrisa" del animal al comer se reemplazó por estrellas y un saltito: con imágenes JPEG no se puede cambiar la cara sin otra ilustración.
- `SesionPreguntasView` ahora acepta `contenidoOpcion`, `etiquetaOpcion` y `opcionesCuadradas`. El inicializador sin esos parámetros (Mates) usa `OpcionTexto` y se comporta igual que antes. Las reacciones a acierto y error llegan a la escena por el entorno (`reaccionJuego`).
- Faltantes de imagen: si no existe `item-<id>` o `animal-<id>`, se muestra un recuadro con el nombre en grande.

## Comprensión nivel 3: «Busca la escena»

- El nivel 3 ya no muestra la portada. Muestra solo la pregunta (con su botón de voz) y las 3 páginas grandes en 3:2, que llenan el alto disponible: apiladas en vertical y, en pantalla apaisada, en fila (gana la disposición que las deja más grandes). En iPad se limitan a 720 pt de ancho y quedan centradas. La imagen rellena la tarjeta.
- `SesionPreguntasView` decide por pregunta con `opcionesVerticales(escena)`. Mates y los niveles 1–2 no cambian.
- Voz: la retroalimentación (`fb-ok-*`, `fb-reintento-*`) se **encola** detrás de la pregunta si todavía se está leyendo (`LectorEnunciados.encolar`), en vez de cortarla. La siguiente pregunta espera a `restante()` (todo lo que falta por sonar).

## Juegos: una escena nunca es decorativa

- **Mates "¿Cuál número es mayor?"**: `EscenaMates.mayor([Int])` lleva los mismos números que las opciones y en el mismo orden. Se dibujan en fichas iguales (violetSoft, Baloo negrita, la misma cascada que la serie; `ficha(...)` es compartida), sin resaltar ninguna. Ya no hay estrellas de tamaños distintos.
- **Comprensión "¿qué usas…?"** (`usa-1..8`): sin dibujo. `opcionesVerticales` pasó a `sinEscena: (Escena) -> SinEscena?` con dos modos: `.paginas` (3:2, nivel 3) y `.cuadrados` (1:1, preguntas sin animal). Las opciones llenan el espacio libre: apiladas o en fila, según lo que las deje más grandes (en iPhone vertical, unos 150 pt; en iPad, hasta 300 pt los cuadrados y 720 pt las páginas). Se eligió la disposición más grande y no una fila fija: en fila, en el iPhone vertical, solo llegaban a ~114 pt.
- Sin dibujo, el enunciado sube un tamaño (36/48 pt en vez de 30/40) y va arriba, con el botón de voz a la derecha, igual en los dos modos.
- La estrella de acierto es ahora un distintivo amarillo con borde, igual sobre texto o sobre imagen (antes, sobre una imagen, se perdía).

## Dibujo: zoom del lienzo y deshacer/rehacer arriba

- **Zoom 1×–4× solo visual** (`ZoomLienzo`): `scaleEffect` + `offset` sobre el contenedor completo (papel, capa de relleno, trazos y líneas). El tamaño lógico no cambia: no se llama `cambioTamano` ni se reescalan trazos. SwiftUI y UIKit devuelven los toques en el espacio sin zoom, así trazo, balde y onda caen en su punto sin convertir nada. `puntoLienzo(desde:)` queda para las pruebas.
- **Dos dedos = navegar, un dedo/Pencil = pintar**: pellizco y arrastre de dos dedos con reconocedores de UIKit (`UIGestureRecognizerRepresentable`), simultáneos entre sí. Al empezar, `cancelarTrazoEnCurso()` apaga y prende el reconocedor de PencilKit para que el primer dedo no deje una raya.
- El desplazamiento se limita para que el papel siempre cubra el marco. Vuelta a 1×: botón "1×" (solo visible con zoom), doble toque con dos dedos, al guardar y al cambiar de lámina (el estado nace con cada taller). Con "Reducir movimiento", sin animación.
- **Nitidez**: las láminas son de 1200×800 px. En iPhone (~1110 px de ancho en pantalla) a 4× cada píxel de la lámina ocupa ~3,7 px; en iPad 13" (~2000 px) ~6,7 px. Las líneas se ven algo suaves y el relleno raster (`interpolation(.none)`, a la misma resolución) muestra escalones en los bordes, casi siempre tapados por la línea negra.
- **Deshacer y rehacer** pasan a la barra superior junto a reiniciar y guardar: la barra de herramientas cabe completa en iPhone.
- **Corrección (trazo fuera del papel)**:
  - **Recorte**: el `PKCanvasView` vive dentro de `ContenedorLienzo` (UIKit, `clipsToBounds` + esquinas de 22 pt divididas por la escala del zoom). El recorte no depende del `clipShape` de SwiftUI, que no siempre alcanza a la capa de PencilKit ni a su trazo en vivo.
  - **Toques**: `point(inside:)` solo acepta toques dentro del papel visible (en coordenadas de ventana; con zoom, solo la parte que se ve). Lo que se ve fuera del marco no se puede pintar.
  - **Gestos de dos dedos**: mientras hay uno activo (y 0,25 s después), lo que entregue PencilKit se descarta, no entra al historial y el lienzo vuelve a quedar igual al historial.
  - **Reproducción**: con dos dedos a la vez, «Deshacer» se activaba sin trazo visible.
  - **`estaVacio`**: ahora mira `strokes.isEmpty`; antes comparaba `PKDrawing()` con `==`, y dos dibujos vacíos no son iguales. Por eso «Empezar de nuevo» y «¡Listo!» estaban activos con el papel en blanco.

## Dibujo: iPhone en horizontal

- **Disposición**: con alto compacto (solo iPhone apaisado; el iPad nunca lo es):
  - **Paleta**: en columna a la izquierda, con scroll vertical.
  - **Lámina**: al centro, lo más grande que permita el alto.
  - **Herramientas**: a la derecha, en una cuadrícula de 2 columnas × 3 filas, para que las 6 quepan sin scroll (en una columna no entraban).
  - **Barras**: no hay barra inferior y la de pestañas se oculta mientras se pinta en horizontal. Volver, deshacer, rehacer, reiniciar y guardar siguen arriba.
- **Código compartido**: paleta y herramientas son el mismo código con un eje (`AnyLayout`). En vertical y en iPad no cambia nada.
- **Al rotar**: `cambioTamano` reescala los trazos de forma uniforme (la proporción del papel es fija), así que no se mueven de su lugar en el papel. El zoom vuelve a 1× sin animar. Prueba: `testRotarNoPierdeNiMueveTrazos` (ida y vuelta).

## Web y textos: app de pago único (US$4,99)

- **Planes**: una sola tarjeta, «La app completa · US$4,99 · pago único», con un único botón a la App Store. Se quitaron Google Play y «gratis vs. completa».
- **Sin compras en la web**: se quitaron `Paywall`, `/comprar`, `purchases.ts` (RevenueCat), `PurchasesBoot`, `MODO_PRUEBA`, candados y precios. `.env.example` ya no lista sus variables.
- **Cuentos de muestra** (`premium: false`): se leen completos.
- **El resto de los cuentos**: el libro lleva un aviso «En la app» y abre `EnLaApp`, una invitación a la App Store con el precio, sin compra ni candado.
- **Dibujos**: en la web están todos abiertos.
- **Dependencia sin usar**: `@revenuecat/purchases-capacitor` sigue en `package.json`. No se tocó porque `package-lock.json` tiene cambios locales que no son de esta tarea; se quita en un PR de limpieza.
- **Términos y Privacidad (ES/EN)**: US$4,99 una sola vez en la App Store, sin compras dentro de la app, reembolsos gestionados por Apple. Sin Google Play ni RevenueCat.
- **iOS**: ninguna pantalla mostraba compras.
  - Se borraron de `Localizable.xcstrings` 30 claves sin uso, cada una comprobada con grep: `buy.*` (24), `coloring.locked`, `cuento.gratis`, `cuento.bloqueadoAviso`, `cuento.premium`, `puzzle.bloqueado` y `puzzle.bloqueadoCorto`.
  - La prueba de `ContenidoTests`, que miraba `buy.restore`, ahora mira `gate.cancel`.

## Versión 1.2 (diciembre 2026)

### Dormir
- **Síntesis propia.** Los 5 sonidos se sintetizan en el dispositivo (`SintesisDormir`, semilla fija): +0 MB y sin licencias. Bucles de 20 a 30 s con un fundido de igual potencia de 1,5 s en la costura.
- **Fin garantizado aunque la pantalla esté bloqueada.** No se usa `.loops`. Se programan solo las vueltas que caben en el tiempo restante más un trozo final, y al terminar el último buffer se llama a `finalizar()`. Así el sonido se calla solo aunque el temporizador de la app no despierte. Pausar, reanudar o cambiar el sonido o los minutos reprograma desde el tiempo que queda.
- **"Buenas noches, {nombre}".** Es un solo componente (`PantallaBuenasNoches`, en Diseno) que comparten el lector y Dormir. Cerrar la pantalla de Dormir no corta el sonido.

### Música
- `MusicaFondo.iniciar()` no reprograma si la música ya suena. Antes reiniciaba el bucle al volver a una pestaña, y hacía fallar `testPasarSeisPaginasNoReiniciaNiPausaLaMusica` cuando corría `LectorTests` completo.

### Memorice
- **Figuras:** las 10 portadas de los cuentos, sin imágenes nuevas.
- **Lógica:** `TableroMemorice` es lógica pura y nunca deja más de 2 cartas abiertas. Una pareja fallida se tapa a los 0,9 s.
- **Tablero:** la rejilla se calcula para que quepa entera, sin scroll. La portada va en un overlay de marco fijo, porque con `scaledToFill` agrandaba la carta.

### Letras
- **Trazos:** polilíneas y arcos en un cuadrado unitario.
- **Evaluador** (sin ML): un trazo vale si cumple las tres condiciones:
  - toca en orden los puntos de control, cada 0,06;
  - la precisión de lo dibujado es suficiente, así que rayar todo no vale;
  - empieza y termina cerca de los extremos.
- **Niveles:** tolerancia 0,16, 0,11 y 0,08. El trazo al revés solo vale en fácil.
- **Palabras:** cuando la palabra sale en los cuentos o los juegos, lleva su ilustración (por ejemplo "L de Luna"). Si no, una palabra simple sin dibujo.
- **Voz:** solo grabada, clips `let-*` (ver `docs/ios/voz-1.2.md`). Sin clip, no suena nada.
- **Lienzo:** `LienzoPencil` pasó a Diseno, y Letras usa `PKCanvasView` con `drawingPolicy = .anyInput`, para dedo y Pencil. Cada trazo se evalúa al soltar y se borra; lo aprobado lo dibuja SwiftUI.

### Mi biblioteca y Ajustes
- **Datos:** favoritos y leídos viven en `AlmacenProgreso` (Contenido), en UserDefaults. `terminar()` marca el cuento como leído.
- **Borrar progreso** (en Ajustes, tras el portón): borra la lectura, los favoritos, los leídos y el avance de los juegos (prefijos `lc_puzzle`, `lc_juegos_estrellas_`, `lc_memorice_`, `lc_letras_`). Conserva el nombre, el idioma, el sonido y los dibujos guardados.

### Uso sin leer (observación del dueño con una niña de 3 años)
- **Fondos:** `FondoDecorado`, con un motivo por sección (luna y estrellas, nubes, hojas, estrellitas). Opacidad 0,16, sin degradados, quieto con "Reducir movimiento".
- **Manito:** `ManitoGuia` sale la primera vez (clave `lc_guia_<juego>`) y tras 9 s sin tocar.
  - En Dibujo sale solo la primera vez: el toque de PencilKit no llega a SwiftUI y la mano reaparecería mientras se pinta.
  - En Letras, cada trazo reinicia la espera.
- **Nombres hablados:** al tocar una tarjeta se escucha el nombre y luego se abre, con una espera de 1,4 s como máximo. Al tocar una pestaña, la pestaña cambia enseguida y el nombre suena encima: `TabView` no permite retrasar el cambio.
  - El mismo clip no se repite dentro de 2 s (la tarjeta de Inicio y el cambio de pestaña).
- **Nivel inicial:** Memorice y Letras siempre empiezan en fácil.
- **Dependencias:** Puzzle y Dibujo dependen de Juegos, por `VozJuegos`.

### Compra única "Lunacuento completo" (1.2, build 4; build 5 sin regla de la 1.0)
- **Dónde vive cada pieza.** El mapa de acceso (`MapaAcceso`, `EstadoAcceso`) está en Contenido, porque todos los módulos lo leen. StoreKit (`Tienda`, `CompraView`) está en el módulo nuevo `Compras`, que solo usa la app.
- **Cómo se abre la compra.** El candado (`.candado`) y la presentación (`SolicitudCompra`, `.atenderCompra`) están en Diseno. Así Lector, Juegos, Puzzle, Dibujo y Dormir no dependen de Compras.
- **Quién presenta el portón.** La pantalla de más arriba que esté a la vista: la raíz, u Hora de dormir, que se abre a pantalla completa encima. Si lo presentara la raíz, el portón quedaría tapado.
- **Gratis = los primeros de cada lista**, en el orden en que la app los muestra. El campo `premium` de `cuentos.json` sigue ignorado. Las flechas de Letras recorren solo A–E.
- **Sin regla de comprador de la 1.0 (build 5, 11-dic-2026).** La 1.0 de pago se retiró de revisión y nunca se vendió, así que la 1.2 es la primera versión pública. El acceso completo viene **solo** de la compra `lunacuento_completo` (`Transaction.currentEntitlements`, verificada y no revocada). Se quitaron `CompradorAnterior`, `DecisionAcceso`, `AppTransaction.originalAppVersion`, la clave `lc_acceso_app10`, el interruptor DEBUG "Simular comprador de la 1.0" y sus pruebas. `lc_acceso_completo` solo guarda la última decisión, para arrancar sin parpadeo.
- **La compra en sí.** `Transaction.currentEntitlements` es local y manda: un reembolso vuelve a cerrar. Se compra con la acción de SwiftUI `@Environment(\.purchase)`, que conoce la escena.
- **Términos y Privacidad.** Son enlaces a `https://lunacuento.vercel.app/<idioma>/terminos/` y `/privacidad/`, con barra final como en App Store Connect. El resumen interno queda solo de respaldo, si `sitio` estuviera vacío.
- **Primer arranque.** Se quitó la espera de 2 s sin candados (`EstadoAcceso.pendiente`), que solo existía para quien venía de la 1.0. Sin decisión guardada, la app arranca en gratis. Quien ya compró y reinstala ve candados solo hasta que `currentEntitlements` responde, que es local y tarda un instante.
- **En el iPhone.** Instalada con `iphone.sh` (sin Xcode), la app no usa el `.storekit` y muestra "no disponible" hasta que exista el producto en App Store Connect. Para comprar en local: Xcode → Run.


## Versión 1.3 (diciembre 2026): "YouTube lo despierta; Lunacuento lo duerme"

Encargo final del dueño (24-dic-2026). Todo se decide con esa frase: menos opciones, menos estímulo, un camino corto hasta "se durmió".

### Nico, el personaje
- El niño de los 10 cuentos se llama **Nico** en ES y EN. Se eligió tratarlo como niño (en inglés *he/his*); los textos que usaban giros neutros para servir a cualquier nombre se dejaron como estaban salvo donde sonaban raros.
- **Ya no hay nombre del niño**: sin pregunta, sin lápiz, sin saludos con nombre, sin `{n}` en cuentos, juegos ni interfaz. `personalizar`, `nombreGrabado` y el filtro "solo suena si el nombre es Emilia/Emma" se eliminaron. La clave `nombre` de quien venía de la 1.2 **no se borra ni se lee**: compra, progreso, favoritos y dibujos quedan igual (prueba `testActualizarDesdeLa12ConNombreYCompraConservaTodo`).
- **Voz**: los cuentos solo usan la narración grabada (Lizy en ES, Deena en EN). Se quitó `AVSpeechSynthesizer` del lector: sin grabación, el narrador no habla. De 120 páginas: 83 regrabadas enteras, 25 con la frase nueva empalmada en una pausa y 12 sin cambios (`ios-nativo/scripts/voz_nico.py`). Se regrabó la página entera cuando lleva carácter (Lía susurra, el dragón bosteza) o cuando cambiaba más de la mitad.
- "Texto igual al audio" se comprueba con la alineación que devuelve la API (palabra por palabra, en orden, contra el texto de `cuentos.json`). **No se transcribió el audio final** con otro motor.

### Pantallas
- **Sin barra de pestañas.** Inicio = portada a pantalla completa con un botón "Escuchar"; deslizar cambia de cuento (solo los abiertos). Tres accesos: Cuentos (estante), Pintar y Jugar, cada uno a pantalla completa con botón de volver (`CabeceraSeccion`, `EnvironmentValues.cerrarSeccion`).
- **Estante sin filtros.** Abiertos arriba; los de pago a color con un candado (`lock.fill`, no la luna) y **un solo** botón "Para adultos" → portón → compra. Tocar un libro cerrado solo lo sacude.
- **Lector**: la narración empieza sola (salvo con VoiceOver, para que no hablen dos voces). Arriba solo volver y la luna. Se eliminó la "Noche de cuentos" automática y toda reproducción encadenada.
- **Tamaño del texto del lector**: `ViewThatFits` prueba seis tamaños y usa el mayor que quepa. Con `minimumScaleFactor` el inglés en iPhone saltaba de golpe al mínimo y quedaba diminuto.
- **Fin del cuento** (de día): portada del siguiente a un toque, Pintar y Otra vez. Sin cuenta regresiva. De noche: solo "Buenas noches" y la luna.
- **Jugar** agrupa Puzzle, Memorice, Letras, Mates y Comprensión. **Músicas, Sonidos para dormir y Mi biblioteca** pasaron a Ajustes (tras el portón).
- **Juegos**: las fichas `animal-*` e `item-*` tenían fondo crema dentro del JPG (se veían como recuadros beige). `scripts/fondo_blanco.py` las lleva a blanco con un balance de blancos local (no se generó ninguna imagen). Mates cuenta manzanas, bananas, zanahorias y pelotas ilustradas en vez de dibujos planos; las tarjetas de Jugar usan ilustraciones del paquete.
- Portadas a 1344 px donde había original (6 de 10) para que el inicio a pantalla completa no se vea blando; las otras 4 solo existen a 672 px.

### Dormir
- **La luna = modo dormir de un toque**: baja el brillo (máx. 25 %), voz más lenta, **sin música bajo la voz**; al terminar el cuento entra la nana (10/20/30 min, 20 por defecto, en Ajustes), a los 12 s de "Buenas noches" la pantalla de la app queda en negro con brillo 0 y se libera el bloqueo automático: el teléfono se bloquea solo y el audio sigue (`UIBackgroundModes: audio`).
- **Pantalla bloqueada**: `ReproduccionRemota` publica título y play/pausa (`MPNowPlayingInfoCenter`, `MPRemoteCommandCenter`). Si la app pasa a segundo plano el brillo vuelve al del usuario.
- **Treinta lunas** (`TreintaLunas`, clave `lc_lunas`): cada noche con un cuento terminado en modo dormir enciende una luna (la madrugada hasta las 6:00 cuenta como la noche anterior). Sin rachas, sin avisos, sin notificaciones; al llegar a 30 empieza otro cielo. Solo `UserDefaults`. "Borrar progreso" las borra.

### Música (ElevenLabs, licencia revisada por el dueño)
- Identidad: un motivo corto de caja de música, celesta y piano suave que se repite en todas las piezas nuevas: `tema_lunacuento` (fin del cuento de día y video de la tienda), `musica_inicio`, `musica_cuento_dia`, `musica_cuento_noche` (19:00–6:59) y `musica_nana`.
- Bucles: inicio 91,6 s; cuento de día 157,7 s; cuento de noche 152,0 s; nana 154,3 s. El punto de unión se busca por correlación y se funde (`scripts/musica_13.py`).
- Volumen igualado a −21 LUFS (mono, AAC 80 kbps). La de noche quedó en −23,2 por techo de pico y se compensa en código (`PistaMusica.ganancia` 1,29). Nana nueva: LRA 3,0 LU (tope pedido: 6).
- Bajo la voz la música baja a ≤25 % con rampa y vuelve más lento de lo que baja.
- De las 6 pistas de la 1.2 se conservan 3 para Jugar (juguetona, bosque, aventura; ganancia igualada en código) y se retiraron 3 (cuentos, arrullo, nubes). **Las de Jugar duran 60 s**: no cumplen el mínimo de 90 s pedido para los bucles; se dejaron porque el encargo pide conservarlas y no quedaba presupuesto con margen para regenerarlas.

### Límites respetados
- ElevenLabs: 12.419 créditos de 15.000 (voz 3.029, música 9.390). La clave solo vive en la variable de entorno.
- Sin imágenes generadas, anuncios, micrófono ni datos que salgan del dispositivo. Precio y parte gratis sin cambios. iOS 18.
