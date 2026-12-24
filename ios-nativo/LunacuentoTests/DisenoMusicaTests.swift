import AVFoundation
import XCTest
@testable import Diseno

/// Pruebas de la música de fondo, los clics dinámicos y el confeti. Cuentan como parte de DisenoTests.
extension DisenoTests {
    // MARK: Generación (pura)

    func testMismaSemillaDaLaMismaSecuencia() {
        for s in SeccionMusical.allCases {
            let a = GeneradorMusica.compas(semilla: 42, seccion: s, indice: 3)
            let b = GeneradorMusica.compas(semilla: 42, seccion: s, indice: 3)
            XCTAssertEqual(a, b)
        }
    }

    func testSemillasDistintasDanFrasesDistintas() {
        let a = GeneradorMusica.compas(semilla: 1, seccion: .calida, indice: 0)
        let b = GeneradorMusica.compas(semilla: 99_999, seccion: .calida, indice: 0)
        XCTAssertNotEqual(a, b)
    }

    func testLaSemillaDeFraseCambiaCadaCuatroCompases() {
        let base: UInt64 = 7
        let s0 = GeneradorMusica.semillaFrase(base: base, indice: 0)
        for i in 1 ..< GeneradorMusica.compasesPorFrase {
            XCTAssertEqual(GeneradorMusica.semillaFrase(base: base, indice: i), s0)
        }
        XCTAssertNotEqual(GeneradorMusica.semillaFrase(base: base, indice: GeneradorMusica.compasesPorFrase), s0)
    }

    func testLosCompasesDeUnaFraseNoSonIguales() {
        let semilla = GeneradorMusica.semillaFrase(base: 5, indice: 0)
        let compases = (0 ..< 4).map { GeneradorMusica.compas(semilla: semilla, seccion: .calida, indice: $0) }
        XCTAssertEqual(Set(compases.map { $0.map(\.frecuencia) }.map { "\($0)" }).count, 4)
    }

    func testLasNotasSonDeLaPentatonicaYCaenDentroDelCompas() {
        for s in SeccionMusical.allCases {
            let escala = GeneradorMusica.escala(s)
            XCTAssertEqual(escala.count, 10)
            for indice in 0 ..< 12 {
                let notas = GeneradorMusica.compas(semilla: UInt64(indice) &* 31 &+ 1, seccion: s, indice: indice)
                XCTAssertFalse(notas.isEmpty)
                XCTAssertEqual(notas.first?.tiempo, 0)
                for n in notas {
                    XCTAssertTrue(escala.contains { abs($0 - n.frecuencia) < 0.001 })
                    XCTAssertGreaterThanOrEqual(n.tiempo, 0)
                    XCTAssertLessThan(n.tiempo, Double(GeneradorMusica.pulsosPorCompas))
                    XCTAssertTrue((0.1 ... 1).contains(n.ganancia))
                }
            }
        }
    }

    func testLaEscalaEsPentatonicaMayor() {
        let e = GeneradorMusica.escala(.calida)
        let raiz = GeneradorMusica.ajuste(.calida).raiz
        for (k, grado) in GeneradorMusica.pentatonica.enumerated() {
            XCTAssertEqual(e[k], raiz * 2 * pow(2, Double(grado) / 12), accuracy: 0.001)
        }
    }

    func testCadaSeccionTieneSuPropioColor() {
        let c = GeneradorMusica.ajuste(.calida)
        let j = GeneradorMusica.ajuste(.juguetona)
        let t = GeneradorMusica.ajuste(.tranquila)
        XCTAssertGreaterThan(j.tempo, c.tempo)
        XCTAssertLessThan(t.tempo, c.tempo)
        XCTAssertGreaterThan(j.densidad, c.densidad)
        XCTAssertLessThan(t.densidad, c.densidad)
    }

    func testModoDormirEsMasLentoYMasRaro() {
        for s in SeccionMusical.allCases {
            let normal = GeneradorMusica.ajuste(s)
            let dormir = GeneradorMusica.ajuste(s, dormir: true)
            XCTAssertLessThan(dormir.tempo, normal.tempo)
            XCTAssertLessThan(dormir.densidad, normal.densidad)
        }
    }

