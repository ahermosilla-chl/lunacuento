# Sonidos de Lunacuento

Todos los sonidos están **sintetizados en el dispositivo con Web Audio** (`src/lib/sound.ts`). No hay archivos de audio, no se descarga nada y **no se usa ElevenLabs ni ningún servicio de pago**. Como son código propio, no hay licencias de terceros que atribuir.

| Sonido | Dónde suena | Cómo se genera |
|---|---|---|
| `click` | botones, chips, íconos | tono triangular corto (540 Hz, 70 ms) |
| `pop` | tocar un libro | seno que sube de 340 a 640 Hz + armónico |
| `page` | pasar página | ráfaga de ruido filtrado (papel) + golpe grave suave |
| `open` | la tapa del libro se abre | cinco campanitas (C6–E7) con parcial inarmónico + susurro brillante |
| `paint` | rellenar una zona | burbuja: seno que sube de 280 a 880 Hz |
| `brush` | soltar una pincelada | ruido filtrado corto |
| `celebrate` | terminar un cuento | melodía corta (C5–E5–G5–C6) y destellos agudos |

## Reglas
- **Nada suena antes de la primera interacción**: el `AudioContext` no se crea hasta el primer toque, clic o tecla (`SoundBoot`).
- **Volumen suave**: ganancia maestra 0,22 y un compresor.
- **Botón de sonido** (activado/apagado) en el header y en el lector; se guarda en el dispositivo (`lc_sound`). Apagado, no se crea ningún sonido.
- `data-sound="none"` en un elemento evita el clic genérico (se usa en los botones de página, que ya suenan a papel); `data-sound="pop"` da el "pop" de los libros.

## Si más adelante se quieren archivos reales
Usar solo audio **CC0** (por ejemplo los paquetes de Kenney, https://kenney.nl/assets, dominio público) y anotar aquí el paquete, el archivo y su licencia. No usar ElevenLabs sin autorización del dueño.

## Música de fondo y clics dinámicos (iOS)

- `Diseno/MusicaFondo.swift`: música generativa (caja de música / nana) sintetizada en el dispositivo con `AVAudioEngine`. Pentatónica mayor, tempo lento, eco, colchón suave; la semilla cambia cada 4 compases. Generación y síntesis son funciones puras (misma semilla, misma secuencia).
- Interruptor propio `lc_music` (activada por defecto), separado de `lc_sound`; `BotonMusica` va junto a `BotonSonido`. Categoría `.ambient`.
- Color por sección: Inicio/Cuentos cálida (62 bpm), Puzzle juguetona (84), Dibujo tranquila (52). Cambia en el siguiente compás.
- Ducking: baja a ~12 % mientras habla el narrador (`NarradorVoz`) y se restaura al terminar o detener. Modo dormir del Lector: tempo ×0,7, menos notas y volumen ×0,5. Fundido de 0,5 s al pasar a segundo plano.
- Clics: `CurvaClic` sube un paso de la pentatónica si se toca en menos de 0,6 s, vuelve a la base tras 1 s y nunca repite el mismo paso dos veces seguidas.
- Movimiento reutilizable (`VidaMovimiento.swift`): `flotar`, `temblar`, `rebotar`, `saltitoSimbolo`, `destelloOcasional`, `OndaColor`, `ConfetiView` (todo se apaga con Reducir movimiento).
