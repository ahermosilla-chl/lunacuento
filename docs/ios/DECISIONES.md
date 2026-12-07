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

## Instalación en iPad físico (Apple ID gratis)
- **Bundle ID de pruebas `com.lunacuento.app.dev`**, pasado como `PRODUCT_BUNDLE_IDENTIFIER` en la línea de `xcodebuild` (`scripts/ipad.sh`); `project.yml` sigue con `com.lunacuento.app`. Motivo: un Apple ID gratis registra el identificador en el Personal Team (y caduca a los 7 días); si se usara el real, quedaría ocupado y bloquearía registrarlo después con la cuenta de pago (Apple Developer, US$99/año).
- **El Team ID nunca va al repo**: variable `DEVELOPMENT_TEAM` o `ios-nativo/Local.xcconfig` (en `.gitignore`).
- El script usa solo bash 3.2 (el de macOS) y `xcrun devicectl`; no depende de Fastlane ni de terceros.
- **Sin probar en un iPad real todavía**: se escribió en la nube y se probó con `xcrun`/`xcodebuild` simulados (detección, elección entre varios iPad, errores). La detección automática del Team ID desde las preferencias de Xcode es un intento que puede no encontrar nada; entonces pide el valor a mano.
