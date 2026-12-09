import SwiftUI
import Diseno

/// Estrella de 5 puntas.
struct FormaEstrella: Shape {
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY)
        let externo = min(r.width, r.height) / 2
        let interno = externo * 0.45
        var p = Path()
        for i in 0..<10 {
            let radio = i.isMultiple(of: 2) ? externo : interno
            let angulo = Double(i) * .pi / 5 - .pi / 2
            let punto = CGPoint(x: c.x + CGFloat(cos(angulo)) * radio, y: c.y + CGFloat(sin(angulo)) * radio * 1.02)
            if i == 0 { p.move(to: punto) } else { p.addLine(to: punto) }
        }
        p.closeSubpath()
        return p
    }
}

/// Un objeto para contar, dibujado con formas y colores de Paleta (sin emojis ni imágenes).
public struct ObjetoMatesView: View {
    let objeto: ObjetoMates
    public init(_ objeto: ObjetoMates) { self.objeto = objeto }

    public var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack { dibujo(s) }
                .frame(width: g.size.width, height: g.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func dibujo(_ s: CGFloat) -> some View {
        switch objeto {
        case .estrella:
            FormaEstrella().fill(Paleta.sun)
                .overlay(FormaEstrella().stroke(Paleta.sunInk.opacity(0.35), lineWidth: max(1, s * 0.03)))
                .frame(width: s * 0.95, height: s * 0.95)
        case .manzana:
            ZStack {
                Capsule().fill(Paleta.wood).frame(width: s * 0.07, height: s * 0.2).offset(y: -s * 0.36)
                Ellipse().fill(Paleta.mint).frame(width: s * 0.26, height: s * 0.13)
                    .rotationEffect(.degrees(-25)).offset(x: s * 0.14, y: -s * 0.37)
                HStack(spacing: -s * 0.2) {
                    Circle().fill(Paleta.rose)
                    Circle().fill(Paleta.rose)
                }
                .frame(width: s * 0.9, height: s * 0.62)
                .offset(y: s * 0.08)
                Circle().fill(Color.white.opacity(0.45)).frame(width: s * 0.12).offset(x: -s * 0.2, y: -s * 0.04)
            }
        case .globo:
            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: s * 0.5, y: s * 0.72))
                    p.addQuadCurve(to: CGPoint(x: s * 0.5, y: s), control: CGPoint(x: s * 0.62, y: s * 0.86))
                }
                .stroke(Paleta.muted, lineWidth: max(1, s * 0.03))
                .frame(width: s, height: s)
                Ellipse().fill(Paleta.sky).frame(width: s * 0.62, height: s * 0.72).offset(y: -s * 0.13)
                FormaEstrella().fill(Paleta.sky).frame(width: s * 0.12, height: s * 0.1).offset(y: s * 0.24)
                Ellipse().fill(Color.white.opacity(0.45)).frame(width: s * 0.12, height: s * 0.2).offset(x: -s * 0.14, y: -s * 0.24)
            }
        case .flor:
            ZStack {
                ForEach(0..<5, id: \.self) { i in
                    Circle().fill(Paleta.grape)
                        .frame(width: s * 0.38)
                        .offset(y: -s * 0.25)
                        .rotationEffect(.degrees(Double(i) * 72))
                }
                Circle().fill(Paleta.sun).frame(width: s * 0.32)
            }
        }
    }
}

/// Dibujo de la escena de Mates. `clave` cambia con cada pregunta para reiniciar las animaciones.
public struct EscenaMatesView: View {
    let escena: EscenaMates
    @Environment(\.accessibilityReduceMotion) private var reducir
    @State private var visibles = 0
    @State private var juntar = false
    @State private var saltos: [Int: Int] = [:]
    @Namespace private var ns

    public init(escena: EscenaMates) { self.escena = escena }

