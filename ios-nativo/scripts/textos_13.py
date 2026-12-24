#!/usr/bin/env python3
"""Textos de interfaz de la 1.3 (ES/EN) en Localizable.xcstrings: sin nombre del niño; claves nuevas."""
import json, os
RUTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Modulos", "Sources", "Contenido", "Localizable.xcstrings")
CAMBIOS = {
    "app.lema": ("Cuentos para dormir", "Bedtime stories"),
    "diseno.muestra": ("Cuentos para dormir", "Bedtime stories"),
    "estante.titulo": ("Cuentos", "Stories"),
    "inicio.hola": ("¡Hola!", "Hi!"),
    "reader.endMsg": ("Fin", "The end"),
    "puzzle.lograsteNombre": ("¡Lo lograste!", "You did it!"),
    "compra.privacidadTexto": (
        "Lunacuento guarda solo la actividad en la app (cuentos leídos, favoritos, lunas y dibujos), y todo queda en el dispositivo. Nada sale del dispositivo: sin cuentas, sin anuncios y sin rastreadores. La compra la procesa Apple; nunca vemos datos de pago.",
        "Lunacuento only stores activity in the app (stories read, favorites, moons and drawings), and it all stays on the device. Nothing leaves the device: no accounts, no ads and no trackers. Apple processes the purchase; we never see payment details."),
    "ajustes.borrarNota": (
        "Borra el cuento por el que van, favoritos, leídos, las lunas y el avance de los juegos. Los dibujos guardados se mantienen. No se puede deshacer.",
        "Erases reading progress, favorites, finished stories, moons and game progress. Saved drawings stay. This can't be undone."),
    # Nuevas
    "inicio.escuchar": ("Escuchar", "Listen"),
    "inicio.escucharCuento": ("Escuchar {t}", "Listen to {t}"),
    "inicio.estante": ("Cuentos", "Stories"),
    "inicio.pintar": ("Pintar", "Paint"),
    "inicio.jugar": ("Jugar", "Play"),
    "inicio.cuentoDe": ("Cuento {a} de {b}", "Story {a} of {b}"),
    "inicio.desliza": ("Desliza para cambiar de cuento", "Swipe to change story"),
    "estante.abiertos": ("Para escuchar", "Ready to listen"),
    "estante.completo": ("Con Lunacuento completo", "With Lunacuento complete"),
    "estante.adultos": ("Para adultos", "For grown-ups"),
    "estante.volver": ("Volver", "Back"),
    "reader.back": ("Volver", "Back"),
    "reader.nextStory": ("Siguiente cuento", "Next story"),
    "reader.paint": ("Pintar", "Paint"),
    "reader.againShort": ("Otra vez", "Again"),
    "reader.sleepHint": ("Baja el brillo, lee el cuento y sigue con una nana", "Dims the screen, reads the story and plays a lullaby"),
    "reader.wake": ("Toca para encender la pantalla", "Tap to wake the screen"),
    "reader.nana": ("Nana", "Lullaby"),
    "lunas.titulo": ("Treinta lunas", "Thirty moons"),
    "lunas.nota": ("Cada noche con cuento enciende una luna.", "Every bedtime story lights a moon."),
    "lunas.cuenta": ("{a} de 30 lunas", "{a} of 30 moons"),
    "lunas.abrir": ("Treinta lunas: {a} encendidas", "Thirty moons: {a} lit"),
    "ajustes.musica": ("Música", "Music"),
    "ajustes.musicaJugar": ("Música de Jugar", "Play music"),
    "ajustes.nana": ("Nana después del cuento", "Lullaby after the story"),
    "ajustes.nanaMin": ("{m} min", "{m} min"),
    "ajustes.dormir": ("Dormir", "Sleep"),
    "ajustes.dormirNota": ("La luna del cuento baja el brillo, lee, sigue con la nana y apaga la pantalla. El audio sigue con el teléfono bloqueado.",
                           "The moon in a story dims the screen, reads, plays the lullaby and turns the screen off. Audio keeps playing with the phone locked."),
    "ajustes.sonidosDormir": ("Sonidos para dormir", "Sleep sounds"),
    "ajustes.biblioteca": ("Mi biblioteca", "My library"),
    "jugar.titulo": ("¡A jugar!", "Let's play!"),
    "jugar.puzzle": ("Puzzle", "Puzzle"),
}
QUITAR = ["inicio.nombre", "inicio.nombreEtiqueta", "mobile.change", "reader.forName", "shelf.forName", "shelf.forLabel",
          "reader.storyNight", "reader.timerAllNight", "reader.timerMin", "reader.timer", "reader.timerOff", "reader.noVoice"]


def main():
    d = json.load(open(RUTA, encoding="utf-8"))
    for clave, (es, en) in CAMBIOS.items():
        d["strings"][clave] = {"extractionState": "manual", "localizations": {
            "es": {"stringUnit": {"state": "translated", "value": es}},
            "en": {"stringUnit": {"state": "translated", "value": en}}}}
    for clave in QUITAR:
        d["strings"].pop(clave, None)
    json.dump(d, open(RUTA, "w", encoding="utf-8"), ensure_ascii=False, indent=2, separators=(",", ": "))
    open(RUTA, "a").write("\n")
    print(len(d["strings"]), "claves")


if __name__ == "__main__":
    main()
