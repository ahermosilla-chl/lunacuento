import type { Lang } from "./i18n";

export type Scene = {
  t: "night" | "dusk" | "day";
  moon?: boolean;
  win?: boolean;
  ff?: number;
  owl?: boolean;
  hog?: boolean;
  basket?: boolean;
  friends?: boolean;
  dragon?: boolean;
};

/**
 * Ilustración definitiva de una página (fase 3, generada con gpt-image-2).
 * `src` es una ruta pública (p. ej. /cuentos/la-lampara-de-la-luna/1.webp).
 */
export type PageImage = {
  src: string;
  width: number;
  height: number;
  alt: Record<Lang, string>;
};

/**
 * Tiempo de cada palabra narrada, en segundos (fase 4, endpoint de ElevenLabs con timestamps).
 * `word` es el índice de la palabra dentro del texto de la página ya dividido por espacios.
 */
export type WordTiming = { word: number; start: number; end: number };

/** Narración definitiva de una página. Si no existe, el lector usa speechSynthesis. */
export type PageAudio = {
  src: string;
  words: WordTiming[];
};

export type StoryPage = {
  scene: Scene;
  /** Si existe, reemplaza a la escena vectorial. */
  image?: PageImage;
  /** Si existe para el idioma, reemplaza a speechSynthesis. */
  audio?: Partial<Record<Lang, PageAudio>>;
  text: Record<Lang, string>;
};

export type ValueKey = "dark" | "share" | "sleep" | "school" | "sibling" | "brave" | "feelings" | "friend" | "habits";

export type Story = {
  id: string;
  title: Record<Lang, string>;
  blurb: Record<Lang, string>;
  values: ValueKey[];
  age: string;
  minutes: number;
  color: string;
  coverPage: number;
  coloring: string;
  /** Novedad real: la sección "Novedades" solo aparece si algún cuento la tiene en true. */
  isNew?: boolean;
  /** No es de muestra: en la web se invita a leerlo en la app (ni candado ni cobro). En la app nativa se ignora: todo está incluido. */
  premium: boolean;
  pages: StoryPage[];
};

/** Etiquetas cortas para los filtros en pantallas chicas. */
export const VALUES_SHORT: Record<ValueKey, Record<Lang, string>> = {
  dark: { es: "Oscuridad", en: "The dark" },
  share: { es: "Compartir", en: "Sharing" },
  sleep: { es: "Dormir", en: "Bedtime" },
  school: { es: "Jardín", en: "Preschool" },
  sibling: { es: "Hermanito", en: "Sibling" },
  brave: { es: "Valentía", en: "Bravery" },
  feelings: { es: "Emociones", en: "Feelings" },
  friend: { es: "Amistad", en: "Friendship" },
  habits: { es: "Hábitos", en: "Healthy habits" },
};

export const VALUES: Record<ValueKey, Record<Lang, string>> = {
  dark: { es: "Miedo a la oscuridad", en: "Fear of the dark" },
  share: { es: "Compartir", en: "Sharing" },
  sleep: { es: "Hora de dormir", en: "Bedtime" },
  school: { es: "Primer día de jardín", en: "First day of preschool" },
  sibling: { es: "Un hermanito", en: "A new sibling" },
  brave: { es: "Ser valiente", en: "Being brave" },
  feelings: { es: "Entender lo que siento", en: "Understanding feelings" },
  friend: { es: "Hacer amigos", en: "Making friends" },
  habits: { es: "Cuidarme", en: "Taking care of myself" },
};

