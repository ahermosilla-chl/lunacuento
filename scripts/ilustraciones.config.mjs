// Lista de ilustraciones y prompts. Se explica en docs/guia-ilustracion.md.
// Plan B autorizado: calidad "high" para hero, portadas y accesos; "medium" para los dibujos de línea.

/** Estilo común a TODAS las imágenes de color (misma familia visual). */
export const BASE_ESTILO = [
  "Premium children's picture-book illustration for ages 3 to 7.",
  "Soft 3D / 2.5D look with a handmade clay-and-felt feel: rounded chunky shapes, smooth gentle volume, warm key light with soft rim light, subtle ambient occlusion, soft shadows, a little depth of field.",
  "Palette: light lavender-violet sky (#6D5BFF to a pale lilac) and deep indigo (#2D2877), warm moon yellow (#FFC94D, #FFE08A), turquoise (#00C2AB), warm pink (#FF6B9E), sky blue (#4FA9F0), orange (#FF8A4C), soft cream (#FFF0C2), navy ink (#0F1B3D) for shadows.",
  "Colors vivid but never neon, harmonious, calm bedtime mood, cozy and magical, not busy.",
  "Friendly characters with big kind eyes and simple faces; nothing scary or violent.",
  "ABSOLUTELY NO text, letters, numbers, logos, signatures or watermarks anywhere. No frames or borders.",
  "Same artist, same materials, same lighting in every image of the series.",
].join(" ");

/** Estilo común de los dibujos para colorear. */
export const BASE_LINEA = [
  "Children's coloring-book page for ages 3 to 7.",
  "Pure black outline drawing on a pure white background: bold, uniform, smooth black lines (about 6 px at 1536 px wide), rounded line ends.",
  "Every shape is a CLOSED region with no gaps in the outlines, so each area can be filled with a paint bucket.",
  "Simple, large shapes with cute friendly characters; few small details; no tiny areas.",
  "NO shading, NO gray, NO hatching, NO filled black areas, NO color, NO text, letters or numbers, NO border or frame.",
  "The subject is centered with comfortable white margin.",
].join(" ");

const COLOR = { kind: "color", estilo: "color" };
const LINEA = { kind: "linea", estilo: "linea" };

