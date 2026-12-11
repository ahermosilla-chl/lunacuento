# Auditoría iOS

Derivada de `docs/ios/ESPECIFICACION.md` y de `docs/ios/PLAN-1.2.md`.
Reescrita el 10-dic-2026 para el modelo vigente: **app de pago al descargar, US$4,99 en la App Store**, sin compras dentro de la app.

En cada PR, marca cada punto como cumplido, pendiente o no aplica.

- `[x]` cumplido y comprobado (en el código, en las pruebas o en el CI);
- `[ ]` pendiente;
- *(verificar)* significa que existe pero falta una revisión completa.

## Modelo de pago de la 1.0 (reemplazado en la 1.2, ver abajo)

- [x] App de pago al descargar (US$4,99). Sin compras dentro de la app, sin suscripciones, sin anuncios y sin periodo de prueba.
- [x] Sin StoreKit y sin RevenueCat. Nada bloqueado: el campo `premium` de `cuentos.json` se lee y se ignora; no hay candados, avisos de compra ni "Biblioteca completa".
- [x] El módulo `Compras` se eliminó en la 1.2 (PR 1).
- [x] Sin enlaces externos ni publicidad en las vistas infantiles.
- [x] Las acciones sensibles van detrás del **portón para adultos** (suma con palabras): hoy, compartir o exportar dibujos.
- [x] Ajustes para adultos detrás del portón: cambiar nombre, sonido on/off y borrar progreso (1.2, PR 5).
- [x] Al final de la 1.2 se pasó a gratis con compra única (sección siguiente).

## Modelo de pago desde la 1.2: gratis + "Lunacuento completo"

- [x] Compra no consumible única `lunacuento_completo` (US$4,99, Compartir en familia), con StoreKit 2 directo en el módulo `Compras`: `Product.products`, `purchase`, `Transaction.updates` al arrancar, `Transaction.currentEntitlements`, verificación y `finish()`. Sin RevenueCat ni SDK.
- [x] Gratis: 2 primeros cuentos del estante, Lluvia, Memorice fácil, Letras A–E, 1 puzzle por nivel, 3 láminas, Mates y Comprensión nivel 1 (`MapaAcceso`, con pruebas). La Noche de cuentos recorre solo los cuentos abiertos.
- [x] Lo demás: candado suave (ícono, sin texto infantil; VoiceOver dice "Bloqueado") → portón para adultos → pantalla de compra.
- [x] Pantalla de compra solo tras el portón: qué incluye, precio de StoreKit (no fijo), Comprar, Restaurar compras (`AppStore.sync`), Términos y Privacidad. También desde Ajustes.
- [x] Quien compró la 1.0 (`AppTransaction.originalAppVersion`, número de build, < 4) tiene todo sin comprar; sin red, vale la última respuesta guardada. Interruptor solo DEBUG en Ajustes para simularlo (en sandbox y TestFlight vale "1.0").
- [x] `Configuracion/Lunacuento.storekit` en el esquema (Run) y prueba `SKTestSession` que compra y abre todo.
- [x] Versión 1.2, build 4 (primer build gratis).
- [ ] *(dueño)* Crear el producto en App Store Connect y pasar la app a gratis cuando la 1.0 esté publicada.
- [ ] *(verificar en dispositivo)* Comprar en sandbox, restaurar y simular comprador de la 1.0.
- [x] Términos y Privacidad abren `https://lunacuento.vercel.app/{es|en}/{terminos|privacidad}/` (las mismas URL de App Store Connect; las 4 responden 200), tras el portón.
- [x] Primer arranque sin decisión guardada (quien viene de la 1.0): no se muestran candados hasta que responde Compras o pasan 2 s (`EstadoAcceso.pendiente`, con pruebas).

## Transversal