    public var body: some View {
        GeometryReader { g in
            contenido(g.size)
                .frame(width: g.size.width, height: g.size.height)
        }
        .task { await animar() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: descripcion))
    }

    // MARK: Por tipo

    @ViewBuilder
    private func contenido(_ t: CGSize) -> some View {
        switch escena {
        case let .contar(o, n):
            grupo(o, cantidad: n, desde: 0, area: t)
        case let .sumar(o, a, b):
            // Separados con "+"; al juntar, cada objeto viaja (matchedGeometryEffect) a un solo grupo.
            if juntar {
                grupo(o, cantidad: a + b, desde: 0, area: t)
            } else {
                let mitad = CGSize(width: t.width * 0.42, height: t.height)
                let lado = Self.cuadricula(max(a, b), mitad).lado
                HStack(spacing: 14) {
                    grupo(o, cantidad: a, desde: 0, area: mitad, ladoMax: lado)
                    Text(verbatim: "+")
                        .font(.baloo(44, .negrita))
                        .foregroundStyle(Paleta.violetInk)
                    grupo(o, cantidad: b, desde: a, area: mitad, ladoMax: lado)
                }
            }
        case let .restar(o, total, quitar):
            grupo(o, cantidad: total, desde: 0, area: t, seVan: (total - quitar)..<total)
        case let .mayor(numeros):
            // Fichas iguales (ninguna resaltada): el tamaño no delata la respuesta.
            HStack(spacing: 12) {
                ForEach(Array(numeros.enumerated()), id: \.offset) { i, n in ficha(String(n), i, area: t, cuantas: numeros.count) }
            }
        case let .serie(terminos):
            HStack(spacing: 12) {
                ForEach(Array((terminos.map(String.init) + ["?"]).enumerated()), id: \.offset) { i, texto in
                    ficha(texto, i, area: t, cuantas: terminos.count + 1, hueco: i == terminos.count)
                }
            }
        }
    }

    /// Ficha de número (serie y mayor): violetSoft, Baloo negrita, aparece en cascada. `hueco` = el "?" de la serie.
    private func ficha(_ texto: String, _ i: Int, area t: CGSize, cuantas: Int, hueco: Bool = false) -> some View {
        Text(verbatim: texto)
            .font(.baloo(min(56, t.height * 0.4), .negrita))
            .foregroundStyle(hueco ? Paleta.sunInk : Paleta.ink)
            .frame(minWidth: min(84, t.width / CGFloat(max(cuantas, 3) + 1)), minHeight: min(84, t.height * 0.6))
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(hueco ? Paleta.sun : Paleta.violetSoft))
            .saltito(disparo: saltos[i, default: 0])
            .opacity(i < visibles ? 1 : 0)
    }

    /// Objetos en cuadrícula, del mayor tamaño que quepa. `desde` = número del primero (para la cascada).
    private func grupo(_ o: ObjetoMates, cantidad n: Int, desde: Int, area: CGSize, seVan: Range<Int> = 0..<0,
                       ladoMax: CGFloat = .infinity) -> some View {
        let (columnas, ladoPropio) = Self.cuadricula(n, area)
        let lado = min(ladoPropio, ladoMax)
        let filas = Int((Double(n) / Double(columnas)).rounded(.up))
        return VStack(spacing: lado * 0.15) {
            ForEach(0..<filas, id: \.self) { f in
                HStack(spacing: lado * 0.15) {
                    ForEach(0..<min(columnas, n - f * columnas), id: \.self) { c in
                        let i = f * columnas + c
                        let seVa = seVan.contains(i) && juntar
                        ObjetoMatesView(o)
                            .frame(width: lado, height: lado)
                            .matchedGeometryEffect(id: desde + i, in: ns)
                            .saltito(disparo: saltos[desde + i, default: 0], altura: lado * 0.25)
                            .opacity(desde + i < visibles ? (seVa ? 0.15 : 1) : 0)
                            .offset(y: seVa ? -lado * 0.4 : 0)
                            .scaleEffect(seVa ? 0.8 : 1)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                saltos[desde + i, default: 0] += 1
                                Sonidos.tocar(.pop)
                            }
                    }
                }
            }
        }
    }

    /// Columnas y lado (pt) para que `n` objetos cuadrados quepan en `area` lo más grandes posible (≤ 72 pt).
    /// Entre opciones de tamaño parecido gana la más cuadrada (una columna larga cuesta contarla).
    static func cuadricula(_ n: Int, _ area: CGSize) -> (columnas: Int, lado: CGFloat) {
        guard n > 0 else { return (1, 0) }
        var mejor = (columnas: 1, lado: CGFloat(0), puntos: -CGFloat.infinity)
        for c in 1...n {
            let filas = (Double(n) / Double(c)).rounded(.up)
            let lado = min(area.width / (CGFloat(c) * 1.15), area.height / (CGFloat(filas) * 1.15), 72)
            let puntos = lado - 0.8 * CGFloat(abs(Double(c) - filas))
            if puntos > mejor.puntos { mejor = (c, lado, puntos) }
        }
        return (mejor.columnas, mejor.lado)
    }

    private var cantidadAnimada: Int {
        switch escena {
        case let .contar(_, n): return n
        case let .sumar(_, a, b): return a + b
        case let .restar(_, total, _): return total
        case let .mayor(n): return n.count
        case let .serie(t): return t.count + 1
        }
    }

    /// Cascada: cada objeto aparece y da un saltito (como si se contara). Luego suma = se juntan, resta = se van.
    /// Con "Reducir movimiento": todo aparece directo, sin saltos ni viajes.
    private func animar() async {
        let n = cantidadAnimada
        if reducir {
            // Aparición directa. La suma queda en dos grupos con "+"; en la resta, los que se van ya aparecen apagados.
            visibles = n
            if case .restar = escena { juntar = true }
            return
        }
        let paso: UInt64 = n > 10 ? 90_000_000 : 160_000_000
        for i in 0..<n {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { visibles = i + 1 }
            saltos[i, default: 0] += 1
            try? await Task.sleep(nanoseconds: paso)
            if Task.isCancelled { return }
        }
        switch escena {
        case .sumar, .restar:
            try? await Task.sleep(nanoseconds: 500_000_000)
            withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) { juntar = true }
        default: break
        }
    }

    private var descripcion: String {
        switch escena {
        case let .contar(o, n): return "\(n) \(T(o.nombreES.varios, o.nombreEN.varios))"
        case let .sumar(o, a, b): return "\(a) + \(b) \(T(o.nombreES.varios, o.nombreEN.varios))"
        case let .restar(o, total, quitar): return "\(total) − \(quitar) \(T(o.nombreES.varios, o.nombreEN.varios))"
        case let .mayor(n): return n.map(String.init).joined(separator: ", ")
        case let .serie(t): return t.map(String.init).joined(separator: ", ") + ", ?"
        }
    }
}