    func testElAcordeCambiaPorCompasYSeRepiteCadaCuatro() {
        let a0 = GeneradorMusica.acorde(.calida, indice: 0)
        XCTAssertEqual(a0.count, 3)
        XCTAssertNotEqual(a0, GeneradorMusica.acorde(.calida, indice: 1))
        XCTAssertEqual(a0, GeneradorMusica.acorde(.calida, indice: 4))
    }

    // MARK: Síntesis

    func testSintesisDeUnCompasEsFinitaAcotadaYDeterminista() {
        let aj = GeneradorMusica.ajuste(.juguetona)
        let notas = GeneradorMusica.compas(semilla: 3, seccion: .juguetona, indice: 0)
        let acorde = GeneradorMusica.acorde(.juguetona, indice: 0)
        let a = SintesisMusica.renderizar(notas: notas, acorde: acorde, tempo: aj.tempo, colaEntrante: [])
        let b = SintesisMusica.renderizar(notas: notas, acorde: acorde, tempo: aj.tempo, colaEntrante: [])
        XCTAssertEqual(a.muestras.count, Int(SintesisMusica.duracionCompas(tempo: aj.tempo) * SintesisMusica.tasa))
        XCTAssertEqual(a.muestras, b.muestras)
        XCTAssertTrue(a.muestras.allSatisfy { $0.isFinite && abs($0) <= 1 })
        XCTAssertGreaterThan(a.muestras.map { abs($0) }.max() ?? 0, 0.01)
        XCTAssertFalse(a.cola.isEmpty)
    }

    func testLaColaSeSumaAlCompasSiguiente() {
        let sinCola = SintesisMusica.renderizar(notas: [], acorde: [], tempo: 60, colaEntrante: [])
        let conCola = SintesisMusica.renderizar(notas: [], acorde: [], tempo: 60, colaEntrante: [Float](repeating: 0.2, count: 1000))
        XCTAssertEqual(sinCola.muestras[10], 0, accuracy: 0.0001)
        XCTAssertGreaterThan(conCola.muestras[10], 0.1)
    }

    // MARK: Volumen

    func testNivelDeMusicaBajaConDormirYConElNarrador() {
        let base = MusicaFondo.nivel(dormir: false, narrando: false)
        XCTAssertEqual(base, MusicaFondo.nivelBase)
        XCTAssertLessThan(MusicaFondo.nivel(dormir: true, narrando: false), base)
        XCTAssertLessThanOrEqual(MusicaFondo.nivel(dormir: false, narrando: true), base * 0.25)
        XCTAssertLessThan(MusicaFondo.nivel(dormir: true, narrando: true), MusicaFondo.nivel(dormir: false, narrando: true))
    }

    func testLaMusicaEstaActivadaPorDefectoYSuClaveEsPropia() {
        let guardado = MusicaFondo.defaults
        defer { MusicaFondo.defaults = guardado }
        MusicaFondo.defaults = UserDefaults(suiteName: "lc.test.musica.\(UUID().uuidString)")!
        XCTAssertEqual(MusicaFondo.claveAjuste, "lc_music")
        XCTAssertNotEqual(MusicaFondo.claveAjuste, Sonidos.claveAjuste)
        XCTAssertTrue(MusicaFondo.activada)
        MusicaFondo.activada = false
        XCTAssertFalse(MusicaFondo.activada)
    }

    // MARK: Clics dinámicos

    func testElClicBaseNoCambia() {
        XCTAssertEqual(SintesisSonidos.frecuenciaClic(paso: 0), 540, accuracy: 0.001)
        XCTAssertEqual(SintesisSonidos.muestras(.click), SintesisSonidos.muestrasClic(paso: 0))
    }

    func testLosPasosDelClicSubenEnPentatonica() {
        let f = (0 ... CurvaClic.ultimoPaso).map { SintesisSonidos.frecuenciaClic(paso: $0) }
        XCTAssertEqual(f, f.sorted())
        XCTAssertEqual(Set(f).count, f.count)
        XCTAssertEqual(SintesisSonidos.frecuenciaClic(paso: 5) / SintesisSonidos.frecuenciaClic(paso: 0), 2, accuracy: 0.001) // octava
    }

