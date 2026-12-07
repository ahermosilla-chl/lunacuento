import SwiftUI
import Contenido
import Diseno

struct InicioView: View {
    var abrirPrimerCuento = false

    @AppStorage("nombre") private var nombreGuardado = ""
    @State private var ruta: [String] = []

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
        ZStack(alignment: .bottomLeading) {
            CieloNocturno()
            VStack(alignment: .leading, spacing: 10) {
                Spacer(minLength: 90)
                Text(verbatim: L("app.nombre"))
                    .font(.baloo(46, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                Text(verbatim: personalizar(L("inicio.hola"), nombre: nombre))
                    .font(.baloo(26, .semi, relativoA: .title2))
                    .foregroundStyle(Paleta.sun)
                TextField("", text: $nombreGuardado, prompt: Text(verbatim: L("inicio.nombre")).foregroundStyle(Paleta.moonMuted))
                    .accessibilityLabel(L("inicio.nombreEtiqueta"))
                    .font(.nunito(17, .semi, relativoA: .body))
                    .foregroundStyle(Paleta.moonText)
                    .tint(Paleta.sun)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 52)
                    .background(Capsule().fill(Paleta.night3.opacity(0.7)))
                    .overlay(Capsule().strokeBorder(Paleta.nightLine, lineWidth: 1.5))
                    .frame(maxWidth: 420)
                    .padding(.top, 6)
                    .padding(.bottom, 56)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 400)
    }

    private var estante: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(verbatim: L("inicio.elige"))
                .font(.baloo(30, .negrita, relativoA: .title))
                .foregroundStyle(Paleta.ink)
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
