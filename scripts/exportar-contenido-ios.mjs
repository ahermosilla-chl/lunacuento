// Exporta el contenido de la web a la app iOS:
//  - ios-nativo/Modulos/Sources/Contenido/cuentos.json  (desde src/lib/stories.ts)
//  - ios-nativo/Modulos/Sources/Contenido/Localizable.xcstrings  (desde src/lib/i18n.ts + textos propios de la app)
// Uso: node --experimental-strip-types scripts/exportar-contenido-ios.mjs
import { writeFileSync } from "node:fs";
import { STORIES, COMING_SOON, VALUES, FILTERS } from "../src/lib/stories.ts";
import { DICT, DEFAULT_NAME } from "../src/lib/i18n.ts";

const OUT = "ios-nativo/Modulos/Sources/Contenido";
const PORTADAS = {
  "la-lampara-de-la-luna": "portada-lampara-de-la-luna",
  "tilo-y-las-moras": "portada-tilo-y-las-moras",
  "el-dragon-que-no-podia-dormir": "portada-dragon-que-no-podia-dormir",
  "primer-dia-de-jardin": "portada-primer-dia-de-jardin",
  "un-hermanito-en-casa": "portada-un-hermanito-en-casa",
  "adios-chupete": "portada-adios-chupete",
  "el-doctor-de-peluche": "portada-el-doctor-de-peluche",
  "un-dia-gris": "portada-un-dia-gris",
  "el-columpio-de-dos": "portada-el-columpio-de-dos",
  "la-sonrisa-de-la-luna": "portada-la-sonrisa-de-la-luna",
};
const bi = (o) => ({ es: o.es, en: o.en });

const cuentos = STORIES.map((s) => ({
  id: s.id,
  titulo: bi(s.title),
  resumen: bi(s.blurb),
  temas: s.values,
  edad: s.age,
  minutos: s.minutes,
  color: s.color,
  portada: PORTADAS[s.id],
  paginaPortada: s.coverPage,
  colorear: `colorear-${s.coloring}`,
  premium: s.premium,
  paginas: s.pages.map((p, i) => ({
    escena: p.scene,
    texto: bi(p.text),
    imagen: `pagina-${s.id}-${i + 1}`,
    // Narración con ElevenLabs: se llena en la fase de voz (sin generar nada todavía).
    audio: null,
  })),
}));
const pronto = COMING_SOON.map((b) => ({
  id: b.id, titulo: bi(b.title), color: b.color, edad: b.age, temas: b.values, portada: PORTADAS[b.id],
}));
const temas = Object.fromEntries(Object.entries(VALUES).map(([k, v]) => [k, bi(v)]));
const nombres = { es: DEFAULT_NAME.es, en: DEFAULT_NAME.en };
writeFileSync(`${OUT}/cuentos.json`, JSON.stringify({ cuentos, pronto, temas, filtros: FILTERS, nombrePorDefecto: nombres }, null, 1) + "\n");

