export const LANGS = ["es", "en"] as const;
export type Lang = (typeof LANGS)[number];

export function isLang(v: string): v is Lang {
  return (LANGS as readonly string[]).includes(v);
}

/** Sección de una página legal; `link` es un enlace externo (en la app pasa por el portón para adultos). */
export type LegalSection = { h: string; p: string; link?: { label: string; url: string } };

const es = {
  meta: {
    title: "Lunacuento · Cuentos con su nombre",
    description: "Cuentos ilustrados para niños de 0 a 7 años, con su nombre, narración y modo dormir.",
  },
  nav: { home: "Inicio", stories: "Cuentos", paint: "Pintar", library: "Mi biblioteca", libraryShort: "Biblioteca", app: "Descarga la app", soundOn: "Sonido activado: apagar", soundOff: "Sonido apagado: activar", menu: "Menú principal", lang: "Idioma", skip: "Saltar al contenido" },
  hero: {
    eyebrow: "Para niños de 0 a 7 años",
    hello: "¡Hola, {n}!",
    title: ["Cuentos que llevan", "su nombre hasta", "la luna."],
    lede: "Escúchalos, léelos y coloréalos.",
    nameLabel: "¿Cómo se llama tu peque?",
    namePlaceholder: "Emilia",
    cta: "Leer un cuento",
    bookLine: "Cuando la casa se quedó en silencio, {n} miró por la ventana…",
  },
  shelf: { title: "¡Elige un cuento!", forLabel: "para", note: "Toca un libro para abrirlo.", soon: "Pronto", open: "Abrir", all: "Todos", ages: "años", minutes: "min", more: "Ver todos los cuentos", ageFilter: "Filtrar por edad", ageGroups: ["Hasta 3 años", "4–5 años", "6–7 años"], forName: "para {n}", filters: "Filtrar por tema", empty: "Pronto habrá más cuentos de este tema." },
  features: [
    { title: "Con su nombre", text: "Tu peque es quien vive la aventura." },
    { title: "Escucha y lee", text: "Las palabras se iluminan al narrar." },
    { title: "Modo dormir", text: "Luz tenue y se apaga sola." },
  ],
  quick: {
    label: "¿Qué quieres hacer hoy?",
    read: { title: "Leer cuentos", text: "Elige un libro" },
    paint: { title: "Pintar dibujos", text: "Toca y colorea" },
  },
  mobile: { hi: "¡Hola!", change: "Cambiar nombre", done: "Listo", all: "Ver todos" },
  continue: { title: "Sigue leyendo", page: "Página {a} de {b}", resume: "Seguir leyendo" },
  news: { title: "Nuevos contenidos", badge: "Nuevo" },
  library: {
    title: "Mi biblioteca", continue: "Sigue leyendo", favs: "Favoritos", read: "Leídos", drawings: "Mis dibujos",
    emptyTitle: "Aquí vivirán tus cuentos", emptyText: "Toca el corazón de un cuento o termina de leer uno.", cta: "Elegir un cuento",
    loading: "Cargando tu biblioteca", noDrawings: "Todavía no hay dibujos.", paintCta: "Ir a pintar", again: "Leer otra vez", open: "Abrir",
    privacy: "Se guarda solo en este dispositivo.",
  },
  reader: {
    sleep: "Modo dormir", timer: "Apagar en", close: "Cerrar", prev: "Atrás", next: "Siguiente", end: "Fin",
    listen: "Escuchar", pause: "Pausa", color: "Colorear", hint: "Desliza la página con el dedo",
    goodnight: "Buenas noches", tapBack: "Toca para volver", noVoice: "Este navegador no tiene voz; las palabras se iluminan solas.",
    forName: "para {n}", closeBook: "Cerrar el libro", prevPage: "Página anterior", nextPage: "Página siguiente",
    pageOf: "Página {a} de {b}", timerOff: "Sin apagar", timerMin: "Apagar en {m} min", sleepOn: "Salir del modo dormir",
    again: "Leer otra vez", cover: "Tapa del cuento", favAdd: "Guardar en favoritos", favRemove: "Quitar de favoritos", toLibrary: "Volver a los cuentos", endMsg: "¡Terminaste el cuento, {n}!",
  },
  coloring: {
    title: "¡A pintar!", studio: "Taller de pintura", clear: "Borrar", colors: "Colores", drawing: "Dibujo para colorear", pick: "Elige un dibujo", all: "Todos",
    go: "Ir al taller", tools: "Herramientas", fill: "Relleno", brush: "Pincel", eraser: "Goma", size: "Grosor",
    sizes: { s: "Fino", m: "Medio", l: "Grueso" } as Record<string, string>, undo: "Deshacer", redo: "Rehacer", restart: "Empezar de nuevo",
    confirmTitle: "¿Empezar de nuevo?", confirmText: "Se borrará lo que pintaste en este dibujo.", yes: "Sí, borrar", no: "No", save: "Guardar imagen",
    autosave: "Tu dibujo se guarda solo en este dispositivo.", more: "Más dibujos", loading: "Preparando el dibujo…", loadFail: "No se pudo cargar el dibujo.", exportFail: "No se pudo guardar la imagen.", cats: "Categorías",
    catNames: { night: "Noche", forest: "Bosque" } as Record<string, string>, canvas: "Lienzo para pintar",
    names: { "#FFC94D": "Amarillo", "#FF6B9E": "Rosa", "#6D5BFF": "Violeta", "#4FA9F0": "Cielo", "#00C2AB": "Turquesa", "#FF8A4C": "Naranja", "#9C6A43": "Café", "#FFFFFF": "Blanco" } as Record<string, string>,
  },
  plans: {
    title: "La app",
    app: {
      free: "Gratis para empezar", name: "Lunacuento completo", price: "US$4,99", per: "pago único",
      feat: ["Todos los cuentos", "Todos los dibujos", "Puzzles y juegos", "Modo dormir", "Sin anuncios", "Sin suscripciones", "Compartir en familia"],
    },
    appStore: { small: "Descárgala en", big: "App Store" },
    soon: "Muy pronto en la App Store.",
  },
  gate: {
    title: "Solo para adultos", ask: "Resuelve para continuar", question: "¿Cuánto es {a} más {b}?",
    wrong: "Esa no es. Prueba con otra pregunta.", cancel: "Cancelar", answers: "Respuestas",
    numbers: ["tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve"],
  },
  enApp: {
    title: "Este cuento está en la app", text: "Léelo completo en la app de Lunacuento.",
    price: "US$4,99", once: "pago único", back: "Volver", pick: "Elegir otro cuento", tag: "En la app",
  },
  final: { title: "¿Leemos esta noche?", cta: "Abrir un cuento" },
  footer: { rights: "© 2026 Lunacuento", privacy: "Privacidad", terms: "Términos", support: "Soporte" },
  support: {
    title: "Soporte", path: "soporte", write: "Escríbenos:",
    faq: [
      { q: "¿Cómo cambio el nombre?", a: "En la pantalla de inicio, toca el lápiz junto al saludo y escribe el nombre nuevo. Se guarda solo en este dispositivo." },
      { q: "¿Funciona sin conexión?", a: "Sí. Los cuentos, la voz, los puzzles y los dibujos vienen dentro de la app: no necesita internet." },
      { q: "¿Cómo reporto un problema?", a: "Escríbenos al correo de arriba. Cuéntanos qué pasó y el modelo de tu iPhone o iPad." },
    ],
  },
  legal: {
    updated: "Última actualización: 10 de diciembre de 2026",
    back: "Volver al inicio",
    privacy: {
      title: "Privacidad",
      sections: [
        { h: "Lo único que se guarda", p: "El nombre del niño o niña y su actividad: el cuento por el que va, sus favoritos y sus dibujos. Todo queda solo en el dispositivo. No tenemos servidores y nada de esto sale del dispositivo." },
        { h: "Lo que no hay", p: "Sin cuentas, sin anuncios, sin rastreadores, sin analítica y sin SDK de terceros. La app solo se conecta con Apple para la compra y no pide permisos (cámara, micrófono, ubicación, contactos ni fotos)." },
        { h: "Compartir un dibujo", p: "Solo una persona adulta puede compartir un dibujo, después de la pregunta para adultos. Lo envía ella con el menú de compartir del sistema, al destino que elija." },
        { h: "Pago", p: "La app es gratis para empezar. \"Lunacuento completo\" (US$4,99) es una compra única dentro de la app, detrás de la pregunta para adultos. La hace una persona adulta con su cuenta de Apple y la cobra Apple; no vemos datos de pago. Sin suscripciones ni anuncios." },
        { h: "Esta web", p: "La web también guarda el nombre y la actividad solo en tu navegador. Como cualquier sitio, el servicio que la aloja (Vercel) puede registrar datos técnicos de acceso, como la dirección IP." },
        { h: "Borrar los datos", p: "Desinstala la app o borra los datos del sitio en tu navegador." },
        { h: "Contacto", p: "{correo}" },
      ] as LegalSection[],
    },
    terms: {
      title: "Términos",
      sections: [
        { h: "El servicio", p: "Lunacuento ofrece cuentos, puzzles y dibujos para leer, escuchar y pintar en familia. La app la compra una persona adulta con su cuenta de Apple." },
        { h: "Gratis y pago único", p: "La app es gratis y trae una parte para empezar (2 cuentos, juegos y dibujos). \"Lunacuento completo\" cuesta US$4,99, es una compra única dentro de la app y abre todo; la cobra Apple. Sin suscripciones. Se comparte con la familia mediante Compartir en familia." },
        { h: "Restaurar compras", p: "Si cambias de dispositivo o reinstalas la app, toca \"Restaurar compras\" en la pantalla de compra (detrás de la pregunta para adultos), con la misma cuenta de Apple." },
        { h: "Quienes compraron la app antes", p: "Si compraste la versión de pago anterior de la app, tienes todo incluido sin volver a pagar." },
        { h: "Reembolsos", p: "Los reembolsos los gestiona Apple, según las reglas de la App Store." },
        { h: "Uso", p: "Los cuentos y dibujos son para uso personal y familiar. Puedes imprimir los dibujos para colorear en casa." },
        { h: "Cambios", p: "Si cambiamos estos términos, lo avisaremos en el sitio antes de que apliquen." },
        { h: "Contacto", p: "{correo}" },
      ],
    },
  },
  notFound: { title: "Esta página se perdió en la noche", cta: "Volver al inicio" },
};

