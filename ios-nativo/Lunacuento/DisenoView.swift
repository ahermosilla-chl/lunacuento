import SwiftUI
import Contenido
import Diseno

/// Muestra del sistema de diseño: colores, tipografía y componentes (claro y noche según el sistema).
struct DisenoView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(verbatim: L("diseno.titulo"))
                    .font(.baloo(36, .negrita, relativoA: .largeTitle))
                    .foregroundStyle(Paleta.ink)

                seccion(L("diseno.colores")) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 10)], spacing: 10) {
                        ForEach(Array(Paleta.todos.enumerated()), id: \.offset) { _, par in
                            VStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(par.color)
                                    .frame(height: 46)
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Paleta.line, lineWidth: 1))
                                Text(verbatim: par.nombre)
                                    .font(.nunito(11, .semi, relativoA: .caption2))
                                    .foregroundStyle(Paleta.muted)
                                    .lineLimit(1)
                            }
                        }
                    }
                }

                seccion(L("diseno.tipografia")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(verbatim: "Baloo 2 Bold").font(.baloo(34, .negrita))
                        Text(verbatim: "Baloo 2 SemiBold").font(.baloo(26, .semi))
                        Text(verbatim: "Baloo 2 Medium · " + L("diseno.muestra")).font(.baloo(20, .medio))
                        Text(verbatim: "Nunito ExtraBold").font(.nunito(18, .extra))
                        Text(verbatim: "Nunito Bold · Nunito SemiBold").font(.nunito(17, .negrita))
                        Text(verbatim: "Nunito Regular · áéíóú ñ ¿qué? ¡hola!").font(.nunito(17, .normal))
                    }
                    .foregroundStyle(Paleta.ink)
                }

                seccion(L("diseno.botones")) {
                    HStack(spacing: 14) {
                        BotonPildora(L("diseno.boton")) {}
                        CintaPronto(L("inicio.pronto"))
                        Insignia("3–6")
                    }
                }

                ZStack(alignment: .topLeading) {
                    CieloNocturno()
                    Text(verbatim: L("app.lema"))
                        .font(.baloo(24, .semi, relativoA: .title2))
                        .foregroundStyle(Paleta.moonText)
                        .shadow(color: Paleta.night3.opacity(0.7), radius: 5, x: 0, y: 2)
                        .padding(20)
                }
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .padding(24)
            .frame(maxWidth: 720, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Paleta.bg)
    }

    private func seccion<Vista: View>(_ titulo: String, @ViewBuilder contenido: () -> Vista) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: titulo)
                .font(.nunito(14, .extra, relativoA: .footnote))
                .textCase(.uppercase)
                .foregroundStyle(Paleta.violetInk)
            contenido()
        }
    }
}
