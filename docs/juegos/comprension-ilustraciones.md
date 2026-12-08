# Comprensión · dibujos por generar (sin generar todavía)

Banco de preguntas: `comprension-banco.json` (44 preguntas, ES/EN).

## Tipos de pregunta
| Tipo | Preguntas | Opciones | Dibujos nuevos |
|---|---|---|---|
| ¿Qué come…? (animal se mueve, al acertar come) | 10 | 3 dibujos | animal + ítems |
| ¿Dónde vive…? | 6 | 3 dibujos | animal + ítems |
| ¿Qué usas…? (sin animal) | 8 | 3 dibujos | solo ítems |
| De los cuentos (¿quién…? ¿qué…?) | 20 | 3 páginas del mismo cuento | **ninguno** (reusa las páginas ya ilustradas) |

## Dibujos nuevos: 37
- **11 animales** (`animal-<id>`): conejo, perro, gato, oso, vaca, mono, pájaro, tortuga, ratón, pez, abeja. Una imagen por animal, cuerpo entero, de frente/tres cuartos. El movimiento (saltito, respirar, parpadeo, comer al acertar) se hace en SwiftUI con transformaciones; no hacen falta cuadros de animación.
- **26 ítems** (`item-<id>`):
  - comida (10): zanahoria, hueso, pescado, miel, pasto, banana, semillas, lechuga, queso, manzana
  - hogares (6): pecera, nido, casita-perro, colmena, cueva, granja
  - cosas (10): paraguas, botas-lluvia, lentes-sol, cepillo-dientes, cama, bufanda, jabon, zapatillas, gorro-lana, pelota

Todos con el estilo único de `docs/guia-ilustracion.md` (misma familia que los cuentos), un solo objeto centrado, fondo liso crema, sin texto, para recortarlos en una tarjeta redonda.

## Costo estimado (OpenAI `gpt-image-2`, calidad media, cuadrada, factor 1,5)
- 37 imágenes × ~US$0,06 = **~US$2,3** (con holgura, tope US$3).
- Si algún dibujo sale mal, regenerar con `--forzar` cuesta ~US$0,06 cada uno.

## Pendiente de autorización
No se generó nada. Necesito el OK del dueño para gastar ~US$2,3 en OpenAI (queda saldo estimado ~US$4).
