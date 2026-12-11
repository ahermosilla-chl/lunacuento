import Foundation

/// Hora de dormir no debe sonar encima de un cuento o de un juego con voz. Lector, Juegos, Puzzle y Dibujo
/// no dependen del módulo Dormir: la app registra aquí cómo pausarlo y ellos llaman a `pausarSiSuena()`.
public enum PausaDormir {
    public static var pausar: (() -> Void)?

    /// Pausa los sonidos para dormir si están sonando (si no, no hace nada).
    public static func pausarSiSuena() { pausar?() }
}