const en: typeof es = {
  meta: {
    title: "Lunacuento · Stories with their name",
    description: "Illustrated stories for kids ages 0 to 7, with their name, narration and a sleep mode.",
  },
  nav: { home: "Home", stories: "Stories", paint: "Paint", library: "My library", libraryShort: "Library", app: "Get the app", soundOn: "Sound on: turn off", soundOff: "Sound off: turn on", menu: "Main menu", lang: "Language", skip: "Skip to content" },
  hero: {
    eyebrow: "For kids ages 0 to 7",
    hello: "Hi, {n}!",
    title: ["Stories that carry", "their name all the", "way to the moon."],
    lede: "Listen, read and color them.",
    nameLabel: "What's your little one's name?",
    namePlaceholder: "Emma",
    cta: "Read a story",
    bookLine: "When the house went quiet, {n} looked out the window…",
  },
  shelf: { title: "Pick a story!", forLabel: "for", note: "Tap a book to open it.", soon: "Soon", open: "Open", all: "All", ages: "yrs", minutes: "min", more: "See all stories", ageFilter: "Filter by age", ageGroups: ["Up to 3 yrs", "4–5 yrs", "6–7 yrs"], forName: "for {n}", filters: "Filter by topic", empty: "More stories on this topic are coming soon." },
  features: [
    { title: "With their name", text: "Your little one lives the adventure." },
    { title: "Listen and read", text: "Words light up as it reads." },
    { title: "Sleep mode", text: "Dim light, and it turns itself off." },
  ],
  quick: {
    label: "What do you want to do today?",
    read: { title: "Read stories", text: "Pick a book" },
    paint: { title: "Paint pictures", text: "Tap and color" },
  },
  mobile: { hi: "Hi!", change: "Change name", done: "Done", all: "See all" },
  continue: { title: "Keep reading", page: "Page {a} of {b}", resume: "Keep reading" },
  news: { title: "New content", badge: "New" },
  library: {
    title: "My library", continue: "Keep reading", favs: "Favorites", read: "Finished", drawings: "My drawings",
    emptyTitle: "Your stories will live here", emptyText: "Tap the heart on a story or finish reading one.", cta: "Pick a story",
    loading: "Loading your library", noDrawings: "No drawings yet.", paintCta: "Go paint", again: "Read again", open: "Open",
    privacy: "Saved only on this device.",
  },
  reader: {
    sleep: "Sleep mode", timer: "Stop in", close: "Close", prev: "Back", next: "Next", end: "The end",
    listen: "Listen", pause: "Pause", color: "Color", hint: "Swipe the page with your finger",
    goodnight: "Good night", tapBack: "Tap to go back", noVoice: "This browser has no voice; words will light up on their own.",
    forName: "for {n}", closeBook: "Close the book", prevPage: "Previous page", nextPage: "Next page",
    pageOf: "Page {a} of {b}", timerOff: "Don't stop", timerMin: "Stop in {m} min", sleepOn: "Leave sleep mode",
    again: "Read again", cover: "Story cover", favAdd: "Save to favorites", favRemove: "Remove from favorites", toLibrary: "Back to stories", endMsg: "You finished the story, {n}!",
  },
  coloring: {
    title: "Time to paint!", studio: "Paint studio", clear: "Clear", colors: "Colors", drawing: "Coloring page", pick: "Pick a drawing", all: "All",
    go: "Go to the studio", tools: "Tools", fill: "Fill", brush: "Brush", eraser: "Eraser", size: "Thickness",
    sizes: { s: "Thin", m: "Medium", l: "Thick" } as Record<string, string>, undo: "Undo", redo: "Redo", restart: "Start over",
    confirmTitle: "Start over?", confirmText: "What you painted on this drawing will be erased.", yes: "Yes, erase", no: "No", save: "Save image",
    autosave: "Your drawing is saved only on this device.", more: "More drawings", loading: "Getting the drawing ready…", loadFail: "The drawing couldn't be loaded.", exportFail: "The image couldn't be saved.", cats: "Categories",
    catNames: { night: "Night", forest: "Forest" } as Record<string, string>, canvas: "Painting canvas",
    names: { "#FFC94D": "Yellow", "#FF6B9E": "Pink", "#6D5BFF": "Violet", "#4FA9F0": "Sky", "#00C2AB": "Turquoise", "#FF8A4C": "Orange", "#9C6A43": "Brown", "#FFFFFF": "White" } as Record<string, string>,
  },
  plans: {
    title: "The app",
    app: {
      free: "Free to start", name: "Lunacuento complete", price: "US$4.99", per: "one-time purchase",
      feat: ["Every story", "Every drawing", "Puzzles and games", "Sleep mode", "No ads", "No subscriptions", "Family Sharing"],
    },
    appStore: { small: "Download on the", big: "App Store" },
    soon: "Coming soon to the App Store.",
  },
  gate: {
    title: "Grown-ups only", ask: "Solve this to continue", question: "What is {a} plus {b}?",
    wrong: "Not quite. Try a new question.", cancel: "Cancel", answers: "Answers",
    numbers: ["three", "four", "five", "six", "seven", "eight", "nine"],
  },
  enApp: {
    title: "This story is in the app", text: "Read it in full in the Lunacuento app.",
    price: "US$4.99", once: "one-time purchase", back: "Back", pick: "Pick another story", tag: "In the app",
  },
  final: { title: "Story time tonight?", cta: "Open a story" },
  footer: { rights: "© 2026 Lunacuento", privacy: "Privacy", terms: "Terms", support: "Support" },
  support: {
    title: "Support", path: "support", write: "Write to us:",
    faq: [
      { q: "How do I change the name?", a: "On the home screen, tap the pencil next to the greeting and type the new name. It is saved only on this device." },
      { q: "Does it work offline?", a: "Yes. The stories, the voice, the puzzles and the drawings are inside the app: no internet needed." },
      { q: "How do I report a problem?", a: "Write to the email above. Tell us what happened and your iPhone or iPad model." },
    ],
  },
  legal: {
    updated: "Last updated: December 10, 2026",
    back: "Back to home",
    privacy: {
      title: "Privacy",
      sections: [
        { h: "The only thing we keep", p: "The child's name and their activity: the story they are on, their favorites and their drawings. Everything stays on the device. We have no servers and none of this leaves the device." },
        { h: "What there isn't", p: "No accounts, no ads, no trackers, no analytics and no third-party SDKs. The app only connects to Apple for the purchase and asks for no permissions (camera, microphone, location, contacts or photos)." },
        { h: "Sharing a drawing", p: "Only an adult can share a drawing, after the grown-ups question. They send it with the system share menu, to wherever they choose." },
        { h: "Payment", p: "The app is free to start. \"Lunacuento complete\" (US$4.99) is a one-time in-app purchase, behind the grown-ups question. An adult buys it with their Apple account and Apple charges for it; we never see payment details. No subscriptions and no ads." },
        { h: "This website", p: "The website also keeps the name and activity only in your browser. Like any site, the service that hosts it (Vercel) may log technical access data, such as the IP address." },
        { h: "Deleting data", p: "Uninstall the app, or clear this site's data in your browser." },
        { h: "Contact", p: "{correo}" },
      ] as LegalSection[],
    },
    terms: {
      title: "Terms",
      sections: [
        { h: "The service", p: "Lunacuento offers stories, puzzles and drawings to read, listen to and color as a family. The app is bought by an adult with their Apple account." },
        { h: "Free with a one-time purchase", p: "The app is free and includes a part to get started (2 stories, games and drawings). \"Lunacuento complete\" costs US$4.99, is a one-time in-app purchase and unlocks everything; Apple charges for it. No subscriptions. It is shared with your family through Family Sharing." },
        { h: "Restoring purchases", p: "If you switch devices or reinstall the app, tap \"Restore purchases\" on the purchase screen (behind the grown-ups question), with the same Apple account." },
        { h: "Earlier buyers", p: "If you bought the earlier paid version of the app, you get everything included without paying again." },
        { h: "Refunds", p: "Refunds are handled by Apple, under the App Store's rules." },
        { h: "Use", p: "Stories and drawings are for personal and family use. You can print the coloring pages at home." },
        { h: "Changes", p: "If we change these terms, we will post a notice on the site before they apply." },
        { h: "Contact", p: "{correo}" },
      ],
    },
  },
  notFound: { title: "This page got lost in the night", cta: "Back to home" },
};

export const DICT = { es, en };
export type Dict = typeof es;

export function getDict(lang: Lang): Dict {
  return DICT[lang];
}

export const DEFAULT_NAME: Record<Lang, string> = { es: "Emilia", en: "Emma" };