export const IMAGENES = [
  {
    ...COLOR, name: "hero-inicio", group: "hero", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536],
    prompt: "WIDE hero scene, landscape. LEFT THIRD: a small child of about five (gentle gender-neutral look, soft wavy chestnut hair, cozy lavender sweater) sitting on the grass hugging EXACTLY ONE small orange fox cub (one single fox, never two or more animals), both happily reading a large open storybook that glows with warm golden magic light and a few floating golden sparkles. RIGHT SIDE: rolling green hills at dusk with a charming small castle with violet towers and a pink-and-turquoise flag on a distant hill, a big warm glowing full moon, a light lavender-violet sky with soft fluffy clouds and a few tiny stars. The CENTER and upper area stay calm and uncluttered (soft sky and gentle clouds) so a title and a row of book covers can be placed over it later; the bottom 25% is soft grass and flowers in simple shapes, low detail.",
  },
  {
    ...COLOR, name: "portada-lampara-de-la-luna", group: "portadas", size: "1024x1536", w: 1024, h: 1536, quality: "high", widths: [336, 672],
    prompt: "PORTRAIT book-cover illustration (2:3). Story: a tiny glowing firefly named Lia shows a child that the night is full of resting things. A cozy night garden under a huge soft glowing moon like a round lamp, a small happy firefly with a warm golden glow in the foreground, a sleeping snail under a big leaf and an owl on a branch, the child seen from behind looking up. Deep indigo and violet night, warm yellow glow. Keep the bottom 30% calm and darker (soft hills) because a title will be placed there later.",
  },
  {
    ...COLOR, name: "portada-tilo-y-las-moras", group: "portadas", size: "1024x1536", w: 1024, h: 1536, quality: "high", widths: [336, 672],
    prompt: "PORTRAIT book-cover illustration (2:3). Story about sharing: Tilo, a cute round hedgehog with a warm brown coat, hugging a basket full of purple blackberries in a sunny oak forest at golden afternoon light; a small squirrel with nuts and a rabbit with carrots peek happily from behind big oak trunks, ready for a picnic. Warm orange and green tones. Keep the bottom 30% calm (soft grass) because a title will be placed there later.",
  },
  {
    ...COLOR, name: "portada-dragon-que-no-podia-dormir", group: "portadas", size: "1024x1536", w: 1024, h: 1536, quality: "high", widths: [336, 672],
    prompt: "PORTRAIT book-cover illustration (2:3). Story: Brasa, a small friendly green dragon (size of a dog) with golden back spikes, a little horn and a pink blush, curled up sleepily on a hill at night, breathing out tiny golden sparks that float up like little stars over a cozy cave. Violet-indigo night, a soft moon. Keep the bottom 30% calm and darker (soft hill) because a title will be placed there later.",
  },
  {
    ...COLOR, name: "portada-primer-dia-de-jardin", group: "portadas", size: "1024x1536", w: 1024, h: 1536, quality: "high", widths: [336, 672],
    prompt: "PORTRAIT book-cover illustration (2:3). Story: first day of preschool. A cheerful little preschool house with a violet roof, a round red door and big friendly windows, a small backpack with a keychain on the path in the foreground, bright morning sun, flowers and a tiny garden, turquoise and sky-blue tones. No people in focus. Keep the bottom 30% calm (soft grass) because a title will be placed there later.",
  },
  {
    ...COLOR, name: "portada-un-hermanito-en-casa", group: "portadas", size: "1024x1536", w: 1024, h: 1536, quality: "high", widths: [336, 672],
    prompt: "PORTRAIT book-cover illustration (2:3). Story: a new baby sibling at home. A cozy warm room with a cute wooden crib with a gentle star mobile, a sleeping baby wrapped in a soft blanket, a small child peeking over the crib edge with a loving smile, warm cream, pink and violet tones, soft lamp light. Keep the bottom 30% calm (soft rug) because a title will be placed there later.",
  },
  {
    ...COLOR, name: "portada-adios-chupete", group: "portadas", size: "1024x1536", w: 1024, h: 1536, quality: "high", widths: [336, 672],
    prompt: "PORTRAIT book-cover illustration (2:3). Story: saying goodbye to the pacifier. A cute pink pacifier tied to a big turquoise balloon floating up into a soft sunset sky with little clouds, a small child waving goodbye from a grassy hill (seen from behind, small in the frame). Sky blue, turquoise and warm pink. Keep the bottom 30% calm (soft grass) because a title will be placed there later.",
  },
  {
    ...COLOR, name: "acceso-leer", group: "accesos", size: "1024x1024", w: 1024, h: 1024, quality: "high", widths: [256, 512],
    prompt: "SQUARE icon-style illustration of one big open storybook glowing softly with golden light, tiny stars and a ribbon bookmark, slightly tilted, chunky 3D clay look, centered with generous margin, on a perfectly flat solid violet background (#6D5BFF) with no gradient, no vignette and no texture.",
  },
  {
    ...COLOR, name: "acceso-pintar", group: "accesos", size: "1024x1024", w: 1024, h: 1024, quality: "high", widths: [256, 512],
    prompt: "SQUARE icon-style illustration of a wooden painter's palette with bright blobs of paint (pink, turquoise, violet, sky blue, orange) and two chunky paintbrushes plus a fat yellow crayon, slightly tilted, chunky 3D clay look, centered with generous margin, on a perfectly flat solid warm yellow background (#FFC94D) with no gradient, no vignette and no texture.",
  },
  { ...LINEA, name: "colorear-luna", group: "colorear", size: "1536x1024", w: 1536, h: 1024, quality: "medium", widths: [1200, 600],
    prompt: "Subject: a night garden with a big round moon, three simple stars, a small firefly with a round glowing body and little wings, a big leaf with a sleeping snail, and gentle rolling hills." },
  { ...LINEA, name: "colorear-tilo", group: "colorear", size: "1536x1024", w: 1536, h: 1024, quality: "medium", widths: [1200, 600],
    prompt: "Subject: Tilo the cute round hedgehog sitting next to a basket of blackberries under a big simple oak tree, with a tiny squirrel and a rabbit nearby." },
  { ...LINEA, name: "colorear-dragon", group: "colorear", size: "1536x1024", w: 1536, h: 1024, quality: "medium", widths: [1200, 600],
    prompt: "Subject: Brasa the small friendly dragon curled up asleep on a hill with a moon, a few round sparks floating above it and a simple cave." },
  { ...LINEA, name: "colorear-leon", group: "colorear", size: "1536x1024", w: 1536, h: 1024, quality: "medium", widths: [1200, 600],
    prompt: "Subject: a cute friendly lion cub sitting, big round mane made of a few large rounded tufts (each tuft a closed shape), smiling face, with a few simple tufts of grass." },
  { ...LINEA, name: "colorear-castillo", group: "colorear", size: "1536x1024", w: 1536, h: 1024, quality: "medium", widths: [1200, 600],
    prompt: "Subject: a charming fairytale castle on a hill with three round towers, little flags, a big door, windows, a moon and a few clouds." },
  { ...LINEA, name: "colorear-zorro", group: "colorear", size: "1536x1024", w: 1536, h: 1024, quality: "medium", widths: [1200, 600],
    prompt: "Subject: a cute fox cub sitting and hugging a big open storybook, bushy tail with a big white tip as a closed shape, a few simple flowers." },

  // --- Páginas de los cuentos (--solo paginas). NO se generan sin autorización del dueño: ver docs/presupuesto-ilustraciones.md ---
  { ...COLOR, name: "pagina-la-lampara-de-la-luna-1", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536],
    prompt: "CHARACTER CONSISTENCY (same child on every page): a small child of about five with short dark-brown curly hair, light-blue pajamas with small yellow stars. The firefly Lia is a tiny golden firefly with a glowing round tail and small translucent wings, NOT striped like a bee. LANDSCAPE storybook page illustration (3:2) for the interior of a bedtime book. A cozy dark child's bedroom seen from inside, a small child (gentle gender-neutral look, chestnut hair, lavender pajamas) seen from behind kneeling at a big window, deep indigo night outside with a few stars, the house quiet and softly lit. Wide calm composition with the main subject clear and the corners calm, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-la-lampara-de-la-luna-2", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536],
    prompt: "CHARACTER CONSISTENCY (same child on every page): a small child of about five with short dark-brown curly hair, light-blue pajamas with small yellow stars. The firefly Lia is a tiny golden firefly with a glowing round tail and small translucent wings, NOT striped like a bee. LANDSCAPE storybook page illustration (3:2) for the interior of a bedtime book. At the window glass a tiny glowing firefly the size of a button, with a warm golden light, hovering close to the child's curious face, deep indigo night, soft golden glow on the window frame. Wide calm composition with the main subject clear and the corners calm, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-la-lampara-de-la-luna-3", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-la-lampara-de-la-luna-4","pagina-la-lampara-de-la-luna-2"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same child face, hair, pajamas and the same round firefly Lia); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. A magical night garden: the SAME child as in the reference (short dark-brown curly hair, bare head with NO hat and NO nightcap, light-blue pajamas with small yellow stars) follows the glowing firefly along a stone path past a big green leaf where a round snail sleeps; an owl on a branch counts stars; gentle indigo sky with moonlight; Lia the firefly: a ROUND little firefly with a plump rounded glowing body, a warm YELLOW light at its abdomen, small translucent wings, tiny dark eyes; absolutely NO black stripes and NO bee-like look, exactly as in the reference. Wide calm composition, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-la-lampara-de-la-luna-4", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-la-lampara-de-la-luna-1", "pagina-la-lampara-de-la-luna-2"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same faces, hair, colors, clothes, proportions and felt-wool style); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. The SAME child as in the reference (short dark-brown curly hair, light-blue pajamas with small yellow stars, a boy-neutral look) kneeling in the night garden beside the glowing firefly, surrounded by sleeping little creatures (a snail, a bunny, a tiny bird) resting among flowers, warm fireflies dotting the dark; the firefly Lia is a tiny slim firefly (small dark-brown beetle-like body, translucent wings) with a warm glowing yellow-green light at the tip of its ABDOMEN; it has NO stripes and does NOT look like a bee. Wide calm composition, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-la-lampara-de-la-luna-5", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-la-lampara-de-la-luna-1", "pagina-la-lampara-de-la-luna-2"], ref: ["pagina-la-lampara-de-la-luna-4","pagina-la-lampara-de-la-luna-2"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same child face, hair, pajamas and the same round firefly Lia); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. A huge warm full moon like a round golden lamp shining over the garden, soft light beams falling on the SAME child as in the reference (short dark-brown curly hair, bare head, light-blue pajamas with small yellow stars) who sits and looks up at it, with the firefly nearby, sparkles and stars, serene and magical; Lia the firefly: a ROUND little firefly with a plump rounded glowing body, a warm YELLOW light at its abdomen, small translucent wings, tiny dark eyes; absolutely NO black stripes and NO bee-like look, exactly as in the reference. Wide calm composition, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-la-lampara-de-la-luna-6", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-la-lampara-de-la-luna-1", "pagina-la-lampara-de-la-luna-2"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same faces, hair, colors, clothes, proportions and felt-wool style); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. The SAME child as in the reference (short dark-brown curly hair, light-blue star pajamas) back in bed under a cozy patchwork quilt, smiling and falling asleep, the window shows the glowing moon watching over, a tiny firefly resting on the window sill, warm peaceful bedtime; the firefly Lia is a tiny slim firefly (small dark-brown beetle-like body, translucent wings) with a warm glowing yellow-green light at the tip of its ABDOMEN; it has NO stripes and does NOT look like a bee. Wide calm composition, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-tilo-y-las-moras-1", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536],
    prompt: "CHARACTER CONSISTENCY: Tilo is a round TAN-YELLOW hedgehog with brown spines (never purple or any other color). The child is about five with messy brown hair and a blue hoodie. The whole story happens in warm DAYTIME, afternoon golden light only (no night, no moon). The squirrel is orange-brown and the rabbit is cream-gray; no other animals and no extra toys. LANDSCAPE storybook page illustration (3:2) for the interior of a bedtime book. A round cute hedgehog named Tilo hugging a big woven basket full of purple blackberries tightly, in a sunny oak forest with soft green light, cheerful but possessive expression. Wide calm composition with the main subject clear and the corners calm, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-tilo-y-las-moras-2", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536],
    prompt: "CHARACTER CONSISTENCY: Tilo is a round TAN-YELLOW hedgehog with brown spines (never purple or any other color). The child is about five with messy brown hair and a blue hoodie. The whole story happens in warm DAYTIME, afternoon golden light only (no night, no moon). The squirrel is orange-brown and the rabbit is cream-gray; no other animals and no extra toys. LANDSCAPE storybook page illustration (3:2) for the interior of a bedtime book. The same hedgehog sitting alone on a forest path eating a blackberry without enthusiasm, a small child (gender-neutral look, chestnut hair) walking along the path noticing him from a distance, warm afternoon light. Wide calm composition with the main subject clear and the corners calm, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-tilo-y-las-moras-3", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-tilo-y-las-moras-1", "pagina-tilo-y-las-moras-5"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same faces, hair, colors, clothes, proportions and felt-wool style); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. The child (messy brown hair, blue hoodie) sitting next to a sad Tilo, the TAN-YELLOW hedgehog with brown spines exactly as in the reference (NEVER purple), and his basket full of blackberries, gentle conversation, tall oak trees, dappled warm afternoon sunlight. Wide calm composition, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-tilo-y-las-moras-4", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-tilo-y-las-moras-1", "pagina-tilo-y-las-moras-5"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same faces, hair, colors, clothes, proportions and felt-wool style); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. AFTERNOON golden daylight, blue sky, NO moon, NO night, NO toys. The child (messy brown hair, blue hoodie) has a bright idea (a few golden sparkles by a raised hand) and points toward the forest; TILO the TAN-YELLOW hedgehog is clearly visible next to the child looking surprised and hopeful; an orange-brown squirrel carrying nuts and a cream-gray rabbit carrying carrots are approaching. Only these characters. Wide calm composition, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-tilo-y-las-moras-5", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536],
    prompt: "CHARACTER CONSISTENCY: Tilo is a round TAN-YELLOW hedgehog with brown spines (never purple or any other color). The child is about five with messy brown hair and a blue hoodie. The whole story happens in warm DAYTIME, afternoon golden light only (no night, no moon). The squirrel is orange-brown and the rabbit is cream-gray; no other animals and no extra toys. LANDSCAPE storybook page illustration (3:2) for the interior of a bedtime book. A happy picnic under the biggest oak tree: Tilo, the squirrel, the rabbit and the child sharing blackberries, nuts and carrots on a checkered blanket, empty basket, everyone smiling, golden hour. Wide calm composition with the main subject clear and the corners calm, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-tilo-y-las-moras-6", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-tilo-y-las-moras-1", "pagina-tilo-y-las-moras-5"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same faces, hair, colors, clothes, proportions and felt-wool style); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. Warm sunset glow in the oak forest. TILO the TAN-YELLOW hedgehog with brown spines (exactly as in the reference, NOT a badger) laughs warmly beside his EMPTY basket and gives the child (messy brown hair, blue hoodie, seen partly from behind) a small blackberry; the orange-brown squirrel and the cream-gray rabbit wave goodbye in the background. Only these characters. Wide calm composition, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-el-dragon-que-no-podia-dormir-1", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-el-dragon-que-no-podia-dormir-2"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same faces, hair, colors, clothes, proportions and felt-wool style); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. Brasa, the small friendly TEAL-GREEN dragon with coral-orange crest exactly as in the reference, tossing and turning restlessly on a cozy blanket inside his cave on top of a hill at night, moonlight at the cave entrance, soft indigo tones. Only Brasa, no child. Wide calm composition, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-el-dragon-que-no-podia-dormir-2", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536],
    prompt: "CHARACTER CONSISTENCY: Brasa is a small TEAL-GREEN dragon with a coral-orange crest and little teal wings, never orange or yellow. The child is about five with dark-brown curly hair, light-blue pajamas and a small purple cape. LANDSCAPE storybook page illustration (3:2) for the interior of a bedtime book. The child with a small lantern climbing the hill path at night toward the cave, hearing a little sigh, the dragon peeking worried from the cave entrance, stars above, warm lantern glow. Wide calm composition with the main subject clear and the corners calm, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-el-dragon-que-no-podia-dormir-3", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536],
    prompt: "CHARACTER CONSISTENCY: Brasa is a small TEAL-GREEN dragon with a coral-orange crest and little teal wings, never orange or yellow. The child is about five with dark-brown curly hair, light-blue pajamas and a small purple cape. LANDSCAPE storybook page illustration (3:2) for the interior of a bedtime book. The child and Brasa sitting together at the cave entrance taking a deep slow breath, the child's hand on the dragon's back, calm night, gentle moonlight, little breath clouds of soft light. Wide calm composition with the main subject clear and the corners calm, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-el-dragon-que-no-podia-dormir-4", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536],
    prompt: "CHARACTER CONSISTENCY: Brasa is a small TEAL-GREEN dragon with a coral-orange crest and little teal wings, never orange or yellow. The child is about five with dark-brown curly hair, light-blue pajamas and a small purple cape. LANDSCAPE storybook page illustration (3:2) for the interior of a bedtime book. Brasa breathing out tiny golden sparks that float up into the sky like little stars and stay glowing over the cave, the child watching in wonder, magical gentle night. Wide calm composition with the main subject clear and the corners calm, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-el-dragon-que-no-podia-dormir-5", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-el-dragon-que-no-podia-dormir-2"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same faces, hair, colors, clothes, proportions and felt-wool style); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. Brasa, the TEAL-GREEN dragon with coral-orange crest and teal wings exactly as in the reference (NOT orange, NOT yellow), smiling and yawning very big under a canopy of soft golden sparks, the same child (dark-brown curly hair, light-blue pajamas, small purple cape) whispering beside him, a dark sky full of tiny cozy lights, serene mood. Wide calm composition, no text or lettering anywhere." },
  { ...COLOR, name: "pagina-el-dragon-que-no-podia-dormir-6", group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "high", widths: [768, 1152, 1536], ref: ["pagina-el-dragon-que-no-podia-dormir-2"],
    prompt: "Use the reference image(s) ONLY to keep the characters identical (same faces, hair, colors, clothes, proportions and felt-wool style); the scene, pose and background are NEW as described. LANDSCAPE storybook page illustration (3:2) for a bedtime book. Brasa, the TEAL-GREEN dragon with coral-orange crest exactly as in the reference (NOT orange), curled up asleep inside the cave with his head resting on his paws, golden sparks softly glowing like night-lights above him; far away the same child (dark-brown curly hair, light-blue pajamas, small purple cape) walks quietly down the hill under the stars. Wide calm composition, no text or lettering anywhere." },
];

