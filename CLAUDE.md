# Lunacuento

> **Giro de plataforma:** la app pasa a ser **nativa SwiftUI para iPhone y iPad** (Cuentos, Puzzle y Dibujo). **Capacitor y Android quedan en pausa** (no son plan vigente). La web sigue como vitrina. El diseño, los cuentos, las ilustraciones y los tokens siguen vigentes. Especificación en `docs/ios/ESPECIFICACION.md`; auditoría en `docs/AUDITORIA-IOS.md`; código en `ios-nativo/` (fases F0–F5, un PR por fase). Sin RevenueCat ni SDK de terceros: StoreKit 2 directo.
>
> **Modelo vigente (decisión del dueño, 10-dic-2026): app GRATIS + compra única no consumible "Lunacuento completo"** (`lunacuento_completo`, US$4,99, con Compartir en familia y Restaurar compras), con StoreKit 2 directo en el módulo `Compras` (sin RevenueCat ni SDK). La compra solo se ve tras el portón para adultos.
>
> **Publicada en la App Store el 11-dic-2026** (1.2 build 5, etiqueta `v1.2-build5`): https://apps.apple.com/cl/app/lunacuento/id6845275845. Disponible en 147 países, sin la UE ni China.
>
> **1.3 (build 6), lista para subir (24-dic-2026), sin publicar aún.** Idea central: *"YouTube lo despierta; Lunacuento lo duerme"*. El niño de los cuentos se llama **Nico** (ES y EN): la app **ya no pide ni usa el nombre del niño** y los cuentos se narran **solo con voz grabada**. Sin barra de pestañas: Inicio con portada a pantalla completa → Cuentos, Pintar, Jugar; estante sin filtros; la luna es el modo dormir (brillo bajo, cuento, nana, pantalla apagada, audio con el teléfono bloqueado) y cada noche leída enciende una de treinta lunas. Detalle en `docs/ios/DECISIONES.md` ("Versión 1.3").
>
> **Detalle del modelo:** Gratis: 2 primeros cuentos, Lluvia en Hora de dormir, Memorice fácil, Letras A–E, 1 puzzle por nivel, 3 láminas, Mates y Comprensión nivel 1; lo demás lleva candado suave → portón → pantalla de compra. El acceso completo viene solo de la compra (`Transaction.currentEntitlements`). La 1.0 de pago se retiró de revisión y nunca se vendió: la primera versión pública es la 1.2. El campo `premium` de `cuentos.json` sigue ignorado (manda el orden del estante). El producto y el precio en App Store Connect los gestiona el dueño. *(La 1.0 de pago se retiró de revisión antes de publicarse; no hay compradores anteriores.)*

Web premium y bilingüe (español / inglés) de cuentos digitales para niños de 0 a 7 años. Los cuentos los protagoniza Nico; cada uno se puede leer o escuchar con las palabras iluminándose, tiene modo dormir y un dibujo para colorear. Modelo vigente: **app gratis en la App Store** con una parte abierta para empezar y una **compra única no consumible, "Lunacuento completo" (US$4,99)**, que abre todo (ver la nota de arriba). La web es una **vitrina**: muestra la app, deja leer cuentos de muestra y lleva a la App Store; no cobra nada.

Responde y comenta siempre en español. Los textos visibles van en ES y EN.

## Roles

- **Claude Code** construye el producto en este repo.
- **Claude (chat)** audita cada fase contra `docs/AUDITORIA.md`. Antes de cerrar una fase, revisa tú esa lista y anota en el PR qué cumpliste y qué quedó pendiente.

## Stack (decidido)