    func testClicsRapidosSuben() {
        var c = CurvaClic()
        XCTAssertEqual(c.siguiente(ahora: 0), 0)
        XCTAssertEqual(c.siguiente(ahora: 0.3), 1)
        XCTAssertEqual(c.siguiente(ahora: 0.6), 2)
    }

    func testTrasUnSegundoSinTocarVuelveALaBase() {
        var c = CurvaClic()
        _ = c.siguiente(ahora: 0)
        _ = c.siguiente(ahora: 0.2)
        _ = c.siguiente(ahora: 0.4)
        XCTAssertEqual(c.siguiente(ahora: 5), 0)
    }

    func testNuncaRepiteElMismoPasoDosVecesSeguidas() {
        var c = CurvaClic()
        var anterior = -1
        var t = 0.0
        // Mezcla de toques rápidos, medios y lentos.
        for separacion in [0.2, 0.2, 0.8, 0.8, 2.0, 2.0, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1] {
            t += separacion
            let paso = c.siguiente(ahora: t)
            XCTAssertNotEqual(paso, anterior)
            XCTAssertTrue((0 ... CurvaClic.ultimoPaso).contains(paso))
            anterior = paso
        }
    }

    func testElClicNoSePasaDelUltimoPasoAlEncadenar() {
        var c = CurvaClic()
        var t = 0.0
        for _ in 0 ..< 40 {
            t += 0.1
            XCTAssertLessThanOrEqual(c.siguiente(ahora: t), CurvaClic.ultimoPaso)
        }
    }

    // MARK: Confeti

    func testElConfetiEsDeterministaYSusPiezasCaenDentroDelAncho() {
        for i in 0 ..< 46 {
            let a = ConfetiView.semillaPieza(i)
            XCTAssertEqual(a.x, ConfetiView.semillaPieza(i).x)
            XCTAssertTrue((0 ... 1).contains(a.x))
            XCTAssertTrue((0.7 ... 1.2001).contains(a.velocidad))
        }
    }
}

/// Arranque real del motor de música en el simulador: se programan compases y el nivel no queda en 0.
extension DisenoTests {
    func testElMotorDeMusicaProgramaCompasesYSubeElNivel() {
        let anterior = MusicaFondo.defaults
        MusicaPruebas.reiniciar(suite: "musica-arranque")
        defer { MotorMusica.compartido.reiniciarParaPruebas(); MusicaFondo.defaults = anterior }
        MusicaFondo.iniciar()
        let (e, segundos) = MusicaPruebas.esperarArranque()
        let resumen = "corriendo=\(e.corriendo) buffers=\(e.buffersProgramados) nivel=\(e.nivel) reintentos=\(e.reintentos) fallo=\(e.fallo) en \(String(format: "%.2f", segundos)) s"
        print("ESTADO_MUSICA \(resumen)")
        if e.fallo { XCTAssertLessThanOrEqual(e.reintentos, MotorMusica.maxReintentos, resumen); return }
        XCTAssertNil(MusicaPruebas.faltaEnArranque(e), "Arranque incompleto tras \(MusicaPruebas.esperaArranque) s: \(resumen)")
    }
}

/// Pistas grabadas: qué suena según la sección, el modo dormir y la pista elegida.
extension DisenoTests {
    func testFuenteDeMusicaSegunAmbitoHoraNanaYEleccion() {
        let todas: (FuenteMusica) -> Bool = { _ in true }
        XCTAssertEqual(FuenteMusica.elegir(ambito: .inicio, noche: false, nana: false, hay: todas), .pista(.inicio))
        XCTAssertEqual(FuenteMusica.elegir(ambito: .lector, noche: false, nana: false, hay: todas), .pista(.cuentoDia))
        XCTAssertEqual(FuenteMusica.elegir(ambito: .lector, noche: true, nana: false, hay: todas), .pista(.cuentoNoche))
        XCTAssertEqual(FuenteMusica.elegir(ambito: .lector, noche: false, nana: false, fin: true, hay: todas), .pista(.tema),
                       "fin del cuento de día: el tema")
        XCTAssertEqual(FuenteMusica.elegir(ambito: .lector, noche: true, nana: true, fin: true, hay: todas), .pista(.nana),
                       "la nana manda")
        XCTAssertEqual(FuenteMusica.elegir(ambito: .jugar, noche: true, nana: false, hay: todas), .pista(.juguetona))
        XCTAssertEqual(FuenteMusica.elegir(ambito: .jugar, noche: false, nana: false, elegida: .bosque, hay: todas), .pista(.bosque))
        XCTAssertEqual(FuenteMusica.elegir(ambito: .jugar, noche: false, nana: false, elegida: .nana, hay: todas), .pista(.juguetona),
                       "en Jugar solo valen las pistas de Jugar")
        XCTAssertEqual(FuenteMusica.elegir(ambito: .inicio, noche: false, nana: false, elegida: .aventura, hay: todas), .pista(.inicio),
                       "la pista de Jugar no suena fuera de Jugar")
        XCTAssertEqual(FuenteMusica.elegir(ambito: .lector, noche: false, nana: false, hay: { _ in false }), .sintetica)
    }