/** Precio ESTIMADO por imagen en US$ (NO verificado en la documentación oficial; cifras de terceros). Ajustable con --factor-costo. */
export const PRECIOS = {
  cuadrada: { low: 0.006, medium: 0.053, high: 0.211 },
  apaisada: { low: 0.005, medium: 0.041, high: 0.165 },
};

// =====================================================================================================
// Ronda 2 (autorizada por el dueño el 2026-12-08, saldo disponible US$8): páginas de 7 cuentos, 4 portadas
// y 7 dibujos para colorear. Páginas en calidad "medium" para dejar margen de reintentos dentro del tope.
// Las páginas 2–6 de cada cuento llevan como referencia la página 1 (personajes idénticos).
// =====================================================================================================
const CUIDADO = "no text or lettering anywhere. Wide calm composition with the main subject clear and the corners calm.";
const PAG = "LANDSCAPE storybook page illustration (3:2) for the interior of a bedtime book.";
const REF = "Use the reference image ONLY to keep the characters identical (same faces, hair, colors, clothes, proportions and felt-wool style); the scene, pose and background are NEW as described.";

function paginasDe(id, personajes, escenas) {
  return escenas.map((escena, i) => {
    const n = i + 1;
    const conRef = n > 1;
    return {
      ...COLOR, name: `pagina-${id}-${n}`, group: "paginas", size: "1536x1024", w: 1536, h: 1024, quality: "medium", widths: [768, 1152, 1536],
      ...(conRef ? { ref: [`pagina-${id}-1`] } : {}),
      prompt: `${conRef ? REF + " " : ""}CHARACTER CONSISTENCY: ${personajes} ${PAG} ${escena} ${CUIDADO}`,
    };
  });
}
const portada = (id, prompt) => ({
  ...COLOR, name: `portada-${id}`, group: "portadas", size: "1024x1536", w: 1024, h: 1536, quality: "high", widths: [336, 672],
  prompt: `PORTRAIT book-cover illustration (2:3). ${prompt} Keep the bottom 30% calm and low-detail (soft ground) because a title will be placed there later.`,
});
const colorear = (name, prompt) => ({ ...LINEA, name, group: "colorear", size: "1536x1024", w: 1536, h: 1024, quality: "medium", widths: [1200, 600], prompt });

