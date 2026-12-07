# Auditoría iOS (derivada de `docs/ios/ESPECIFICACION.md`)

Marca cada punto en el PR como cumplido, pendiente o no aplica a la fase.

## Transversal (todas las fases)
- [ ] Proyecto en `ios-nativo/`, SwiftUI, universal iPhone + iPad, despliegue mínimo iOS/iPadOS 18, bundle `com.lunacuento.app`.
- [ ] Módulos Swift Package: Diseño, Contenido, Lector, Puzzle, Dibujo, Compras.
- [ ] `xcodebuild build` y `xcodebuild test` sin errores ni avisos nuevos.
- [ ] Capturas en `docs/capturas-ios/`: iPhone 16 Pro y iPad Pro 13", claro y noche.
- [ ] Sin SDK de terceros, sin trackers, sin anuncios, sin red en tiempo de ejecución.
- [ ] Sin claves en el repo. No se usaron créditos de OpenAI ni ElevenLabs.
- [ ] Textos en ES y EN (String Catalog); nada de texto fijo en vistas.
- [ ] Chequeo de que la web (`npm run build`, `npm run lint`) sigue pasando.

## Diseño
- [ ] Tokens de CLAUDE.md en claro y noche, mismos nombres en el catálogo de colores.
- [ ] Baloo 2 y Nunito embebidas y registradas; funciona sin red.
- [ ] Cielo nocturno vivo (luna, estrellas, luciérnagas), sin degradados baratos ni emojis como íconos.
- [ ] Resortes fluidos a 120 Hz; "Reducir movimiento" respetado (sin giros, cambio directo).
- [ ] Botones ≥ 44 pt; contraste AA; VoiceOver con etiquetas; Dynamic Type en la interfaz de adultos.
- [ ] Ícono de app y pantalla de inicio definitivos (sin parpadeo blanco).

## Contenido (F0)
- [ ] 3 cuentos × 6 páginas, ES/EN, en JSON; `{n}` sustituido por el nombre.
- [ ] Ilustraciones convertidas desde `public/ilustraciones/` sin regenerar; peso de la app razonable (anotar MB).
- [ ] Títulos "Pronto" y datos `image`/`audio` listos; audio ElevenLabs sin generar.
- [ ] Pruebas de carga del contenido (todos los cuentos y páginas existen y tienen imagen).

## Cuentos (F1)
- [ ] Estante de madera, portadas con volumen, cinta "Pronto", filtros por tema y edad.
- [ ] Transición zoom portada → lector.
- [ ] Tapa 3D que se abre; hoja que sigue el dedo con ancla en el lomo y sombra proporcional.
- [ ] Umbral ~35 % o gesto rápido; toque en los lados; flechas de teclado en iPad.
- [ ] Doble página en iPad horizontal, página única en vertical y en iPhone; Stage Manager.
- [ ] Lectura acompañada con palabra iluminada (`willSpeakRange`) y pase de página solo.
- [ ] Modo dormir: papel oscuro, voz lenta, temporizador 10/20, "Buenas noches, {nombre}", pantalla activa.

## Dibujo (F2)
- [ ] PencilKit: dedo y Pencil, rechazo de palma, 4 herramientas, goma, deshacer/rehacer.
- [ ] Paleta de círculos grandes.
- [ ] Relleno por píxeles portado de `raster-fill.ts`, con pruebas y sin fugas por huecos pequeños.
- [ ] Galería local. Compartir/exportar solo tras el portón.

## Puzzle (F3)
- [ ] Piezas con lengüetas (`Path`), arrastre con dedo o Pencil, imán con háptica y sonido.
- [ ] Guía fantasma opcional, bordes primero.
- [ ] 4 / 9 o 16 / 24 piezas según edad. Celebración y progreso guardado.
- [ ] Pruebas unitarias de la lógica de encaje.

## Compras, portón, ajustes, biblioteca (F4)
- [ ] StoreKit 2 directo, producto `lunacuento_biblioteca` (US$7,99), no consumible; sin RevenueCat.
- [ ] "Restaurar compras" visible; pruebas con StoreKit Testing.
- [ ] Gratis: 2 cuentos, 1 puzzle, dibujo básico. Lo demás bloqueado hasta comprar.
- [ ] Portón para adultos (suma con palabras) ante compra, enlaces externos y ajustes.
- [ ] Mi biblioteca: sigue leyendo, favoritos, dibujos, puzzles, estado vacío.
- [ ] Datos solo en el dispositivo (nombre, progreso, favoritos, dibujos, puzzles).

## Pulido y publicación (F5)
- [ ] Háptica (CoreHaptics) y sonidos (AVAudioEngine) en acciones clave, con botón de sonido.
- [ ] Accesibilidad completa (VoiceOver, Dynamic Type, contraste).
- [ ] `PrivacyInfo.xcprivacy` y categoría Niños (Kids).
- [ ] Metadatos de App Store (ES/EN) y build en TestFlight.