- [x] Proyecto en `ios-nativo/`, SwiftUI, universal iPhone + iPad, mínimo iOS/iPadOS 18, bundle `com.lunacuento.app`, equipo N35DDQ394B.
- [x] Módulos Swift Package: Diseno, Contenido, Lector, Puzzle, Dibujo y Juegos.
- [x] La versión y el build salen de `project.yml` (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`). La 1.0 es el build 2; la 1.2, el build 3.
- [x] `xcodebuild build` y `xcodebuild test` sin errores (CI en cada push; `gate.sh --only` en la Mac).
- [x] Capturas en `docs/capturas-ios/` (iPhone 16 Pro y iPad Pro 13", claro y noche, y arranque).
- [x] Sin SDK de terceros (el paquete no tiene dependencias), sin trackers, sin anuncios y sin red en tiempo de ejecución.
- [x] Sin claves en el repo. Los créditos de OpenAI y ElevenLabs solo se usan con autorización explícita del dueño.
- [x] Textos en ES y EN. La interfaz general usa `Localizable.xcstrings`; Juegos y Dibujo usan `T("es", "en")` en código (decisión registrada).
  - [ ] *(verificar)* que no quede texto fijo en un solo idioma.
- [x] `scripts/exportar-contenido-ios.mjs` no se ejecuta: sobrescribe `Localizable.xcstrings`, que se edita a mano.
- [ ] Si un PR toca la web: `npm run build` y `npm run lint` en verde. No aplica a los PR solo iOS.

## Diseño

- [x] Tokens de CLAUDE.md en claro y noche, con los mismos nombres (`Paleta`).
- [x] Baloo 2 y Nunito embebidas y registradas; funcionan sin red.
- [x] Cielo nocturno vivo (luna, estrellas, luciérnagas), sin degradados decorativos ni emojis como íconos.
- [x] "Reducir movimiento" respetado: sin giros ni vuelos, cambio directo.
- [x] Ícono de la app y pantalla de inicio (luna `--sun` sobre `--night`), sin parpadeo blanco.
- [ ] *(verificar)* Botones ≥ 44 pt, contraste AA, etiquetas de VoiceOver en todas las pantallas y Dynamic Type en la interfaz de adultos. Hay unas 46 etiquetas; falta una revisión pantalla por pantalla.

## Contenido

- [x] 10 cuentos × 6 páginas, ES/EN, en JSON; `{n}` se sustituye por el nombre.
- [x] Ilustraciones convertidas desde `public/ilustraciones/` sin regenerar: 10 portadas y 60 páginas.
- [x] Narración grabada de los 10 cuentos con tiempos por palabra (`Narracion/`).
- [x] Pruebas de carga: todos los cuentos y páginas existen y tienen imagen (`ContenidoTests`).
- [x] Peso del `.app`: **37 MB** (archivo de la 1.0, build 2). Volver a medir al cerrar la 1.2.

## Cuentos

- [x] Estante de madera, portadas con volumen, filtros por tema.
- [x] Transición con zoom de la portada al lector (`matchedTransitionSource` y `.zoom`).
- [x] Tapa 3D que se abre; hoja que sigue el dedo con ancla en el lomo y sombra proporcional.
- [x] Umbral de ~35 % o gesto rápido, toque en los lados y flechas del teclado en iPad (`onKeyPress`).
- [x] Doble página en iPad horizontal; página única en vertical y en iPhone.
  - [ ] *(verificar)* Stage Manager.
- [x] Lectura acompañada con la palabra iluminada y pase de página solo.
- [x] Modo dormir: papel oscuro, voz lenta, temporizador de 10/20, "Buenas noches, {nombre}", pantalla activa.
- [x] Noche de cuentos: recorre todos los cuentos.
- [ ] *(verificar en dispositivo)* Con la pantalla bloqueada siguen la música y la página narrada en curso, pero el paso a la página siguiente no está garantizado. Ver el plan, "Ajustes del dueño", punto 2. Plan B ante un rechazo por 2.5.4: quitar `UIBackgroundModes` en la 1.0, build 3.

## Dibujo

- [x] PencilKit: dedo y Pencil, rechazo de palma, herramientas, goma, deshacer y rehacer.
- [x] Paleta de círculos grandes.
- [x] Relleno por píxeles portado de `raster-fill.ts`, con pruebas y sin fugas por huecos pequeños.
- [x] Galería local. Compartir o exportar solo tras el portón.
- [x] Láminas de los 10 cuentos más extras: 25 en `laminas.json`.

## Puzzle

- [x] Piezas con lengüetas (`Path`), arrastre con dedo o Pencil, imán con háptica y sonido.
- [x] Guía fantasma.
- [x] 4, 9, 16 o 24 piezas. Celebración (confeti, trofeo) y progreso guardado.
- [x] Pruebas unitarias del encaje y del catálogo (`PuzzleTests`).
- [x] Imágenes de los 10 cuentos: portada y 6 páginas de cada uno (`CatalogoPuzzle`).
  - [x] Prueba explícita "cada cuento tiene puzzle y lámina" (1.2, PR 6).

## Juegos (Mates y Comprensión)

- [x] Pestaña Juegos con tarjetas grandes; niveles con estrellas guardadas en el dispositivo.
- [x] Voz grabada en ES y EN para todas las preguntas y la retroalimentación (prueba de clips completos).
- [x] Tarjetas verticales en iPad, sin texto partido ni montado.

## Pulido y publicación

- [x] Háptica (`UIImpactFeedbackGenerator`) y sonidos (`AVAudioEngine`) en acciones clave, con botón de sonido (`lc_sound`).
- [x] `PrivacyInfo.xcprivacy` en la app.
- [x] `ITSAppUsesNonExemptEncryption = false` y categoría Educación.
- [ ] Confirmar la categoría Niños (Kids) y la franja de edad en App Store Connect.
- [x] Metadatos y capturas de App Store (iPhone 6,9" e iPad 13", ES).
- [x] Build subido con `scripts/testflight.sh`. La 1.0 (build 2) está en revisión de Apple.

## Versión 1.2 (`claude/lunacuento-ios-1.2`)

Se marca a medida que entran los PR del plan.

### Base
- [x] PR 1: Compras borrado, `CatalogoPuzzle.swift`, versión 1.2 build 3, `gate.sh` con `dormir`.
- [x] PR 2: esta auditoría reescrita para el modelo de US$4,99.

### Sonidos para dormir (módulo `Dormir`)
- [x] Lluvia, grillos, mar, ruido blanco y caja de música, sintetizados con `AVAudioEngine`: sin archivos de terceros y +0 MB.
- [x] Bucles sin salto audible en la costura; pico ≤ −3 dBFS (pruebas `DormirTests`).
- [x] Temporizador de 10/20/30 min con fundido final; la luna se apaga al terminar.
- [ ] *(verificar en dispositivo)* Sigue sonando con la pantalla bloqueada y se detiene sola al terminar (salvaguarda: buffers finitos, prueba sin pulso); Now Playing e interrupciones implementados.
- [x] Botón grande de pausa (≥ 88 pt). "Buenas noches, {nombre}" con el mismo texto y estilo que el lector.
- [x] Entrada desde Inicio ("Hora de dormir") y desde la cabecera de Cuentos.

### Memorice (en Juegos)
- [x] Parejas con personajes e ilustraciones de los 10 cuentos, sin imágenes nuevas.
- [x] Nivel fácil/medio/difícil (4/6/8 pares). **Sin edad**: no se pide ni se guarda.
- [x] Volteo 3D, con cambio directo si "Reducir movimiento" está activo.
- [x] Háptica, sonido y celebración; progreso guardado.
- [x] VoiceOver en cada carta.

### Letras (en Juegos)
- [x] Trazo con dedo o Pencil sobre el lienzo PencilKit compartido, con guía de puntos y flechas.
- [x] ES: A–Z + Ñ; EN: A–Z. Nivel fácil/medio/difícil, **sin edad**.
- [x] Evaluador de trazo con pruebas: aprueba el trazo guía y el trazo con ruido; rechaza el invertido en medio y difícil (en fácil se acepta, para niños de 3 años).
- [x] "L de Luna": palabra + ilustración de los cuentos. La voz **grabada** está conectada (`let-*`), pero **faltan los clips**: los genera el auditor desde `docs/ios/voz-1.2.md`.
  - Sin `AVSpeechSynthesizer`. Si falta un clip, no se lee nada.

### Mi biblioteca, Ajustes y puzzles (al final; Mi biblioteca y Ajustes pueden pasar a la 1.3)
- [x] Mi biblioteca: sigue leyendo, favoritos y leídos, con estado vacío.
- [x] Ajustes detrás del portón: nombre, sonido y borrar progreso (con confirmación).
- [x] Prueba de que cada cuento tiene puzzle y lámina.

### Uso sin leer (observación del dueño, niña de 3 años)
- [x] Fondo claro decorado con un motivo por sección, con movimiento muy lento (quieto con "Reducir movimiento").
- [x] Manito que enseña el gesto la primera vez y tras un rato sin actividad.
- [x] Instrucción hablada al entrar a Memorice, Letras, Puzzle y Dibujo, y nombre hablado al tocar pestañas y tarjetas (voz grabada).
- [x] Los 79 clips de `docs/ios/voz-1.2.md` (letras, instrucciones y secciones) están grabados (commit `4b65741`).
- [x] Memorice y Letras empiezan en fácil; ninguna acción infantil queda solo con texto (las tarjetas de nivel de Comprensión ahora tienen dibujo).
- [x] Probado con la niña: llega a cada juego y entiende qué hacer sin que nadie le lea (confirmado por el dueño, 10-dic).

### Arreglos de la auditoría 1.2
- [x] Dormir: reanudar, cambiar los minutos o cambiar el sonido ya no lo apaga. `sonarBucle()` estrena generación antes de `nodo.stop()`; tres pruebas con el motor real.
- [x] `VozJuegos.decirYLuego` ignora los toques repetidos mientras espera: la acción ocurre una sola vez (con prueba).
- [x] Al abrir un cuento o un juego con voz (Juegos, Puzzle, Dibujo), Hora de dormir se pausa si estaba sonando.

### Cierre de la 1.2
- [x] Probado en iPhone (confirmado por el dueño, 10-dic).
- [ ] Todo lo nuevo en iPhone y iPad, en vertical y en horizontal, claro y noche (capturas de CI con `[capturas]`).
- [ ] Peso del `.app` medido: **43 MB** (Release sin firmar, 10-dic) frente a 37 MB del archivo de la 1.0 build 2. Supera el objetivo de +1 MB. Hay que ver si la diferencia es de la 1.2 o ya venía de la 1.1 (los clips de voz de Juegos suman 2,7 MB) y medirlo con un archivo comparable.
- [x] Decisiones en `docs/ios/DECISIONES.md` y registro en `docs/ios/operaciones.md`.