const NINO = "The child is about five, a gentle gender-neutral look, short dark-brown curly hair, big kind eyes.";

IMAGENES.push(
  portada("el-doctor-de-peluche", "Story: a checkup at the doctor with a teddy bear. A cute honey-yellow teddy bear named Miel wearing a tiny bandage on its paw sits on a doctor's exam table holding a golden star, a friendly stethoscope and a small bag with a heart on it beside it, soft teal walls with a round window, warm friendly light. Teal and cream tones."),
  portada("un-dia-gris", "Story: a rainy gray day that ends in a rainbow. A small child seen from behind in bright red rain boots holding a big yellow umbrella on a balcony, soft gray-blue rain clouds with gentle raindrops, and a faint pastel rainbow appearing in the distance, cozy and calm, blue-gray tones with a pop of red and yellow."),
  portada("el-columpio-de-dos", "Story: two new friends share a swing. A bright red swing hanging from a big tree in a sunny park at golden hour, two small children (one with short dark-brown curly hair, one with black curly hair) laughing, one on the swing and one pushing, golden-orange tones, soft clouds."),
  portada("la-sonrisa-de-la-luna", "Story: brushing teeth with the moon. A big friendly smiling crescent moon peeking through a bathroom window at night, a blue toothbrush with a little foam on a round tiled sink, tiny stars and soft foam bubbles floating, deep violet-indigo night with a warm light. Calm and magical."),

  colorear("colorear-jardin", "Subject: a cute little preschool house with a round door and big windows, a small backpack with a cloud keychain on the path, a smiling turtle in an apron at the door, and a few flowers."),
  colorear("colorear-hermanito", "Subject: a simple wooden crib with a star mobile, a sleeping baby wrapped in a blanket, a small teddy bear sitting next to it, and a big round moon in a window."),
  colorear("colorear-chupete", "Subject: a big round balloon floating up with a pacifier tied to it, a small star-covered box, a moon, three stars and a few simple clouds."),
  colorear("colorear-doctor", "Subject: a cute teddy bear sitting with a bandage on its paw, a friendly stethoscope, a large star and a simple doctor's bag with a heart."),
  colorear("colorear-lluvia", "Subject: a big open umbrella with raindrops, a pair of rain boots, a cheerful rain cloud and a simple rainbow."),
  colorear("colorear-columpio", "Subject: a park swing hanging from a big tree, two happy children, a slide, a few flowers and a sun."),
  colorear("colorear-sonrisa", "Subject: a big smiling crescent moon with a face, a toothbrush with foam bubbles, a round sink and three stars."),
);

