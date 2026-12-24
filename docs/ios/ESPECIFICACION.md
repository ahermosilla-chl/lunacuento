# Lunacuento iOS: especificación (nativa SwiftUI)

Lunacuento pasa a ser una app **nativa para iPhone y iPad**, ultra premium, con tres módulos: **Cuentos**, **Puzzle** y **Dibujo**. La web sigue como vitrina. Capacitor y Android quedan **en pausa**.

Reglas que no cambian: nada de créditos de OpenAI ni ElevenLabs sin autorización explícita del dueño; responder en español; textos en ES y EN; sin trackers de terceros ni anuncios.

> **Vigente desde la 1.3 (diciembre 2026).** Lo que sigue describe el plan original; donde choque, manda esto y `docs/ios/DECISIONES.md` ("Versión 1.3"):
> - App gratis + compra única "Lunacuento completo" (StoreKit 2 en el módulo `Compras`), con candados suaves y portón para adultos.
> - El niño de los cuentos se llama **Nico**. La app no pide ni usa el nombre del niño; no hay `{n}`.
> - Los cuentos se narran solo con voz grabada (sin `AVSpeechSynthesizer`).
> - Sin barra de pestañas: Inicio (portada a pantalla completa) → Cuentos, Pintar, Jugar. Estante sin filtros.
> - Modo dormir = la luna: brillo bajo, cuento, nana y pantalla apagada; audio con el teléfono bloqueado; treinta lunas.

## Decisiones tomadas

- SwiftUI nativa, app universal iPhone + iPad, mínimo iOS/iPadOS 18, Xcode más reciente. Bundle `com.lunacuento.app`.
- Módulos: Cuentos (los 3 actuales, 6 páginas, ES/EN), Puzzle (rompecabezas) y Dibujo (taller con Apple Pencil).
- **App de pago al descargar** (app de pago en la App Store), **sin compras dentro de la app**: sin "Biblioteca completa", sin cuentos gratis vs. premium, sin candados. Todo el contenido (cuentos, Noche de cuentos, láminas y puzzles) está abierto. Precio: **US$4,99, pago único en la App Store** (decisión del dueño, 9-dic-2026).
- Sin StoreKit ni SDK de terceros (categoría Niños de Apple). El módulo `Compras` se eliminó en la 1.2. Enlaces externos y ajustes solo detrás de un **portón para adultos** (suma con palabras), si aplica.
- Datos solo en el dispositivo (nombre, progreso, favoritos, dibujos, puzzles). Sin cuentas ni red. `PrivacyInfo.xcprivacy` y categoría Niños (Kids).

## Diseño ultra premium

Tokens de CLAUDE.md, en claro y en "noche mágica".

- Baloo 2 + Nunito embebidas. Cielo nocturno vivo (`MeshGradient` o capas con parallax), luna, estrellas, luciérnagas. Sin degradados decorativos baratos ni emojis como íconos.
- Movimiento a 120 Hz con resortes. Transición "zoom" de la portada al lector (`navigationTransition`). Háptica (CoreHaptics) y sonidos sintetizados (AVAudioEngine) en cada acción importante; botón de sonido; respetar Reducir movimiento.
- iPad de verdad: doble página en horizontal, página única en vertical, tamaños de Stage Manager, cursor/hover, atajos de teclado (flechas en el lector).
- Accesibilidad: VoiceOver, contraste AA, botones ≥ 44 pt, Dynamic Type en la interfaz de adultos.

## Módulos

### 1) Cuentos
- Estante de madera con portadas con volumen y cinta "Pronto"; filtros por tema y edad.
- Lector-libro: tapa 3D que se abre; la hoja sigue el dedo (`rotation3DEffect`, ancla en el lomo, sombra proporcional); se completa al pasar ~35 % o con gesto rápido; toque en los lados. Doble página en iPad horizontal; página única en iPhone.
- Lectura acompañada con `AVSpeechSynthesizer` iluminando palabra por palabra (`willSpeakRange`) y pasando de página sola. Modo dormir: papel oscuro, voz lenta, temporizador 10/20 min, pantalla "Buenas noches, {nombre}", pantalla activa. Datos de audio de ElevenLabs preparados, **sin generar nada**.
- Escenografía del lector como en la web. `{n}` se reemplaza por el nombre del niño.

### 2) Puzzle
- Rompecabezas con las ilustraciones de portada y páginas. Piezas con lengüetas (`Path`), arrastre con dedo o Pencil, imán al encajar con háptica y sonido, guía fantasma opcional, bordes primero.
- Piezas: 4 (2–3 años), 9 o 16 (4–5), 24 (6–7). Celebración al terminar (destellos) y progreso guardado.

### 3) Dibujo
- PencilKit: dedo y Apple Pencil, rechazo de palma, crayón, marcador, lápiz y acuarela, goma, deshacer/rehacer, paleta de círculos grandes.
- Dos modos: papel libre y dibujo para colorear sobre ilustraciones de línea con relleno por píxeles (portar `raster-fill.ts` a Swift, sin fugas por huecos pequeños). Galería local. Compartir/exportar solo detrás del portón para adultos.

### 4) Mi biblioteca
Sigue leyendo, favoritos, dibujos y puzzles terminados, con estado vacío.

## Contenido y código

- Reutilizar `docs/referencia/stories.ts` e `i18n.ts` (convertidos a JSON + String Catalog `.xcstrings`) y las ilustraciones de `public/ilustraciones/` (WebP → formato que Xcode acepte, cuidando el tamaño de la app). **No regenerar imágenes.**
- Carpeta `ios-nativo/` con el proyecto Xcode y módulos como Swift Package: Diseño, Contenido, Lector, Puzzle, Dibujo, Juegos (Compras se eliminó en la 1.2).
- Pruebas unitarias para la lógica (puzzle, relleno, cola de la Noche de cuentos).

## Fases (un PR por fase; no seguir sin la auditoría)

| Fase | Contenido |
|---|---|
| F0 | Proyecto Xcode, sistema de diseño, contenido importado, ícono y pantalla de inicio |
| F1 | Estante + lector-libro |
| F2 | Taller de dibujo |
| F3 | Puzzle |
| F4 | Solo ajustes, portón para adultos si aplica, y preparación de TestFlight/App Store (sin compras dentro de la app) |
| F5 | Pulido (háptica, sonidos, accesibilidad, iPad), metadatos de App Store y TestFlight |

En cada PR: capturas del simulador en iPhone 16 Pro y iPad Pro 13" (claro y noche) en `docs/capturas-ios/`, build y pruebas sin errores, y una nota con lo cumplido y lo pendiente según `docs/AUDITORIA-IOS.md`.
