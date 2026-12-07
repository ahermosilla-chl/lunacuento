import SwiftUI
import Contenido
import Diseno

/// Inicio: hero con la ilustración (~300 pt, anclado a la izquierda), saludo, "Sigue leyendo" y fila de portadas.
struct InicioView: View {
    @Binding var pestana: Int
    let nombre: String
    @AppStorage("nombre") private var nombreGuardado = ""

    @Environment(\.horizontalSizeClass) private var claseAncho
    @State private var ruta: [String] = []
    @State private var editando = false
    @State private var borrador = ""
    @State private var aviso: String?
    @Namespace private var espacio

    private let catalogo = Biblioteca.catalogo
    private let idioma = Idioma.actual

    private var alturaHero: CGFloat { claseAncho == .regular ? 380 : 300 }
    private var ultimo: (cuento: Cuento, pagina: Int)? {
        guard let u = AlmacenProgreso().ultimo(), let c = Biblioteca.cuento(id: u.cuentoId) else { return nil }
        return (c, u.pagina)
    }

    var body: some View {
        NavigationStack(path: $ruta) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    hero
                    VStack(alignment: .leading, spacing: 20) {
                        encabezadoFila
                        filaPortadas
                    }
                    .padding(.top, ultimo == nil ? 28 : 76)
                    .padding(.bottom, 32)
                }
            }
            .background(Paleta.bg)
            .ignoresSafeArea(edges: .top)
            .scrollBounceBehavior(.basedOnSize)
            .toolbar(.hidden, for: .navigationBar)
            .destinoLector(nombre: nombre, espacio: espacio)
        }
        .avisoCorto($aviso)
        .alert(L("inicio.nombreEtiqueta"), isPresented: $editando) {
            TextField(L("inicio.nombre"), text: $borrador)
            Button(L("mobile.done")) {
                nombreGuardado = borrador.trimmingCharacters(in: .whitespaces)
            }
            Button(L("gate.cancel"), role: .cancel) {}
        }
    }

    // MARK: Hero

    private var hero: some View {
        ZStack(alignment: .topLeading) {
            CieloNocturno(enfoqueX: 0)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(verbatim: L("app.nombre"))
                        .font(.baloo(30, .negrita, relativoA: .title))
                        .foregroundStyle(Paleta.moonText)
                        .shadow(color: Paleta.night3.opacity(0.8), radius: 6, x: 0, y: 2)
                    Spacer()
                    Button {
                        borrador = nombreGuardado
                        editando = true
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Paleta.sunInk)
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(Paleta.sun))
                    }
                    .buttonStyle(PulsarEscala())
                    .accessibilityLabel(L("mobile.change"))
                }
                Spacer(minLength: 0)
                Text(verbatim: personalizar(L("inicio.hola"), nombre: nombre))
                    .font(.baloo(40, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.moonText)
                    .shadow(color: Paleta.night3.opacity(0.9), radius: 8, x: 0, y: 2)
                Text(verbatim: L("inicio.horaCuento"))
                    .font(.nunito(19, .negrita, relativoA: .body))
                    .foregroundStyle(Paleta.moonText)
                    .shadow(color: Paleta.night3.opacity(0.9), radius: 6, x: 0, y: 2)
                    .padding(.bottom, ultimo == nil ? 18 : 60)
            }
            .padding(.horizontal, 20)
            .padding(.top, 62)
        }
        .frame(height: alturaHero)
        .clipped()
        .overlay(alignment: .bottom) {
            if let u = ultimo {
                tarjetaSigueLeyendo(u.cuento, pagina: u.pagina)
                    .padding(.horizontal, 16)
                    .offset(y: 52)
            }
        }
    }

    private func tarjetaSigueLeyendo(_ cuento: Cuento, pagina: Int) -> some View {
        let total = cuento.paginas.count
        return Button {
            ruta.append(cuento.id)
        } label: {
            HStack(spacing: 14) {
                if let portada = Ilustraciones.imagen(cuento.portada) {
                    Image(uiImage: portada)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 52, height: 78)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: L("continue.title"))
                        .font(.nunito(13, .extra, relativoA: .caption))
                        .textCase(.uppercase)
                        .foregroundStyle(Paleta.violetInk)
                    Text(verbatim: cuento.titulo[idioma])
                        .font(.baloo(20, .semi, relativoA: .headline))
                        .foregroundStyle(Paleta.ink)
                        .lineLimit(1)
                    ZStack(alignment: .leading) {
                        Capsule().fill(Paleta.violetSoft)
                        Capsule().fill(Paleta.violet)
                            .frame(width: 160 * CGFloat(pagina + 1) / CGFloat(total))
                    }
                    .frame(width: 160, height: 8)
                    .accessibilityHidden(true)
                }
                Spacer(minLength: 0)
                Image(systemName: "play.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Paleta.violet))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Paleta.surface))
            .shadow(color: Paleta.ink.opacity(0.18), radius: 14, x: 0, y: 8)
        }
        .buttonStyle(PulsarEscala())
        .accessibilityLabel(
            L("continue.title") + ": " + cuento.titulo[idioma] + ". "
                + L("continue.page").replacingOccurrences(of: "{a}", with: String(pagina + 1)).replacingOccurrences(of: "{b}", with: String(total))
        )
    }

    // MARK: Fila de portadas

    private var encabezadoFila: some View {
        HStack {
            Text(verbatim: L("inicio.elige"))
                .font(.baloo(28, .negrita, relativoA: .title))
                .foregroundStyle(Paleta.ink)
            Spacer()
            Button {
                pestana = 1
            } label: {
                Text(verbatim: L("mobile.all"))
                    .font(.nunito(17, .extra, relativoA: .callout))
                    .foregroundStyle(Paleta.violetInk)
                    .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 20)
    }

    private var filaPortadas: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 16) {
                ForEach(catalogo.cuentos) { cuento in
                    Button {
                        if cuento.premium {
                            aviso = L("cuento.bloqueadoAviso")
                        } else {
                            ruta.append(cuento.id)
                        }
                    } label: {
                        LibroPortada(imagen: cuento.portada, ancho: 132, premium: cuento.premium)
                            .matchedTransitionSource(id: cuento.id, in: espacio)
                    }
                    .buttonStyle(LevantarLibro())
                    .accessibilityLabel(cuento.titulo[idioma] + (cuento.premium ? ". " + L("cuento.premium") : ""))
                }
                ForEach(catalogo.pronto) { libro in
                    LibroPortada(imagen: libro.portada, ancho: 132, pronto: true)
                        .accessibilityLabel(libro.titulo[idioma] + ". " + L("inicio.pronto"))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 14)
        }
        .background(alignment: .bottom) {
            Rectangle().fill(Paleta.wood).frame(height: 16)
                .overlay(alignment: .top) { Rectangle().fill(Paleta.woodEdge).frame(height: 4) }
        }
    }
}