IMAGENES.push(
  ...paginasDe("primer-dia-de-jardin",
    `${NINO} Wears a mint-green hoodie and carries a small orange backpack with a little cloud keychain. Lola is a gentle green TURTLE wearing a rainbow-striped apron. Beto is a small round brown BEAR cub, shy, holding his backpack with both hands. Everything happens in warm daylight.`,
    [
      "Front steps of a cozy home in bright morning light: the child about to leave with the new backpack, a tiny cloud keychain swinging, an excited but slightly nervous smile, a hand of a parent partly visible holding the child's hand.",
      "A cheerful little preschool with a violet roof and a round red door in the morning; Lola the turtle in the rainbow apron waits at the door and welcomes the child with a wave.",
      "Inside the preschool classroom: soft cushions, easels with paints, and in a corner Beto the little brown bear sitting alone clutching his backpack with both hands.",
      "The child sits down beside Beto on a cushion near easels with paints, both looking at a jar of colorful paints, a gentle friendly conversation.",
      "The child and Beto painting together a huge sun with rays of every color on a big paper, both smiling, other tiny friends painting in the background.",
      "Golden late afternoon at the preschool door: the child running out happily to tell a parent, Beto and Lola waving goodbye behind, warm dusk light.",
    ]),
  ...paginasDe("un-hermanito-en-casa",
    `${NINO} Wears light-pink pajamas. Miel is a honey-yellow TEDDY BEAR with a small red ribbon. The baby brother is a tiny baby wrapped in a cream blanket. Adults appear only as soft hands and shoulders, faces never shown.`,
    [
      "A warm living room in daytime: relatives' soft shapes gathered gently around a new baby in the background, while the child sits apart on the rug hugging Miel the teddy bear, unsure, looking thoughtful.",
      "Dusk in the child's bedroom: the child whispering to Miel the teddy bear on the bed and hugging it tight, window with warm sunset light.",
      "A dim, cozy nursery at night with a soft moon outside: the child tiptoeing in pajamas toward a wooden crib with a star mobile.",
      "Close view at the crib at night: the baby opening his eyes and squeezing the child's finger with a tiny hand, soft lamp glow, moon in the window.",
      "The child smiling gently at the baby, tiny glowing golden hearts floating softly, Miel the teddy bear sitting on the crib edge, warm night light.",
      "Night, the child singing to the baby beside the crib with the moon in the window; sparkling stars outside; a big warm feeling of family, Miel nearby.",
    ]),
  ...paginasDe("adios-chupete",
    `${NINO} Wears light-blue pajamas with small stars at night and a yellow T-shirt by day. The pacifier is a soft BLUE pacifier. The star box is a small wooden box covered in golden stars. The cloth bunny is a soft gray-blue floppy-eared bunny.`,
    [
      "Late afternoon in a cozy room: the child sitting with the blue pacifier in hand, happy and cuddly, warm golden light from the window.",
      "Dusk: the child standing next to a growth-height chart on the wall with bigger shoes beside, looking thoughtfully at the pacifier in hand, soft pink light.",
      "Night in the child's room: the child gently placing the blue pacifier inside a small star-covered box on the windowsill, stars visible outside.",
      "The moon peeking through the window shining a bit brighter on the star box, the child smiling proud and brave in pajamas.",
      "The child in bed hugging the soft gray-blue cloth bunny, cozy blanket, soft moonlight.",
      "Night: the child asleep peacefully hugging the bunny, the star box on the windowsill softly glowing under the stars and moon.",
    ]),
  ...paginasDe("el-doctor-de-peluche",
    `${NINO} Wears a yellow T-shirt. Miel is a honey-yellow TEDDY BEAR with a small red ribbon. Doctor Ana is a kind woman with short dark hair, round glasses, a white coat and a stethoscope, big warm smile. Everything is warm and friendly.`,
    [
      "Morning at home: the child at the kitchen table holding the tummy with a tickly worried face, butterflies drawn as soft glowing little shapes around the tummy, Miel on the chair.",
      "A bright waiting room with toys, a colorful fish tank and a small bookshelf: the child sitting hugging Miel the teddy bear.",
      "Doctor Ana in her white coat smiling and examining Miel the teddy bear on the exam table while the child watches curiously.",
      "Doctor Ana holding a stethoscope to the teddy bear's chest, then to the child's chest, both listening, soft heartbeat shapes in the air.",
      "The child opening wide the mouth to say aaah while Doctor Ana gently checks with a wooden stick, Miel sitting nearby.",
      "At the clinic exit: Doctor Ana giving the child a golden star sticker, both smiling, the teddy bear holding a tiny star too, late afternoon light.",
    ]),
  ...paginasDe("un-dia-gris",
    `${NINO} Wears a yellow raincoat or a cozy sweater indoors, and bright RED rain boots outside. The umbrella is a big YELLOW umbrella. The gentle mood is calm gray-blue with warm interior light.`,
    [
      "Interior daytime, rain pouring outside: the child standing at a big window with arms crossed, looking at the gray rainy sky, a quiet unhappy mood, soft gray-blue light.",
      "The child sitting by the window hugging the knees, a little sad, a sad gray cloud outside seen as a gentle friend, soft light.",
      "Close view of the window glass with raindrops sliding down in a race, the child pointing a finger at one drop with a curious smile.",
      "The child in red boots on a balcony under a big yellow umbrella, the rain falling with musical splashes drawn as soft ripples, happy.",
      "Inside a blanket-and-pillow fort lit by a warm lamp, the child with cookies and a storybook, cozy.",
      "Dusk: the rain stops and a big pastel rainbow appears over the rooftops, the child smiling at the window with a happy face.",
    ]),
  ...paginasDe("el-columpio-de-dos",
    `${NINO} Wears a coral T-shirt. Teo is another child of the same age, with short black curly hair, olive skin and a green T-shirt. The swing is a bright RED swing hanging from a big oak tree in a sunny park.`,
    [
      "A sunny park: the child running joyfully toward the red swing, while at the same moment Teo arrives from the other side, both about to reach it.",
      "Both children standing still facing each other next to the red swing, each with a hand on a chain, cheeks warm, a tense but gentle moment.",
      "The two children smiling shyly at each other next to the swing, introducing themselves, little speech-less friendly gestures.",
      "The two children laughing together with a bright idea above, one pointing to the swing and the other nodding.",
      "Teo swinging high toward the clouds with a joyful smile while the child counts with fingers waiting for the turn.",
      "Golden sunset in the park: the two children waving goodbye next to the red swing, new friends, long warm shadows.",
    ]),
  ...paginasDe("la-sonrisa-de-la-luna",
    `${NINO} Wears light-blue pajamas with tiny yellow stars. The toothbrush is BLUE. The moon is a big friendly crescent with a gentle face. Everything is a warm bedtime scene.`,
    [
      "Child's bedroom at night: the child in pajamas with sleepy eyes rubbing an eye, a small lamp glowing, the bed behind, calm warm light.",
      "Bathroom at night: the child standing on a small stool at the sink, picking up a blue toothbrush and putting a tiny dab of toothpaste on it, warm lamp light.",
      "Through the bathroom window a big friendly smiling crescent moon watches the child, curious expression on the moon, stars outside, the child looks back.",
      "Close view of the child brushing the teeth up and down with a happy focused face, little foam bubbles, moon peeking from the window.",
      "The child rinsing with a cup of water, floating shiny bubbles, then smiling with every tooth at the mirror.",
      "The child tucked in bed under a quilt, smiling, the big smiling moon shining even brighter through the window, soft sparkles.",
    ]),
);

