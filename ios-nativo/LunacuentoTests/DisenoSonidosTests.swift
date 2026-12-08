import XCTest
import AVFoundation
import UIKit
@testable import Diseno

/// Pruebas del motor de sonido (síntesis y ajuste). Cuentan como parte de DisenoTests.
extension DisenoTests {
    func testTodosLosSonidosTienenMuestrasValidas() {
        for s in Sonido.allCases {
            let m = SintesisSonidos.muestras(s)
            XCTAssertGreaterThan(m.count, 1000, "\(s) está vacío")
            XCTAssertTrue(m.allSatisfy { $0.isFinite && abs($0) <= 1 }, "\(s) pasa de ±1 o tiene valores no válidos")
            XCTAssertGreaterThan(m.map { abs($0) }.max() ?? 0, 0.005, "\(s) suena demasiado bajo o es silencio")
            XCTAssertLessThan(m.map { abs($0) }.max() ?? 1, 0.9, "\(s) debe ser suave")
        }
    }

    func testLaSintesisEsDeterminista() {
        for s in [Sonido.page, .open, .whoosh] {
            XCTAssertEqual(SintesisSonidos.muestras(s), SintesisSonidos.muestras(s))
        }
    }

    func testDuracionesRazonables() {
        func seg(_ s: Sonido) -> Double { Double(SintesisSonidos.muestras(s).count) / SintesisSonidos.tasa }
        XCTAssertLessThan(seg(.click), 0.3)
        XCTAssertGreaterThan(seg(.open), 1.5)
        XCTAssertGreaterThan(seg(.celebrate), 1.5)
        XCTAssertLessThan(seg(.magia), 2)
    }

    private func conAjusteAislado(_ cuerpo: () -> Void) {
        let nombre = "SonidosTests.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: nombre)!
        let anterior = Sonidos.defaults, sinMotor = Sonidos.sinMotor
        Sonidos.defaults = ud
        Sonidos.sinMotor = true
        cuerpo()
        Sonidos.defaults = anterior
        Sonidos.sinMotor = sinMotor
        ud.removePersistentDomain(forName: nombre)
    }

    func testElSonidoEstaActivadoPorDefectoYElAjusteSePersiste() {
        conAjusteAislado {
            XCTAssertTrue(Sonidos.activado, "por defecto suena")
            Sonidos.activado = false
            XCTAssertFalse(Sonidos.activado)
            XCTAssertEqual(Sonidos.defaults.object(forKey: "lc_sound") as? Bool, false, "se guarda en lc_sound")
            Sonidos.activado = true
            XCTAssertTrue(Sonidos.activado)
        }
    }

    func testReproducirConSonidoApagadoNoHaceNada() {
        conAjusteAislado {
            Sonidos.activado = false
            let antes = Sonidos.reproducciones
            for s in Sonido.allCases { Sonidos.reproducir(s); Sonidos.tocar(s) }
            XCTAssertEqual(Sonidos.reproducciones, antes)
            Sonidos.activado = true
            Sonidos.reproducir(.magia)
            XCTAssertEqual(Sonidos.reproducciones, antes + 1)
        }
    }

    func testLaRafagaLanzaEntreSeisYDiezEstrellas() {
        for d in 0 ..< 40 {
            let n = RafagaEstrellas.cantidad(d)
            XCTAssertTrue((6 ... 10).contains(n))
        }
    }

    // MARK: Sesión de audio

    private final class SesionFalsa: SesionAudio {
        var categoriaActual: AVAudioSession.Category
        var llamadas: [String] = []
        init(_ categoria: AVAudioSession.Category) { categoriaActual = categoria }
        func usarAmbient() throws { llamadas.append("ambient"); categoriaActual = .ambient }
        func usarPlayback() throws { llamadas.append("playback"); categoriaActual = .playback }
        func activar() throws { llamadas.append("activar") }
        func desactivarAvisandoAOtros() throws { llamadas.append("desactivar") }
    }

