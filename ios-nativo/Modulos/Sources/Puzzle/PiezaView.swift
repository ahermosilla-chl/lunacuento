import SwiftUI
import Contenido
import Diseno

/// Contorno de una pieza en su propio cuadro (con margen para las lengüetas).
struct PiezaShape: Shape {
    let geometria: GeometriaPuzzle
    let fila: Int
    let columna: Int
    let lado: CGFloat

    func path(in rect: CGRect) -> Path {
        geometria.caminoLocal(fila: fila, columna: columna, lado: lado)
    }
}

/// Una pieza: el trozo de la imagen recortado con su contorno.
struct PiezaView: View {
    let imagen: UIImage
    let geometria: GeometriaPuzzle
    let fila: Int
    let columna: Int
    let lado: CGFloat
    var elevada = false
    var resaltada = false

    @Environment(\.accessibilityReduceMotion) private var reducir

    /// Lado del cuadro de la pieza (con margen).
    static func cuadro(lado: CGFloat) -> CGFloat { lado * (1 + 2 * GeometriaPuzzle.margen) }

    var body: some View {
        let m = GeometriaPuzzle.margen * lado
        let ancho = lado * CGFloat(geometria.columnas)
        let alto = lado * CGFloat(geometria.filas)
        let forma = PiezaShape(geometria: geometria, fila: fila, columna: columna, lado: lado)
        ZStack(alignment: .topLeading) {
            Image(uiImage: imagen)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: ancho, height: alto)
                .clipped()
                .offset(x: m - CGFloat(columna) * lado, y: m - CGFloat(fila) * lado)
        }
        .frame(width: Self.cuadro(lado: lado), height: Self.cuadro(lado: lado), alignment: .topLeading)
        .clipShape(forma)
        .overlay(forma.stroke(Color.white.opacity(0.55), lineWidth: max(1, lado * 0.018)))
        .overlay(forma.stroke(Paleta.ink.opacity(0.28), lineWidth: max(0.5, lado * 0.008)))
        .shadow(color: Paleta.ink.opacity(elevada ? 0.4 : 0.2), radius: elevada ? 10 : 3, x: 0, y: elevada ? 8 : 2)
        .overlay { if resaltada { resaltado(forma) } }
        .contentShape(forma)
    }

    /// Contorno amarillo con pulso suave (quieto con Reducir movimiento).
    @ViewBuilder
    private func resaltado(_ forma: PiezaShape) -> some View {
        if reducir {
            forma.stroke(Paleta.sun, lineWidth: max(3, lado * 0.06))
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { linea in
                let t = linea.date.timeIntervalSinceReferenceDate
                forma.stroke(Paleta.sun, lineWidth: max(3, lado * 0.06))
                    .opacity(0.55 + 0.45 * sin(t * 5))
            }
        }
    }
}