// =====================================================================================================
// Ronda 3 · juego Comprensión (autorizada por el dueño el 2026-12-08, saldo disponible ~US$5, tope US$3).
// 11 animales + 26 objetos, cuadrados 1024, calidad "medium", un solo sujeto sobre fondo liso crema.
// Lista y razones: docs/juegos/comprension-ilustraciones.md. Banco de preguntas: docs/juegos/comprension-banco.json.
// =====================================================================================================
const FONDO = "on a perfectly flat solid warm cream background (#FFF6E0) with no gradient, no vignette, no texture and no floor line; a very soft contact shadow only directly under the object.";
const OBJ = "SQUARE icon-style illustration of exactly ONE object, centered, filling about 70% of the frame with generous even margin, chunky friendly 3D clay-and-felt look, instantly recognizable by a 3-year-old, no other objects, no people, no text.";
const ANI = "SQUARE character illustration of exactly ONE cute friendly animal, full body, centered, filling about 75% of the frame, facing the viewer in a gentle three-quarter pose with a happy relaxed face and big kind eyes, chunky clay-and-felt look, no other animals, no objects, no text.";
const juego = (name, quality, prompt) => ({ ...COLOR, name, group: "juegos", size: "1024x1024", w: 1024, h: 1024, quality, widths: [512], prompt });
const animal = (id, desc) => juego(`animal-${id}`, "medium", `${ANI} ${desc} ${FONDO}`);
const item = (id, desc) => juego(`item-${id}`, "medium", `${OBJ} ${desc} ${FONDO}`);

