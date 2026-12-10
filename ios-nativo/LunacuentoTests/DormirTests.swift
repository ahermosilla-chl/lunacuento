import XCTest
@testable import Dormir

/// Sonidos para dormir: síntesis determinista, bucles sin costura y nivel seguro.
/// Casi todas usan bucles cortos a 22 050 Hz para que corran rápido en Debug; una prueba usa el largo real.
final class DormirTests: XCTestCase {
    private let tasaCorta: Double = 22_050
    private let duracionCorta: Double = 4
    /// −3 dBFS.
    private let tope: Float = 0.708

    private func corto(_ s: SonidoDormir, semilla: UInt64 = 1) -> [Float] {
        SintesisDormir.bucle(s, duracion: duracionCorta, tasa: tasaCorta, semilla: semilla)
    }

    private func rms(_ x: ArraySlice<Float>) -> Float {
        guard !x.isEmpty else { return 0 }
        return (x.reduce(0) { $0 + $1 * $1 } / Float(x.count)).squareRoot()
    }

    func testHayCincoSonidosConBuclesDe20a30Segundos() {
        XCTAssertEqual(SonidoDormir.allCases, [.lluvia, .grillos, .mar, .ruidoBlanco, .cajaMusica])
        for s in SonidoDormir.allCases {
            XCTAssertGreaterThanOrEqual(s.duracionBucle, 20, s.rawValue)
            XCTAssertLessThanOrEqual(s.duracionBucle, 30, s.rawValue)
        }
    }

    func testSinNaNYPicoBajoMenos3dBFS() {
        for s in SonidoDormir.allCases {
            let x = corto(s)
            XCTAssertEqual(x.count, Int(duracionCorta * tasaCorta), s.rawValue)
            XCTAssertTrue(x.allSatisfy(\.isFinite), "\(s.rawValue): hay NaN o infinito")
            let pico = x.reduce(0) { max($0, abs($1)) }
            XCTAssertLessThanOrEqual(pico, tope, "\(s.rawValue): pico \(pico) sobre −3 dBFS")
            XCTAssertGreaterThan(pico, 0.3, "\(s.rawValue): casi en silencio (pico \(pico))")
        }
    }

    func testNivelMedioDentroDeRango() {
        for s in SonidoDormir.allCases {
            let r = rms(corto(s)[...])
            XCTAssertGreaterThan(r, 0.02, "\(s.rawValue): RMS \(r) demasiado bajo")
            XCTAssertLessThan(r, 0.35, "\(s.rawValue): RMS \(r) demasiado alto")
        }
    }

    /// El salto entre el último y el primer sample no es mayor que los saltos normales de la señal.
    func testLaCosturaDelBucleNoSalta() {
        for s in SonidoDormir.allCases {
            let x = corto(s)
            var saltos = (1 ..< x.count).map { abs(x[$0] - x[$0 - 1]) }
            saltos.sort()
            let p999 = saltos[Int(Double(saltos.count - 1) * 0.999)]
            let costura = abs(x[0] - x[x.count - 1])
            XCTAssertLessThanOrEqual(costura, p999, "\(s.rawValue): costura \(costura) > p99,9 \(p999)")
        }
    }

    /// En los sonidos continuos, el volumen al final y al inicio del bucle es parecido (sin bache).
    func testLosRuidosNoBajanEnLaCostura() {
        let un = Int(tasaCorta)
        for s in [SonidoDormir.lluvia, .ruidoBlanco] {
            let x = corto(s)
            let final = rms(x[(x.count - un)...]), inicio = rms(x[..<un])
            let razon = inicio / final
            XCTAssertGreaterThan(razon, 0.7, "\(s.rawValue): \(razon)")
            XCTAssertLessThan(razon, 1.4, "\(s.rawValue): \(razon)")
        }
    }

    func testLaMismaSemillaDaLasMismasMuestras() {
        for s in SonidoDormir.allCases {
            XCTAssertEqual(corto(s, semilla: 7), corto(s, semilla: 7), s.rawValue)
        }
        for s in [SonidoDormir.lluvia, .grillos, .mar, .ruidoBlanco] {
            XCTAssertNotEqual(corto(s, semilla: 7), corto(s, semilla: 8), "\(s.rawValue): la semilla no cambia nada")
        }
    }

    /// El mar sube y baja en olas: la envolvente lenta varía mucho más que la de un ruido parejo.
    func testElMarTieneOlas() {
        let x = SintesisDormir.bucle(.mar, duracion: 20, tasa: 8_000)
        let ventana = 4_000 // 0,5 s
        let niveles = stride(from: 0, to: x.count - ventana, by: ventana).map { rms(x[$0 ..< $0 + ventana]) }
        let mayor = niveles.max() ?? 0, menor = niveles.min() ?? 0
        XCTAssertGreaterThan(mayor / max(menor, 1e-6), 3, "las olas no se notan (\(menor)…\(mayor))")
    }

    /// Largo real: cada bucle mide lo que dice `duracionBucle` y respeta el tope.
    func testBuclesReales() {
        for s in SonidoDormir.allCases {
            let x = SintesisDormir.bucle(s)
            XCTAssertEqual(x.count, Int(s.duracionBucle * SintesisDormir.tasa), s.rawValue)
            XCTAssertLessThanOrEqual(x.reduce(0) { max($0, abs($1)) }, tope, s.rawValue)
        }
    }
}