/** El niño de todos los cuentos se llama Nico (ES y EN); el texto ya no se personaliza. */
export const STORIES: Story[] = [
  {
    id: "la-lampara-de-la-luna",
    title: { es: "La lámpara de la luna", en: "The Moon's Lamp" },
    blurb: {
      es: "Una luciérnaga le muestra a Nico que la noche está llena de cosas que descansan.",
      en: "A firefly shows Nico that the night is full of things that are resting.",
    },
    values: ["dark", "sleep"],
    age: "3–6",
    minutes: 4,
    color: "#2F3E9E",
    coverPage: 4,
    coloring: "luna",
    premium: false,
    pages: [
      { scene: { t: "night", win: true }, text: {
        es: "Cuando la casa se quedó en silencio, Nico miró por la ventana. La noche parecía un gran manto oscuro, y eso daba un poquito de miedo.",
        en: "When the house went quiet, Nico looked out the window. The night looked like a big dark blanket, and that felt a little bit scary." } },
      { scene: { t: "night", win: true, ff: 1 }, text: {
        es: "Entonces algo brilló en el vidrio. Era Lía, una luciérnaga del tamaño de un botón. —¿Quieres ver lo que esconde la noche? —preguntó.",
        en: "Then something glowed on the glass. It was Lía, a firefly the size of a button. \"Do you want to see what the night is hiding?\" she asked." } },
      { scene: { t: "night", ff: 3, owl: true }, text: {
        es: "Nico siguió su lucecita por el jardín. Bajo una hoja grande dormía un caracol. En la rama, un búho contaba estrellas en voz bajita.",
        en: "Nico followed her little light through the garden. Under a big leaf, a snail was sleeping. On a branch, an owl was counting stars in a tiny voice." } },
      { scene: { t: "night", ff: 6 }, text: {
        es: "—La noche no está vacía —dijo Lía—. Está llena de cosas que descansan, igual que tú.",
        en: "\"The night isn't empty,\" said Lía. \"It's full of things that are resting, just like you.\"" } },
      { scene: { t: "night", moon: true, ff: 4 }, text: {
        es: "Arriba, la luna encendió su lámpara redonda. —Ella cuida a todos mientras duermen —susurró Lía.",
        en: "Up above, the moon switched on her round lamp. \"She looks after everyone while they sleep,\" Lía whispered." } },
      { scene: { t: "night", moon: true, win: true, ff: 1 }, text: {
        es: "Nico volvió a la cama con una sonrisa. Ahora, cuando se apaga la luz, sabe que la luna cuida su sueño. Buenas noches, Nico.",
        en: "Nico went back to bed with a smile. Now, when the lights go out, he knows the moon is watching over every dream. Good night, Nico." } },
    ],
  },
  {
    id: "tilo-y-las-moras",
    title: { es: "Tilo y las moras", en: "Tilo and the Blackberries" },
    blurb: {
      es: "Tilo tiene una canasta llena de moras y nadie con quien comerlas. Nico tiene una idea.",
      en: "Tilo has a basket full of blackberries and no one to share them with. Nico has an idea.",
    },
    values: ["share"],
    age: "2–5",
    minutes: 3,
    color: "#E0703A",
    coverPage: 4,
    coloring: "tilo",
    premium: false,
    pages: [
      { scene: { t: "day", hog: true, basket: true }, text: {
        es: "En el bosque de los robles vivía Tilo, un erizo con una canasta llena de moras. —¡Son todas mías! —decía, abrazándola fuerte.",
        en: "In the oak forest lived Tilo, a hedgehog with a basket full of blackberries. \"They're all mine!\" he said, hugging it tight." } },
      { scene: { t: "dusk", hog: true, basket: true }, text: {
        es: "Una tarde, Nico paseaba por el sendero y encontró a Tilo sentado solo, comiendo moras sin ganas.",
        en: "One afternoon, Nico was walking along the path and found Tilo sitting alone, nibbling blackberries without much joy." } },
      { scene: { t: "dusk", hog: true }, text: {
        es: "—¿Por qué estás triste? —preguntó Nico. —Tengo muchas moras —suspiró Tilo—, pero nadie con quien comerlas.",
        en: "\"Why are you sad?\" asked Nico. \"I have lots of blackberries,\" Tilo sighed, \"but no one to eat them with.\"" } },
      { scene: { t: "day", hog: true, friends: true }, text: {
        es: "Nico tuvo una idea. —¿Y si invitamos a los demás? La ardilla trae nueces, el conejo trae zanahorias y tú pones las moras.",
        en: "Nico had an idea. \"What if we invite everyone? Squirrel brings nuts, Rabbit brings carrots and you bring the blackberries.\"" } },
      { scene: { t: "dusk", hog: true, friends: true, basket: true }, text: {
        es: "Esa tarde hubo un picnic bajo el roble más grande. La canasta de Tilo quedó vacía, pero su corazón quedó lleno.",
        en: "That afternoon there was a picnic under the biggest oak. Tilo's basket ended up empty, but his heart ended up full." } },
      { scene: { t: "night", hog: true, moon: true }, text: {
        es: "—Compartir es como multiplicar —dijo Tilo, riendo—. Gracias, Nico. Mañana te guardo las moras más dulces.",
        en: "\"Sharing is like multiplying,\" Tilo said with a laugh. \"Thank you, Nico. Tomorrow I'll save you the sweetest blackberries.\"" } },
    ],
  },
  {
    id: "el-dragon-que-no-podia-dormir",
    title: { es: "El dragón que no podía dormir", en: "The Dragon Who Couldn't Sleep" },
    blurb: {
      es: "Brasa tiene miedo de que su fuego se apague en la oscuridad. Nico le enseña un secreto.",
      en: "Brasa is afraid its fire will go out in the dark. Nico shares a little secret.",
    },
    values: ["dark", "sleep"],
    age: "3–7",
    minutes: 4,
    color: "#E24F7A",
    coverPage: 4,
    coloring: "dragon",
    premium: true,
    pages: [
      { scene: { t: "night", moon: true, dragon: true }, text: {
        es: "En lo alto de una colina vivía Brasa, un dragón verde del tamaño de un perro. Esa noche Brasa no podía dormir. Daba vueltas y vueltas en su cueva.",
        en: "On top of a hill lived Brasa, a green dragon the size of a dog. That night, Brasa couldn't sleep. Brasa tossed and turned in the cave." } },
      { scene: { t: "night", dragon: true }, text: {
        es: "Nico oyó un suspiro pequeñito y subió la colina con su linterna. —¿Qué pasa? —preguntó. —Si cierro los ojos, mi fuego se apaga —dijo Brasa—. Y me da miedo la oscuridad.",
        en: "Nico heard a tiny sigh and climbed the hill with a flashlight. \"What's wrong?\" he asked. \"If I close my eyes, my fire goes out,\" said Brasa. \"And the dark scares me.\"" } },
      { scene: { t: "night", dragon: true, moon: true }, text: {
        es: "—Tu fuego no se va —dijo Nico—. Solo descansa, igual que tú. Vamos a respirar juntos, hondo y despacio. Una vez. Dos veces. Tres veces.",
        en: "\"Your fire isn't going anywhere,\" said Nico. \"It's just resting, like you. Let's breathe together, deep and slow. Once. Twice. Three times.\"" } },
      { scene: { t: "night", dragon: true, ff: 3 }, text: {
        es: "Brasa respiró hondo y soltó una chispita dorada. Después, otra. Las chispas subieron como estrellas chiquitas y se quedaron brillando sobre la cueva.",
        en: "Brasa took a deep breath and let out a tiny golden spark. Then another. The sparks floated up like little stars and stayed glowing above the cave." } },
      { scene: { t: "night", dragon: true, ff: 7, moon: true }, text: {
        es: "—Mira —susurró Nico—. Tu fuego se volvió una luz de noche. Ahora la oscuridad tiene lucecitas. Brasa sonrió, bostezó muy grande y apoyó la cabeza en las patas.",
        en: "\"Look,\" whispered Nico. \"Your fire turned into a night-light. Now the dark has little lights in it.\" Brasa smiled, gave a big yawn and rested its head on its paws." } },
      { scene: { t: "night", dragon: true, ff: 4 }, text: {
        es: "Los ojos de Brasa se cerraron despacito. Las chispas siguieron brillando, suaves, cuidando su sueño. Nico bajó la colina en silencio. Buenas noches, Brasa. Buenas noches, Nico.",
        en: "Brasa's eyes closed slowly. The sparks kept glowing, soft and gentle, watching over the dream. Nico walked down the hill in silence. Good night, Brasa. Good night, Nico." } },
    ],
  },
  {
    id: "primer-dia-de-jardin",
    title: { es: "El primer día de jardín", en: "First Day of Preschool" },
    blurb: {
      es: "Nico tiene un poquito de nervios en su primer día. Un osito tímido y unas pinturas lo cambian todo.",
      en: "Nico feels a little nervous on his first day. A shy little bear and some paints change everything.",
    },
    values: ["school"],
    age: "3–5",
    minutes: 3,
    color: "#2FB58F",
    coverPage: 4,
    coloring: "jardin",
    premium: true,
    pages: [
      { scene: { t: "day" }, text: {
        es: "Hoy Nico tenía una mochila nueva con una nubecita colgando. Tenía muchas ganas, pero también un nudo chiquito en la panza.",
        en: "Today Nico had a brand-new backpack with a little cloud hanging from it. He was excited, but also had a tiny knot in his tummy." } },
      { scene: { t: "day" }, text: {
        es: "En la puerta del jardín esperaba Lola, una tortuga con delantal de colores. —Pasa, Nico —dijo—. Aquí hay un lugar para ti.",
        en: "At the preschool door, Lola the turtle was waiting in a rainbow apron. \"Come in, Nico,\" she said. \"There's a spot just for you.\"" } },
      { scene: { t: "day" }, text: {
        es: "Adentro había cojines, pinturas y un osito sentado solo en un rincón. Se llamaba Beto y apretaba su mochila con las dos manos.",
        en: "Inside there were cushions, paints and a little bear sitting alone in a corner. His name was Beto, and he was holding his backpack with both hands." } },
      { scene: { t: "day", friends: true }, text: {
        es: "Nico se sentó a su lado. —A mí también me late fuerte el corazón —dijo—. Pero mira, aquí hay pinturas. ¿Pintamos juntos?",
        en: "Nico sat down beside him. \"My heart is beating fast too,\" he said. \"But look, there are paints here. Shall we paint together?\"" } },
      { scene: { t: "day", friends: true }, text: {
        es: "Pintaron un sol enorme, con rayos de todos los colores. Beto sonrió, y el nudo de la panza de Nico se fue deshaciendo.",
        en: "They painted a huge sun with rays of every color. Beto smiled, and the knot in Nico's tummy slowly came undone." } },
      { scene: { t: "dusk", friends: true }, text: {
        es: "Cuando llegó la hora de volver a casa, Nico corrió a contarlo todo. —Mañana vuelvo —dijo—. Y Beto también.",
        en: "When it was time to go home, Nico ran to tell everyone all about it. \"I'll come back tomorrow,\" he said. \"And so will Beto.\"" } },
    ],
  },
  {
    id: "un-hermanito-en-casa",
    title: { es: "Un hermanito en casa", en: "A New Baby at Home" },
    blurb: {
      es: "Llegó un hermanito y todos hablan bajito. Nico descubre que hay lugar para uno más en el abrazo.",
      en: "A baby brother came home and everyone whispers. Nico finds there is room for one more in the hug.",
    },
    values: ["sibling"],
    age: "2–6",
    minutes: 3,
    color: "#7C6CF0",
    coverPage: 4,
    coloring: "hermanito",
    premium: true,
    pages: [
      { scene: { t: "day" }, text: {
        es: "Un día llegó a casa un hermanito muy pequeño. Todos hablaban bajito y lo miraban a él. Nico se quedó con su osito Miel, sin saber qué sentir.",
        en: "One day a tiny baby brother came home. Everyone spoke softly and looked at him. Nico stayed with Miel the teddy bear, not sure what to feel." } },
      { scene: { t: "dusk" }, text: {
        es: "—Es chiquito y hace mucho ruido —le susurró Nico a Miel—. ¿Y si ya no me quieren tanto? Y abrazó fuerte a Miel.",
        en: "\"He's tiny and so noisy,\" Nico whispered to Miel. \"What if they don't love me as much now?\" And he hugged Miel tight." } },
      { scene: { t: "night", moon: true }, text: {
        es: "Esa noche, alguien dijo: —¿Nos ayudas a cantarle una canción? Tú sabes las más lindas. Nico se acercó a la cuna, despacito.",
        en: "That night, someone said, \"Will you help us sing him a song? You know the nicest ones.\" Nico tiptoed over to the crib." } },
      { scene: { t: "night", moon: true }, text: {
        es: "Cuando Nico empezó a cantar, el hermanito abrió los ojos y le apretó el dedo con su manito. Era chiquita, tibia y muy fuerte.",
        en: "When Nico began to sing, the baby opened his eyes and squeezed Nico's finger with his little hand. It was tiny, warm and very strong." } },
      { scene: { t: "night", moon: true }, text: {
        es: "—Te está diciendo hola —dijeron. Nico sonrió. Por primera vez, el hermanito parecía un poquito suyo.",
        en: "\"He's saying hello to you,\" they said. Nico smiled. For the first time, the baby felt a little bit like family." } },
      { scene: { t: "night", moon: true, win: true }, text: {
        es: "Desde esa noche, Nico le canta una canción cada noche. Y aprendió que en un abrazo grande siempre hay lugar para uno más.",
        en: "Since that night, Nico sings him a song every night. And he learned that in a big hug there is always room for one more." } },
    ],
  },
  {
    id: "adios-chupete",
    title: { es: "Adiós, chupete", en: "Bye-Bye, Pacifier" },
    blurb: {
      es: "Nico ya está creciendo. Con ayuda de la luna, se despide de su chupete y duerme tranquilo.",
      en: "Nico is growing up. With help from the moon, he says goodbye to his pacifier and sleeps soundly.",
    },
    values: ["sleep"],
    age: "1–3",
    minutes: 3,
    color: "#4FA9F0",
    coverPage: 4,
    coloring: "chupete",
    premium: true,
    pages: [
      { scene: { t: "dusk" }, text: {
        es: "Nico tenía un chupete azul que viajaba a todas partes. Era suave, tibio y muy querido.",
        en: "Nico had a blue pacifier that came along everywhere. It was soft, warm and very loved." } },
      { scene: { t: "dusk" }, text: {
        es: "Pero Nico ya estaba creciendo. Sus zapatos eran más grandes, y sus palabras, también. Un día pensó: «Quizás ya es hora de despedirme».",
        en: "But Nico was growing up. His shoes were bigger now, and so were his words. One day he thought, \"Maybe it's time to say goodbye.\"" } },
      { scene: { t: "night", win: true }, text: {
        es: "Esa noche, Nico puso el chupete en una cajita con estrellas. —Gracias por acompañarme —le dijo—. Ahora las estrellas te van a cuidar.",
        en: "That night, Nico put the pacifier in a little box with stars on it. \"Thank you for keeping me company,\" he said. \"Now the stars will take care of you.\"" } },
      { scene: { t: "night", moon: true, win: true }, text: {
        es: "La luna, que miraba por la ventana, brilló un poquito más fuerte. Parecía decir: «Qué valiente eres».",
        en: "The moon, peeking through the window, shone a little brighter. It seemed to say, \"You are so brave.\"" } },
      { scene: { t: "night", moon: true }, text: {
        es: "Nico abrazó a su conejito de tela y sintió su pancita suave. Era un abrazo perfecto para dormir.",
        en: "Nico hugged his soft cloth bunny and felt its squishy tummy. It was a perfect hug for sleeping." } },
      { scene: { t: "night", moon: true, ff: 3 }, text: {
        es: "Cerró los ojos despacito. Afuera, las estrellas cuidaban la cajita. Y Nico se durmió con el corazón tranquilo y los brazos llenos de abrazo.",
        en: "He closed both eyes slowly. Outside, the stars watched over the little box. And Nico fell asleep with a calm heart and arms full of hug." } },
    ],
  },
  {
    id: "el-doctor-de-peluche",
    title: { es: "El doctor de peluche", en: "The Teddy Doctor" },
    blurb: {
      es: "Nico tiene control con el doctor. Con su osito y mucha valentía, descubre que no hay nada que temer.",
      en: "Nico has a checkup at the doctor's. With his teddy bear and lots of courage, he finds there is nothing to fear.",
    },
    values: ["brave"],
    age: "3–6",
    minutes: 3,
    color: "#38A3A5",
    coverPage: 4,
    coloring: "doctor",
    premium: true,
    pages: [
      { scene: { t: "day" }, text: {
        es: "Hoy Nico tenía control con el doctor. Su estómago hacía cosquillas, como si tuviera mariposas adentro.",
        en: "Today Nico had a checkup at the doctor's. His tummy felt tickly, like it had butterflies inside." } },
      { scene: { t: "day" }, text: {
        es: "En la sala de espera había juguetes y una pecera. Nico abrazó a su osito Miel. —Tú vienes conmigo —le susurró.",
        en: "In the waiting room there were toys and a fish tank. Nico hugged Miel the teddy bear. \"You're coming with me,\" he whispered." } },
      { scene: { t: "day" }, text: {
        es: "La doctora Ana tenía una bata blanca y una sonrisa grande. —Primero revisamos a Miel —dijo—. Así ves cómo es.",
        en: "Doctor Ana wore a white coat and a big smile. \"First we check Miel,\" she said. \"That way you can see how it works.\"" } },
      { scene: { t: "day" }, text: {
        es: "Con el estetoscopio, escucharon el corazón de Miel. Pum, pum, pum. Luego escucharon el de Nico. ¡Pum, pum, pum! Sonaba igual de fuerte.",
        en: "With the stethoscope, they listened to Miel's heart. Boom, boom, boom. Then they listened to Nico's. Boom, boom, boom! It sounded just as strong." } },
      { scene: { t: "day", friends: true }, text: {
        es: "Nico abrió grande la boca y dijo «aaah». Respiró hondo, y todo terminó rapidito.",
        en: "Nico opened wide and said \"aaah.\" One deep breath, and it was all over, quick as a wink." } },
      { scene: { t: "dusk", friends: true }, text: {
        es: "Al salir, la doctora le dio una estrella dorada. —Fuiste muy valiente —dijo. Nico sonrió: los dos habían sido valientes, él y Miel.",
        en: "On the way out, the doctor gave him a golden star. \"You were so brave,\" she said. Nico smiled. Both of them had been brave, he and Miel." } },
    ],
  },
  {
    id: "un-dia-gris",
    title: { es: "Un día gris", en: "A Gray Day" },
    blurb: {
      es: "Llueve y Nico no puede salir. A veces los días grises también tienen su magia.",
      en: "It's raining and Nico can't go out. Sometimes gray days have their own magic.",
    },
    values: ["feelings"],
    age: "2–5",
    minutes: 3,
    color: "#6B7FA3",
    coverPage: 4,
    coloring: "lluvia",
    premium: true,
    pages: [
      { scene: { t: "day" }, text: {
        es: "Afuera llovía y llovía. Nico miraba por la ventana con los brazos cruzados. Hoy no había parque.",
        en: "Outside it rained and rained. Nico watched from the window with arms crossed. No park today." } },
      { scene: { t: "day", win: true }, text: {
        es: "—Estoy un poquito triste —dijo Nico. Y no pasaba nada por estar así. Las nubes también se ponen tristes a veces.",
        en: "\"I'm a little sad,\" said Nico. And that was okay. Clouds get sad sometimes too." } },
      { scene: { t: "day", win: true }, text: {
        es: "Las gotas bajaban por el vidrio, una carrera de gotitas. —Esa va a ganar —dijo Nico—. ¡No, esa otra!",
        en: "Raindrops slid down the glass, a race of tiny drops. \"That one will win,\" said Nico. \"No, that one!\"" } },
      { scene: { t: "day" }, text: {
        es: "Entonces Nico se puso las botas rojas y salió al balcón con un paraguas grande. ¡Plic, plic, ploc! La lluvia cantaba una canción.",
        en: "Then Nico put on red boots and stepped onto the balcony under a big umbrella. Plink, plink, plop! The rain was singing a song." } },
      { scene: { t: "dusk" }, text: {
        es: "Más tarde, Nico construyó un fuerte con mantas y almohadas. Adentro había luz, galletitas y un cuento.",
        en: "Later, Nico built a fort with blankets and pillows. Inside there was light, cookies and a story." } },
      { scene: { t: "dusk" }, text: {
        es: "Al caer la tarde, la lluvia se fue y apareció un arcoíris. Nico sonrió. El día gris había terminado con colores.",
        en: "As evening came, the rain left and a rainbow appeared. Nico smiled. The gray day had ended in color." } },
    ],
  },
  {
    id: "el-columpio-de-dos",
    title: { es: "El columpio de dos", en: "The Swing for Two" },
    blurb: {
      es: "En el parque queda un solo columpio libre y otro niño lo quiere también. Nico descubre cómo hacer un amigo.",
      en: "At the park there is one free swing and another child wants it too. Nico finds out how to make a friend.",
    },
    values: ["friend", "share"],
    age: "3–6",
    minutes: 3,
    color: "#E8A93C",
    coverPage: 4,
    coloring: "columpio",
    premium: true,
    pages: [
      { scene: { t: "day" }, text: {
        es: "En el parque, Nico corrió hacia el columpio rojo. ¡Ya casi llegaba! Pero otro niño llegó al mismo tiempo.",
        en: "At the park, Nico ran to the red swing. Almost there! But another child arrived at the same time." } },
      { scene: { t: "day" }, text: {
        es: "Los dos se quedaron quietos. Los dos querían el mismo columpio. Nico sintió un calorcito en la cara.",
        en: "They both stood still. They both wanted the same swing. Nico's cheeks felt warm." } },
      { scene: { t: "day" }, text: {
        es: "—Yo me llamo Teo —dijo el otro niño, bajito. —Yo me llamo Nico. ¿Cuál es tu juego favorito?",
        en: "\"My name is Teo,\" said the other child, softly. \"I'm Nico. What's your favorite game?\"" } },
      { scene: { t: "day" }, text: {
        es: "—Subirme muy alto —dijeron los dos a la vez. Y se rieron. —¡Tengo una idea! —dijo Nico—. Primero tú, después yo.",
        en: "\"Going really high,\" they both said at once. And they laughed. \"I have an idea!\" said Nico. \"You first, then me.\"" } },
      { scene: { t: "day", friends: true }, text: {
        es: "Teo se columpió hasta casi tocar las nubes. Después le tocó a Nico. Contaron juntos: uno, dos, tres… ¡arriba!",
        en: "Teo swung until he almost touched the clouds. Then it was Nico's turn. They counted together: one, two, three… up!" } },
      { scene: { t: "dusk", friends: true }, text: {
        es: "Cuando el sol se fue a dormir, Teo y Nico se despidieron. —Mañana nos vemos en el columpio —dijeron. Y los dos tenían un amigo nuevo.",
        en: "When the sun went to sleep, Teo and Nico said goodbye. \"See you tomorrow at the swing,\" they said. And each had a new friend." } },
    ],
  },
  {
    id: "la-sonrisa-de-la-luna",
    title: { es: "La sonrisa de la luna", en: "The Moon's Smile" },
    blurb: {
      es: "Antes de dormir, Nico se cepilla los dientes mientras la luna mira. Una sonrisa brillante para soñar.",
      en: "Before bed, Nico brushes his teeth while the moon watches. A bright smile to dream with.",
    },
    values: ["sleep", "habits"],
    age: "1–4",
    minutes: 3,
    color: "#A15DC8",
    coverPage: 4,
    coloring: "sonrisa",
    premium: true,
    pages: [
      { scene: { t: "night" }, text: {
        es: "Era hora de dormir. Nico tenía el pijama puesto y los ojitos medio cerrados. Pero faltaba algo muy importante.",
        en: "It was bedtime. Nico had pajamas on and sleepy eyes. But something important was still missing." } },
      { scene: { t: "night" }, text: {
        es: "—¡Los dientes! —dijo Nico. Fue al baño, tomó su cepillo azul y le puso una gotita de pasta.",
        en: "\"My teeth!\" said Nico. In the bathroom, he picked up his blue brush and put on a tiny dab of toothpaste." } },
      { scene: { t: "night", moon: true, win: true }, text: {
        es: "Por la ventana, la luna miraba. —¿Me enseñas cómo? —parecía preguntar. La luna no tenía dientes, pero tenía una sonrisa enorme.",
        en: "Through the window, the moon was watching. \"Will you show me how?\" it seemed to ask. The moon had no teeth, but it had a huge smile." } },
      { scene: { t: "night" }, text: {
        es: "Arriba, abajo, arriba, abajo. Nico cepilló despacito cada diente, adelante y atrás, y también la lengua.",
        en: "Up, down, up, down. Nico brushed every tooth slowly, front and back, and his tongue too." } },
      { scene: { t: "night" }, text: {
        es: "Después tomó un sorbito de agua y se enjuagó. ¡Burbujas! Frente al espejo, Nico sonrió con todos los dientes.",
        en: "Then he took a sip of water and rinsed. Bubbles! In the mirror, Nico smiled with every tooth." } },
      { scene: { t: "night", moon: true, win: true }, text: {
        es: "La luna brilló aún más, como si dijera «¡qué linda sonrisa!». Nico se metió en la cama y soñó con una sonrisa de luna.",
        en: "The moon shone even brighter, as if saying \"what a lovely smile!\" Nico climbed into bed and dreamed of a moon-shaped smile." } },
    ],
  },
];

/** Títulos que se muestran en el estante como "Pronto". */
export type SoonBook = { id: string; title: Record<Lang, string>; color: string; age: string; values: ValueKey[]; art: string };

export const COMING_SOON: SoonBook[] = [];

/** Temas que aparecen como filtros en el estante. */
export const FILTERS: ValueKey[] = ["dark", "share", "sleep", "school", "sibling", "brave", "feelings", "friend", "habits"];

export function getStory(id: string) {
  return STORIES.find((s) => s.id === id);
}
