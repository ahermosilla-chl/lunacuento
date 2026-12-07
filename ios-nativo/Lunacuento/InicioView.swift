import SwiftUI
import Contenido
import Diseno

struct InicioView: View {
    var abrirPrimerCuento = false

    @AppStorage("nombre") private var nombreGuardado = ""
    @State private var ruta: [String] = []
    @Environment(\.horizontalSizeClass) private var claseAncho

    private var anchoRegular: Bool { claseAncho == .regular }

    private let catalogo = Biblioteca.catalogo
    private let idioma = Idioma.actual

    private var nombre: String {
        nombreGuardado.isEmpty ? catalogo.nombrePorDefecto[idioma] : nombreGuardado
    }

    var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(spacing: 0) {
                    cabecera
                    estante
                }
            }
            .background(Paleta.bg)
            .ignoresSafeArea(edges: .top)
            .scrollBounceBehavior(.basedOnSize)
            .navigationDestination(for: String.self) { id in
                if let cuento = Biblioteca.cuento(id: id) {
                    CuentoVistaPreviaView(cuento: cuento, nombre: nombre)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            if abrirPrimerCuento, ruta.isEmpty, let primero = catalogo.cuentos.first {
                ruta = [primero.id]
            }
        }
    }

    private var cabecera: some View {
        ZStack(alignment: .topLeading) {
            CieloNocturno()
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: L("app.nombre"))
                    .font(.baloo(46, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                    .shadow(color: Paleta.night3.opacity(0.7), radius: 6, x: 0, y: 2)
                Text(verbatim: personalizar(L("inicio.hola"), nombre: nombre))
                    .font(.baloo(26, .semi, relativoA: .title2))
                    .foregroundStyle(Paleta.sun)
                    .shadow(color: Paleta.night3.opacity(0.7), radius: 6, x: 0, y: 2)
            }
            .padding(.horizontal, 24)
            .padding(.top, 64)
        }
        .frame(height: anchoRegular ? 560 : 440)
        .clipped()
    }

    private var campoNombre: some View {
        TextField("", text: $nombreGuardado, prompt: Text(verbatim: L("inicio.nombre")).foregroundStyle(Paleta.muted))
            .accessibilityLabel(L("inicio.nombreEtiqueta"))
            .font(.nunito(17, .semi, relativoA: .body))
            .foregroundStyle(Paleta.ink)
            .tint(Paleta.violetInk)
            .padding(.horizontal, 18)
            .frame(minHeight: 52)
            .background(Capsule().fill(Paleta.surface))
            .overlay(Capsule().strokeBorder(Paleta.line, lineWidth: 1.5))
            .frame(maxWidth: 420)
    }

    private var estante: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(verbatim: L("inicio.elige"))
                .font(.baloo(30, .negrita, relativoA: .title))
                .foregroundStyle(Paleta.ink)
            campoNombre
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 20, alignment: .top)], spacing: 24) {
                ForEach(catalogo.cuentos) { cuento in
                    Button {
                        ruta.append(cuento.id)
                    } label: {
                        PortadaTarjeta(
                            imagen: cuento.portada,
                            titulo: cuento.titulo[idioma],
                            edad: cuento.edad,
                            pronto: false,
                            premium: cuento.premium
                        )
                    }
                    .buttonStyle(PulsarEscala())
                }
                ForEach(catalogo.pronto) { libro in
                    PortadaTarjeta(
                        imagen: libro.portada,
                        titulo: libro.titulo[idioma],
                        edad: libro.edad,
                        pronto: true,
                        premium: false
                    )
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 28)
        .padding(.bottom, 48)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                .fill(Paleta.bg)
                .offset(y: 0)
        )
        .offset(y: -28)
        .padding(.bottom, -28)
    }
}