IMAGENES.push(
  animal("conejo", "A fluffy white-and-soft-gray rabbit with tall upright ears with pink insides, small pink nose."),
  animal("perro", "A friendly golden-brown puppy dog with floppy ears and a small red collar, tongue slightly out."),
  animal("gato", "A cozy orange tabby cat with a curled tail and a pink nose, sitting."),
  animal("oso", "A round honey-brown bear with a cream muzzle and small round ears, sitting."),
  animal("vaca", "A gentle black-and-white cow with a pink nose and small horns, a little bell on a ribbon."),
  animal("mono", "A cheerful light-brown monkey with a cream face and a long curled tail."),
  animal("pajaro", "A small round bright blue bird with a tiny orange beak, standing on little orange feet."),
  animal("tortuga", "A sweet green turtle with a patterned round shell and a small smiling head."),
  animal("raton", "A tiny gray mouse with big round pink ears, a pink nose and a long thin tail."),
  animal("pez", "A round orange-and-yellow goldfish with big fins and a happy face, swimming pose."),
  animal("abeja", "A fat round yellow-and-black striped bee with tiny transparent wings and a friendly smile."),

  item("zanahoria", "One big orange carrot with a leafy green top."),
  item("hueso", "One cream-white dog bone."),
  item("pescado", "One whole silver-blue fish, simple and cute, closed mouth."),
  item("miel", "One round honey jar with golden honey dripping from a wooden dipper on top."),
  item("pasto", "One tuft of fresh bright green grass with a couple of tiny white flowers."),
  item("banana", "One ripe yellow banana, slightly curved."),
  item("semillas", "A small pile of golden sunflower seeds."),
  item("lechuga", "One fresh green lettuce head with ruffled leaves."),
  item("queso", "One yellow wedge of cheese with round holes."),
  item("manzana", "One shiny red apple with a small green leaf."),
  item("pecera", "A round glass fish tank with water, a few pebbles and a green plant, no fish."),
  item("nido", "A bird's nest made of twigs with three small pale-blue eggs."),
  item("casita-perro", "A small wooden doghouse with a red roof and a round arched door."),
  item("colmena", "A golden beehive shaped like a dome with horizontal ridges and a small dark entrance."),
  item("cueva", "A cozy brown rock cave with a dark round entrance and a few small plants at its base."),
  item("granja", "A small red barn with a white X on the door and a gray roof."),
  item("paraguas", "One open bright yellow umbrella."),
  item("botas-lluvia", "A pair of bright red rain boots standing side by side."),
  item("lentes-sol", "One pair of round sunglasses with dark lenses and an orange frame."),
  item("cepillo-dientes", "One blue toothbrush with a small dab of white toothpaste on the bristles."),
  item("cama", "A cozy single bed with a lavender quilt and a white pillow."),
  item("bufanda", "One long soft striped scarf in turquoise and pink."),
  item("jabon", "One round pink bar of soap with a few soft white bubbles."),
  item("zapatillas", "A pair of sneakers in white with turquoise stripes, side by side."),
  item("gorro-lana", "One warm knitted wool hat in violet with a fluffy white pompom."),
  item("pelota", "One round beach-style ball with bright colorful panels in red, yellow and blue."),
);
