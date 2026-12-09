# Maquetas iOS aprobadas (referencia visual)

Capturas de las maquetas de diseño de Lunacuento iOS (iPhone 390×844 a 2x; iPad 1180×820 a 1x), con las ilustraciones y fuentes reales del repo. **Son referencia de estructura, jerarquía, color y ánimo; no de píxeles exactos.**

| Archivo | Pantalla | Fase |
|---|---|---|
| `01-iphone-inicio.png` | Inicio iPhone: saludo, "Sigue leyendo", accesos (Cuentos/Puzzle/Dibujo), fila de portadas, barra inferior flotante | F0/F1 |
| `02-ipad-estante.png` | Estante iPad: cielo con la ilustración `hero-inicio`, filtros, estantes de madera, "Sigue leyendo", "Para jugar" | F1 |
| `03-ipad-lector.png` | Lector-libro iPad: doble página, palabra iluminada, esquina que se curva, controles | F1 |
| `04-ipad-puzzle.png` | Puzzle iPad: tablero en marco de madera, pieza arrastrada, bandeja, 4/9/16/24 | F3 |
| `05-ipad-dibujo.png` | Taller de dibujo iPad: herramientas, papel con línea, grosor, paleta | F2 |

Sin pantalla de compra: la app es de pago único al descargar (US$4,99) y no tiene compras dentro de la app.

## Cosas que NO debes copiar de las capturas
- En `02-ipad-estante.png` el texto "edad · min" de la primera fila queda tapado por la segunda fila: es un defecto de la maqueta. Implementa con espacio suficiente.
- Los datos (títulos, edades, candado solo en el dragón, cinta "Pronto" en los 3 que faltan) son los reales de `cuentos.json`; si difieren, manda el JSON.
- Las maquetas estaban en movimiento (estrellas que titilan, luciérnagas, libro que se levanta, esquina que se curva, palabra que late, pieza que encaja con chispas, trazos de crayón que se dibujan, botón de reproducir que late). Las capturas congelan un instante. Implementa esos movimientos con resortes y respeta "Reducir movimiento".
