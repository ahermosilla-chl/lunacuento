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
- **Voz**: `AVSpeechSynthesizer` con `willSpeakRange` ilumina la palabra; al terminar la página, pasa sola. Premium: candado con aviso, no abre (compra en F4).
- **Progreso** solo en `UserDefaults` (`AlmacenProgreso`). Argumentos de depuración para capturas: `-pantalla inicio|estante|lector|dormir|final|diseno`, `-pagina N`, `-progresoDemo id:N`, `-orientacion landscape`.