// ---- String Catalog ----
const SECCIONES = ["nav", "shelf", "reader", "coloring", "library", "continue", "quick", "mobile", "news", "gate", "buy"];
function aplanar(obj, pref, out) {
  for (const [k, v] of Object.entries(obj)) {
    const clave = `${pref}.${k}`;
    if (typeof v === "string") out[clave] = v;
    else if (Array.isArray(v)) v.forEach((x, i) => { if (typeof x === "string") out[`${clave}.${i}`] = x; });
    else if (v && typeof v === "object") aplanar(v, clave, out);
  }
}
const claves = {};
for (const lang of ["es", "en"]) {
  const plano = {};
  for (const sec of SECCIONES) aplanar(DICT[lang][sec], sec, plano);
  // Textos propios de la app nativa
  Object.assign(plano, {
    es: {
      "app.nombre": "Lunacuento", "app.lema": "Cuentos con su nombre",
      "inicio.hola": "¡Hola, {n}!", "inicio.nombre": "¿Cómo se llama tu peque?", "inicio.nombreEtiqueta": "Nombre del niño o la niña", "inicio.elige": "¡Elige un cuento!",
      "inicio.pronto": "Pronto", "inicio.horaCuento": "Es hora de un cuento", "estante.titulo": "¡Elige un cuento, {n}!", "cuento.bloqueadoAviso": "Este cuento está en la Biblioteca completa", "reader.sleepShort": "Dormir", "cuento.premium": "Biblioteca completa", "cuento.gratis": "Gratis",
      "cuento.paginas": "6 páginas", "cuento.edad": "{e} años", "cuento.minutos": "{m} min",
      "cuento.vistaPrevia": "Primera página", "cuento.portada": "Portada de {t}",
      "diseno.titulo": "Sistema de diseño", "diseno.colores": "Colores", "diseno.tipografia": "Tipografía", "diseno.botones": "Botones",
      "diseno.muestra": "Cuentos con su nombre", "diseno.boton": "Leer un cuento",
      "inicio.puzzle": "Puzzle", "inicio.dibujo": "Dibujo", "sonido.activado": "Sonido activado", "sonido.apagado": "Sonido apagado", "musica.activada": "Música activada", "musica.apagada": "Música apagada",
      "puzzle.nav": "Puzzle", "puzzle.titulo": "Puzzle", "puzzle.subtitulo": "Arma la imagen pieza por pieza", "puzzle.elige": "Elige una imagen",
      "puzzle.piezasEdad": "{n} piezas, {e} años", "puzzle.paginaDe": "{t}, página {n}", "puzzle.bloqueado": "Este puzzle está en la Biblioteca completa", "puzzle.bloqueadoCorto": "En la Biblioteca completa",
      "puzzle.hecho": "Terminado", "puzzle.enCurso": "En curso", "puzzle.tablero": "Puzzle de {t}", "puzzle.cerrar": "Volver", "puzzle.progreso": "{c} de {n} piezas",
      "puzzle.pista": "Pista", "puzzle.pistaAyuda": "Resalta una pieza y su hueco", "puzzle.pistaAviso": "La pieza {i} va en la fila {f}, columna {c}", "puzzle.guia": "Guía", "puzzle.bordes": "Bordes primero", "puzzle.reiniciar": "Empezar de nuevo", "puzzle.reiniciarPregunta": "¿Empezar de nuevo?", "puzzle.cancelar": "Cancelar",
      "puzzle.pieza": "Pieza {i} de {n}", "puzzle.piezaAyuda": "Arrástrala hasta su lugar", "puzzle.colocarAccion": "Colocar en su lugar",
      "puzzle.lograste": "¡Lo lograste!", "puzzle.otraVez": "Jugar otra vez", "puzzle.elegirOtra": "Elegir otra imagen",
    },
    en: {
      "app.nombre": "Lunacuento", "app.lema": "Stories with their name",
      "inicio.hola": "Hi, {n}!", "inicio.nombre": "What's your little one's name?", "inicio.nombreEtiqueta": "Child's name", "inicio.elige": "Pick a story!",
      "inicio.pronto": "Soon", "inicio.horaCuento": "Time for a story", "estante.titulo": "Pick a story, {n}!", "cuento.bloqueadoAviso": "This story is in the Full library", "reader.sleepShort": "Sleep", "cuento.premium": "Full library", "cuento.gratis": "Free",
      "cuento.paginas": "6 pages", "cuento.edad": "Ages {e}", "cuento.minutos": "{m} min",
      "cuento.vistaPrevia": "First page", "cuento.portada": "Cover of {t}",
      "diseno.titulo": "Design system", "diseno.colores": "Colors", "diseno.tipografia": "Typography", "diseno.botones": "Buttons",
      "diseno.muestra": "Stories with their name", "diseno.boton": "Read a story",
      "inicio.puzzle": "Puzzle", "inicio.dibujo": "Draw", "sonido.activado": "Sound on", "sonido.apagado": "Sound off", "musica.activada": "Music on", "musica.apagada": "Music off",
      "puzzle.nav": "Puzzle", "puzzle.titulo": "Puzzle", "puzzle.subtitulo": "Build the picture piece by piece", "puzzle.elige": "Pick a picture",
      "puzzle.piezasEdad": "{n} pieces, ages {e}", "puzzle.paginaDe": "{t}, page {n}", "puzzle.bloqueado": "This puzzle is in the Full library", "puzzle.bloqueadoCorto": "In the Full library",
      "puzzle.hecho": "Finished", "puzzle.enCurso": "In progress", "puzzle.tablero": "Puzzle of {t}", "puzzle.cerrar": "Back", "puzzle.progreso": "{c} of {n} pieces",
      "puzzle.pista": "Hint", "puzzle.pistaAyuda": "Highlights a piece and its spot", "puzzle.pistaAviso": "Piece {i} goes in row {f}, column {c}", "puzzle.guia": "Guide", "puzzle.bordes": "Edges first", "puzzle.reiniciar": "Start over", "puzzle.reiniciarPregunta": "Start over?", "puzzle.cancelar": "Cancel",
      "puzzle.pieza": "Piece {i} of {n}", "puzzle.piezaAyuda": "Drag it to its place", "puzzle.colocarAccion": "Put in place",
      "puzzle.lograste": "You did it!", "puzzle.otraVez": "Play again", "puzzle.elegirOtra": "Pick another picture",
    },
  }[lang]);
  for (const [k, v] of Object.entries(plano)) (claves[k] ??= {})[lang] = v;
}
const strings = {};
for (const k of Object.keys(claves).sort()) {
  strings[k] = { extractionState: "manual", localizations: {} };
  for (const lang of ["es", "en"]) {
    strings[k].localizations[lang] = { stringUnit: { state: "translated", value: claves[k][lang] ?? claves[k].es } };
  }
}
writeFileSync(`${OUT}/Localizable.xcstrings`, JSON.stringify({ sourceLanguage: "es", strings, version: "1.0" }, null, 2) + "\n");
console.log(`cuentos: ${cuentos.length}, pronto: ${pronto.length}, claves: ${Object.keys(strings).length}`);