- Next.js 15 (App Router, TypeScript). Sin Tailwind: CSS propio con tokens en `:root` (`src/app/globals.css`).
- **Sitio 100 % estático** (`output: "export"`, carpeta `out/`), publicado en Vercel (lunacuento.vercel.app). Sin middleware, sin rutas de servidor, sin cookies ni SSR. Todas las rutas se generan con `generateStaticParams`.
- Rutas por idioma: `/es/...` y `/en/...`; `/` redirige **en el cliente** según el idioma guardado o `navigator.languages`.
- Todo local para poder leer sin conexión: ilustraciones en el repo, fuentes embebidas con `next/font` (nada de CDN obligatorio).
- Monetización: **app gratis + compra única no consumible "Lunacuento completo" (`lunacuento_completo`, US$4,99)** con StoreKit 2 directo en la app iOS nativa: Restaurar compras (`AppStore.sync`) y Compartir en familia. Sin suscripciones, sin anuncios, sin RevenueCat ni SDK de terceros. La web no vende nada. **Sin Supabase ni Lemon Squeezy.**
- La web (Vercel) es vitrina: un solo botón a la App Store (`src/lib/stores.ts`, app publicada el 11-dic-2026: https://apps.apple.com/cl/app/lunacuento/id6845275845). Sin Google Play (Android en pausa). Términos y Privacidad de la web (`/es|en/terminos/`, `/es|en/privacidad/`) son los que enlaza la app y App Store Connect.

## Referencias en el repo

- `docs/diseno/*.dc.html`: diseño **anterior** (Fredoka/Atkinson, noche `#27317A`, amarillo `#FFB703`). **Ya no manda en colores ni tipografía** (ver sección Diseño). Se conserva solo como referencia de la **estructura y la mecánica del libro** (`Libro`, `Libro-Movil`). Ignorar `<x-dc>`, `<helmet>` y DCLogic.
- `docs/capturas/antes/`: capturas del diseño anterior (para comparar). `docs/capturas/`: estado actual (se regenera con `npm run capturas`).
- `docs/prototipo-v2.html`: prototipo anterior, solo como referencia de estructura; su paleta quedó reemplazada por `docs/diseno/`.
- `docs/referencia/stories.ts`: los 2 cuentos completos en ES/EN, títulos "Pronto" y tipos de datos. Reutilizar.
- `docs/referencia/i18n.ts`: diccionario de textos ES/EN ya recortado (poco texto, pensado para niños).
- `docs/referencia/art.ts`: ilustraciones vectoriales provisorias deterministas y dibujos para colorear.

## Fases

1. **Web y lector** (prioridad): home vitrina, estante, lector-libro, colorear, planes (una sola tarjeta: "Gratis para empezar · Lunacuento completo US$4,99, pago único", con botón a la App Store, sin cobro en la web), selector ES/EN. Compatible con exportación estática.
2. **App nativa iOS (SwiftUI)**, que reemplazó al plan con Capacitor (Capacitor y Android en pausa). Ver `docs/ios/ESPECIFICACION.md`. La 1.2 (build 5) está publicada: app gratis + compra única "Lunacuento completo" con StoreKit 2, candados suaves, portón para adultos, Restaurar compras y Compartir en familia.
3. **Imágenes**: ilustraciones definitivas con la API de OpenAI, **siempre modelo `gpt-image-2`**, con una guía de estilo única para que todos los cuentos se vean de la misma familia aunque los personajes cambien. Se guardan como archivos locales.
4. **Voz**: narración grabada con ElevenLabs (Lizy en ES, Deena en EN) con tiempos por palabra para iluminar el texto. En la app iOS los cuentos usan solo la voz grabada; la web conserva `speechSynthesis` del navegador como respaldo. Audios locales.
5. **Contenido**: llegar a 10 cuentos para el lanzamiento.

**No usar créditos de OpenAI ni ElevenLabs sin autorización explícita del dueño.** Hasta entonces solo se preparan los tipos de datos (`image`, `audio`); no se hacen llamadas de prueba ni de generación.

Cada fase en su propio PR, con commits pequeños. `npm run build` y `npm run lint` sin errores antes de abrir el PR.

## Requisitos de experiencia

**Para niños: poco texto, botones grandes, cero ruido.** Títulos cortos ("Elige un cuento", "¡A colorear!"). Nada de párrafos de marketing.

### Estante (biblioteca)
- Libros parados sobre estantes de madera, con tapa ilustrada, título y edad. Al pasar el dedo o el mouse el libro se levanta un poco.
- Los títulos próximos aparecen como libros con cinta "Pronto".
- Filtros por tema (miedo a la oscuridad, compartir, hora de dormir…).
- Tocar un libro abre `/[lang]/cuento/[id]`.

### Lector con formato de libro real
- Debe **parecer un libro físico**: tapa dura visible alrededor de las páginas (color de la tapa del cuento), lomo al centro con sombra, canto de hojas apiladas en los bordes, papel cálido.
- **Apertura**: el libro aparece cerrado y la tapa gira en 3D para abrirse.
- **Pasar página con el dedo**: con pointer events, la hoja **sigue el dedo** mientras se arrastra (rotateY proporcional al desplazamiento). Al soltar: si pasó ~35% o fue un swipe rápido, termina de pasar; si no, vuelve a su lugar. Tocar el lado derecho/izquierdo también pasa página. Flechas del teclado en desktop. Sombra dinámica sobre la hoja según el avance.
- **Desktop**: doble página (ilustración izquierda, texto derecha). **Móvil**: una sola página tipo libro (ilustración arriba, texto abajo) que se pasa girando sobre el lomo izquierdo. Nunca un simple fade.
- `touch-action: pan-y` en el libro para que el scroll vertical siga funcionando.
- Lectura acompañada: el texto se divide en palabras y se ilumina la que se está narrando. Al terminar una página, pasa sola con la animación.
- Modo dormir: papel oscuro y cálido, letra más grande, voz más lenta, temporizador de 10/20 min que termina en una pantalla "Buenas noches" (sin nombre). Pedir `wakeLock` si está disponible.
- Respetar `prefers-reduced-motion` (sin giros, cambio directo).

### Personaje (desde la 1.3)
- El niño de los cuentos se llama **Nico**, en ES y EN. No hay `{n}` ni personalización: ni la app ni la web piden, guardan o muestran el nombre del niño.
- No prometer "su nombre" en ningún texto de la app, la web o la tienda. Cuidar que Nico no se confunda con Teo, Beto o Tilo.

### Colorear
- Un dibujo por cuento (más extras): tocar una zona la pinta con el color elegido (por píxeles en los dibujos generados, por zonas en el SVG de respaldo). Paleta grande y táctil, deshacer/rehacer, reiniciar con confirmación. Más adelante: descarga PDF.

## Diseño

> **Rediseño premium vigente. No volver al diseño anterior** (Fredoka + Atkinson Hyperlegible, noche `#27317A`, amarillo `#FFB703`, fondo crema `#FFF7EA`, coral `#FF6F61`). Esos valores están obsoletos: cualquier sesión nueva debe usar los tokens y tipografías de abajo.

Dirección: **noche amable y cuento ilustrado, con acabado de app premium**. Hero de cielo nocturno violeta con luna y estrellas; el resto luminoso, cálido y ordenado. Cuidado en jerarquía y espacio, no una colección de juguetes: sombras suaves, pocos brillos, **sin degradados decorativos**, sin glassmorphism, sin emojis como íconos. Contraste AA obligatorio.

Tokens (modo claro; el modo oscuro usa los mismos nombres en `globals.css`):

```css
--bg:#F6F8FF; --surface:#FFFFFF; --ink:#0F1B3D; --muted:#5A6385; --line:#E1E5F7;
--violet:#6D5BFF; --violet-ink:#4F3FD6; --violet-soft:#E8E5FF; --violet-shadow:#4B3BD1;   /* primario */
--sun:#FFC94D; --sun-ink:#3A2A00; --sun-soft:#FFF0C2;                                       /* amarillo mágico: luna, acentos, CTA sobre noche */
--rose:#FF6B9E; --mint:#00C2AB; --mint-soft:#D9F6F1; --sky:#4FA9F0; --grape:#7C6CF0;
--night:#2D2877; --night-2:#3D36A0; --moon-text:#FFF8E7; --moon-muted:#D5D2FA;
--wood:#E3A35F; --wood-edge:#F4C58F; --paper:#FFFDF6; --paper-ink:#0F1B3D; --edge:#EADFC6;
```

- Contraste medido: blanco sobre `--violet` 4,57:1 (solo texto en negrita ≥16 px o grande); **texto violeta sobre fondo claro usa `--violet-ink`** (6,56:1), nunca `--violet`. Tinta sobre `--sun` 11:1.
- Botones primarios: **violeta con texto blanco** sobre fondos claros (`.btn-violet`, chips activos, herramienta activa) y **amarillo con texto oscuro** sobre fondos de noche (`.btn-sun`: hero, compra, lector, CTA final).
- Foco visible: contorno violeta (`--violet-ink`) en fondos claros, amarillo en fondos de noche.
- Tipografías (`src/lib/fonts.ts`, next/font/google): **Baloo 2** (títulos 600/700 y texto de los cuentos 500) + **Nunito** (interfaz y lectura de apoyo 400–800). Variables `--font-baloo` y `--font-nunito`.
- Tarjetas redondeadas de **20–24 px** (`--r-card: 22px`), sombra suave `--shadow-card`. Los botones siguen siendo píldoras de ≥44 px con sombra sólida inferior (baja 3 px al presionar).
- Animaciones sutiles de 150–300 ms; todo respeta `prefers-reduced-motion`.
- Mobile-first: probar en 375, 768, 1280 px. Sin scroll horizontal. Móvil: **navegación inferior** (Inicio, Cuentos, Pintar, Biblioteca).
- El lector sigue siendo un **libro** (tapa 3D, hoja que sigue el dedo, doble página en escritorio, página única en móvil): el rediseño cambia colores y tipografía, **nunca la mecánica**.
- Ícono y splash de la app: luna `--sun` sobre `--night` (`assets/*.svg`, `npm run assets`).

## Estructura de la experiencia

- Navegación: **Inicio, Cuentos, Pintar, Mi biblioteca** (`/[lang]`, `/cuentos`, `/pintar`, `/biblioteca`). Header en escritorio/tablet, barra inferior en móvil, barra mínima en la app nativa. Páginas con `Shell`; el lector es pantalla completa sin navegación.
- Inicio móvil (≤760 px): saludo "¡Hola!", dos accesos grandes ilustrados (`acceso-leer`, `acceso-pintar`), fila horizontal "Sigue leyendo" (solo con progreso), fila de portadas y barra inferior fija.
- Inicio escritorio y tablet: **hero integrado** (`HeroStage`): "¡Elige un cuento!", filtros por tema y estante de portadas con volumen sobre la ilustración `hero-inicio` **a sangre completa** (`cover`, sin fundidos ni viñeta; alto ≈540–620 px; niño y zorro a la izquierda, castillo a la derecha; contenido centrado en vertical y empezando en `--stage-left`). Debajo: "Sigue leyendo" (solo con progreso), "Nuevos contenidos" (**solo si algún cuento tiene `isNew: true`**; hoy ninguno), miniaturas para pintar, planes y CTA final. No inventar novedades ni frases como "cuentos nuevos cada semana".
- Taller de pintura (`/pintar`): dibujo grande al centro, paleta de círculos y barra de herramientas con íconos (pincel, relleno, goma, deshacer, rehacer; reiniciar y guardar arriba). Dos motores: **raster** (dibujos de línea generados, relleno **por píxeles** sobre zonas cerradas, `src/lib/raster-fill.ts`) y **SVG** (los 3 dibujos vectoriales de respaldo, por zonas). Un dibujo usa raster si su imagen está en el manifiesto. Exportar PNG solo en la web (en la app falta el plugin de compartir/archivos). Los dibujos raster no se pintan con teclado (los SVG sí). **No agregar botones que no funcionen.**
- Mi biblioteca: sigue leyendo, favoritos, leídos y mis dibujos; estado vacío y esqueleto de carga.
- Persistencia solo en `localStorage` del dispositivo: `lc_library` (progreso, favoritos, leídos), `lc_paint` (dibujos pintados), `lc_lang`. Sin avatar, foto, campanita de notificaciones ni perfiles.
- Ilustraciones definitivas: `docs/guia-ilustracion.md` (estilo único) y `scripts/generar-ilustraciones.mjs` (se ejecuta en la Mac del dueño con `OPENAI_API_KEY` del entorno, siempre `gpt-image-2`, tope de gasto 8 US$ con contador). Salen a `public/ilustraciones/` + `manifest.json`; la web usa el manifiesto y, si falta una imagen, el placeholder vectorial marcado `ILUSTRACION-PENDIENTE` (`grep -rn ILUSTRACION-PENDIENTE src`). **No generar imágenes ni audio sin autorización**; nunca guardar la clave en el repo.
- Portón para adultos: en la app iOS, la compra, Restaurar compras, Ajustes y compartir dibujos van solo detrás del portón; sin enlaces externos ni publicidad en las vistas infantiles. La web no tiene compras (`NEXT_PUBLIC_MODO_PRUEBA` ya no existe).

## Datos y seguridad

- Sin backend propio: no hay cuentas ni base de datos. La compra "Lunacuento completo" la cobra Apple y la app la verifica en el dispositivo con StoreKit 2 (`VerificationResult`, `Transaction.currentEntitlements`, `finish()`); la última decisión se guarda localmente (`lc_acceso_completo`). Un reembolso vuelve a cerrar el contenido.
- Nunca guardar claves en el repo. Si una fase futura necesita variables, documentarlas en `.env.example` con valores vacíos.
- El sitio debe funcionar completo (cuentos gratis, estante, colorear) sin conexión una vez cargado y sin ninguna variable de entorno.

## Privacidad (contenido infantil)

- De los niños solo se guarda su actividad en la app (cuento por el que van, favoritos, dibujos pintados, lunas encendidas); no se pide ni se guarda el nombre, y todo en el dispositivo (`localStorage`). Nada de fotos, avatares, edad exacta ni datos sensibles; nada sale del dispositivo.
- La compra única la hace una persona adulta, tras el portón, con su cuenta de Apple; Apple la cobra y no vemos datos de pago. Se puede restaurar y compartir con la familia; los reembolsos los gestiona Apple. Sin anuncios ni trackers de terceros. La app solo se conecta con Apple para la compra.
- Páginas de Privacidad y Términos enlazadas en el footer de la web y desde la pantalla de compra de la app.

## Contenido

- Cada cuento: 6 páginas, ES y EN, un valor/tema, rango de edad, minutos de lectura, color de tapa, página de portada y dibujo para colorear.
- Revisar cada texto antes de publicarlo: frases cortas, vocabulario simple, final tranquilo (son cuentos para antes de dormir).

## Emoción y acabado premium (ronda 5)

- **Sonido** (`src/lib/sound.ts`, `docs/sonidos.md`): todo sintetizado con Web Audio (sin archivos ni licencias de terceros). Nada suena antes de la primera interacción; botón on/off en el encabezado y el lector (`lc_sound`). Ganchos: `data-sound` en botones, `playSound(nombre)`.
- **Apertura del libro**: al tocar una portada del estante, `BookFlyer` la hace volar al centro; el lector la recibe cerrada, flota ~1,1 s con brillo y la tapa se abre en ~1,4 s con destellos. Con `prefers-reduced-motion`: sin vuelo, sin giros.
- **Lector con escenografía** (`ReaderScene`): fondo nocturno desde la portada, viñeta, estrellas, luciérnagas, mesa de madera; modo dormir apaga la escena. Al terminar: pantalla final con "Leer otra vez" y "Colorear".
- **Modo oscuro = noche mágica**: secciones claras pasan a azul-violeta con estrellas; tarjetas claras con brillo suave.
- **Nitidez**: `scripts/ampliar-ilustraciones.mjs` (upscaler local gratuito, ver `docs/ampliar-ilustraciones.md`).
- **Páginas ilustradas**: grupo `paginas` (18 imágenes) preparado en `scripts/ilustraciones.config.mjs`, **sin generar**; el lector las usa si existen (`pagina-<cuento>-<n>`). Presupuesto en `docs/presupuesto-ilustraciones.md`.

## Ciclo corto iOS

- **Un objetivo por prompt.** Una tarea cerrada, no una fase entera.
- **Tope de 30 minutos** de trabajo por prompt. Si no alcanzas, **reporta lo que falta** (qué quedó hecho, qué no y por qué) en vez de seguir sin parar.
- **Pruebas solo de lo tocado**: `ios-nativo/scripts/gate.sh --only <módulos>` (tabla de comprobaciones por módulo dentro del script y en `docs/ios/operaciones.md`).
- **CI de iOS**: cada push compila y corre las pruebas unitarias (~10 min), sin capturas. Las capturas del simulador (iPhone 16 Pro e iPad Pro 13", claro y noche) corren solo al cerrar la fase: con `workflow_dispatch` o con `[capturas]` en el mensaje del último commit. Sin corridas duplicadas (push + pull_request).
- **Fusión de PRs**: rebase, historia lineal (sin merge commits), nunca `--force`.
  - **Los PR de fase (F1 en adelante) NO se fusionan solos.** Tras el CI verde, deja la nota de auditoría en el PR y espera la auditoría de Claude (chat) y la autorización del dueño.
  - **Los PR de proceso sí los puede fusionar Claude Code** cuando el dueño lo autoriza.
- **`gate.sh` solo corre en Mac** (necesita Xcode). En la nube la verificación es el CI de GitHub Actions.
- **Cierre de fase opcional en la Mac del dueño**: `ios-nativo/scripts/mac-gate.sh`. No es requisito: la puerta es el CI en la nube.
- Decisiones no obvias por fase en `docs/ios/DECISIONES.md`; registro de builds en `docs/ios/operaciones.md`. Las especificaciones e informes del dueño viven en `docs/audit/` (fuera de git); `docs/AUDITORIA-IOS.md` sí se versiona.