    func testLaNocheVaDeLas19ALas659() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Santiago")!
        func hora(_ h: Int, _ m: Int = 0) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: h, minute: m))! }
        XCTAssertTrue(HoraNoche.es(hora(19), calendario: cal))
        XCTAssertTrue(HoraNoche.es(hora(23, 30), calendario: cal))
        XCTAssertTrue(HoraNoche.es(hora(6, 59), calendario: cal))
        XCTAssertFalse(HoraNoche.es(hora(7), calendario: cal))
        XCTAssertFalse(HoraNoche.es(hora(18, 59), calendario: cal))
    }

    /// Las ocho pistas están en el paquete; los bucles nuevos cumplen el largo mínimo (90 s; 150 s cuento y nana).
    func testLasPistasEstanEnElPaqueteYCumplenElLargoMinimo() throws {
        XCTAssertEqual(PistaMusica.allCases.count, 8)
        XCTAssertEqual(PistaMusica.deJugar, [.juguetona, .bosque, .aventura])
        let minimos: [PistaMusica: Double] = [.inicio: 90, .cuentoDia: 150, .cuentoNoche: 150, .nana: 150, .tema: 60]
        for p in PistaMusica.allCases {
            let url = try XCTUnwrap(MusicaFondo.url(p), p.archivo)
            XCTAssertFalse(p.nombre.es.isEmpty)
            XCTAssertFalse(p.nombre.en.isEmpty)
            XCTAssertGreaterThan(p.ganancia, 0)
            if let minimo = minimos[p] {
                let archivo = try AVAudioFile(forReading: url)
                let segundos = Double(archivo.length) / archivo.fileFormat.sampleRate
                XCTAssertGreaterThanOrEqual(segundos, minimo, p.archivo)
            }
        }
        for retirada in ["musica_cuentos", "musica_arrullo", "musica_nubes"] {
            XCTAssertNil(ArchivosSonido.urlArchivo(retirada), retirada)
        }
    }

    /// La música nunca tapa la voz: bajo el narrador queda a menos de un cuarto, y vuelve más lento de lo que baja.
    func testLaMusicaBajaSuaveBajoLaVoz() {
        XCTAssertLessThanOrEqual(MusicaFondo.factorDucking, 0.25)
        XCTAssertGreaterThanOrEqual(MusicaFondo.bajadaDucking, 0.4)
        XCTAssertGreaterThan(MusicaFondo.subidaDucking, MusicaFondo.bajadaDucking)
    }

    func testLaPistaElegidaSePersiste() {
        let anterior = MusicaFondo.defaults, sinMotor = MusicaFondo.sinMotor
        let ud = UserDefaults(suiteName: "pista-\(UUID().uuidString)")!
        MusicaFondo.defaults = ud
        MusicaFondo.sinMotor = true
        defer { MusicaFondo.defaults = anterior; MusicaFondo.sinMotor = sinMotor }
        XCTAssertNil(MusicaFondo.pistaElegida, "por defecto, automática")
        MusicaFondo.pistaElegida = .bosque
        XCTAssertEqual(ud.string(forKey: MusicaFondo.clavePista), "bosque")
        XCTAssertEqual(MusicaFondo.pistaElegida, .bosque)
        MusicaFondo.pistaElegida = nil
        XCTAssertNil(MusicaFondo.pistaElegida)
    }
}