    func testPrepararNoCambiaLaCategoriaSiYaEsPlayback() throws {
        let sesion = SesionFalsa(.playback)
        try PreparacionSesion.preparar(sesion)
        XCTAssertEqual(sesion.categoriaActual, .playback)
        XCTAssertEqual(sesion.llamadas, ["activar"], "solo activa, sin tocar la categoría")
    }

    func testPrepararUsaPlaybackSiNoLoEs() throws {
        let sesion = SesionFalsa(.ambient)
        try PreparacionSesion.preparar(sesion)
        XCTAssertEqual(sesion.categoriaActual, .playback)
        XCTAssertEqual(sesion.llamadas, ["playback", "activar"])
    }

    func testRestaurarVuelveAAmbientSoloDesdePlayback() {
        let narrando = SesionFalsa(.playback)
        XCTAssertTrue(PreparacionSesion.restaurarAmbiente(narrando))
        XCTAssertEqual(narrando.categoriaActual, .ambient)
        XCTAssertEqual(narrando.llamadas, ["desactivar", "ambient"])

        let ambiente = SesionFalsa(.ambient)
        XCTAssertFalse(PreparacionSesion.restaurarAmbiente(ambiente))
        XCTAssertTrue(ambiente.llamadas.isEmpty, "no toca la sesión si ya está en ambient")
    }
}

/// Sonidos grabados opcionales: sin archivo se usa la síntesis.
extension DisenoTests {
    func testSinArchivoGrabadoSeUsaLaSintesis() {
        let sinArchivos = Bundle(for: DisenoTests.self)
        for s in Sonido.allCases {
            XCTAssertNil(ArchivosSonido.url(s, bundle: sinArchivos))
            XCTAssertEqual(ArchivosSonido.muestras(s, bundle: sinArchivos), SintesisSonidos.muestras(s))
        }
    }

    func testLaCarpetaDeSonidosDelModuloCompilaVaciaYCaeALaSintesis() {
        // Hoy la carpeta no trae .m4a: todos caen a la síntesis.
        for s in Sonido.allCases where ArchivosSonido.url(s) == nil {
            XCTAssertEqual(ArchivosSonido.muestras(s), SintesisSonidos.muestras(s))
        }
    }
}

/// Bucle de lápiz y portada de respaldo.
extension DisenoTests {
    func testCurvaLapizQuietoSilencioYRapidoMasFuerte() {
        XCTAssertEqual(CurvaLapiz.volumen(velocidad: 0), 0)
        XCTAssertEqual(CurvaLapiz.volumen(velocidad: CurvaLapiz.umbral), 0)
        let lento = CurvaLapiz.volumen(velocidad: 200), rapido = CurvaLapiz.volumen(velocidad: 1000)
        XCTAssertGreaterThan(lento, 0)
        XCTAssertGreaterThan(rapido, lento)
        XCTAssertEqual(CurvaLapiz.volumen(velocidad: 10_000), CurvaLapiz.maximo)
        XCTAssertEqual(CurvaLapiz.rampa, 0.08, accuracy: 0.001)
        XCTAssertEqual(CurvaLapiz.salida, 0.1, accuracy: 0.001)
    }

    func testArchivosDeLapizExisten() {
        XCTAssertNotNil(ArchivosSonido.urlArchivo("lapiz_trazo_1"))
        XCTAssertNotNil(ArchivosSonido.urlArchivo("lapiz_trazo_2"))
    }

    func testIconoDeRespaldoSegunTema() {
        XCTAssertEqual(PortadaRespaldo.icono(temas: ["brave"]), "cross.case.fill")
        XCTAssertEqual(PortadaRespaldo.icono(temas: ["x", "sleep"]), "moon.zzz.fill")
        XCTAssertEqual(PortadaRespaldo.icono(temas: []), "book.closed.fill")
        for tema in ["dark", "share", "sleep", "school", "sibling", "brave", "feelings", "friend", "habits"] {
            XCTAssertNotNil(UIImage(systemName: PortadaRespaldo.icono(temas: [tema])), tema)
        }
    }
}
