import Compras
import Contenido
import Diseno
import SwiftUI

/// Ajustes para adultos (se llega tras el portón): nombre del niño o la niña, sonido y borrar progreso.
struct AjustesView: View {
    @AppStorage("nombre") private var nombre = ""
    @AppStorage(Sonidos.claveAjuste) private var sonido = true
    @State private var confirmarBorrar = false
    @State private var borrado = false
    @State private var compra = false
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        NavigationStack {
            Form {
                Section(L("inicio.nombreEtiqueta")) {
                    TextField(L("inicio.nombre"), text: $nombre)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                }
                Section {
                    Toggle(isOn: $sonido) {
                        Label(L("ajustes.sonido"), systemImage: sonido ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    }
                    .tint(Paleta.violet)
                }
                Section {
                    Button { compra = true } label: {
                        Label(acceso.completo ? L("compra.yaTienes") : L("compra.titulo"),
                              systemImage: acceso.completo ? "checkmark.seal.fill" : "moon.stars.fill")
                    }
                }
                Section {
                    Button(role: .destructive) {
                        confirmarBorrar = true
                    } label: {
                        Label(L("ajustes.borrar"), systemImage: "trash")
                    }
                } footer: {
                    Text(verbatim: borrado ? L("ajustes.borrado") : L("ajustes.borrarNota"))
                }
                Section {
                    Text(verbatim: L("library.privacy"))
                        .font(.nunito(15, .semi, relativoA: .footnote))
                        .foregroundStyle(Paleta.muted)
                }
            }
            .navigationTitle(L("ajustes.titulo"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("mobile.done")) { cerrar() }
                }
            }
            .confirmationDialog(L("ajustes.borrarPregunta"), isPresented: $confirmarBorrar, titleVisibility: .visible) {
                Button(L("ajustes.borrar"), role: .destructive) {
                    AlmacenProgreso().borrarProgresoDeLaApp()
                    borrado = true
                }
                Button(L("gate.cancel"), role: .cancel) {}
            } message: {
                Text(verbatim: L("ajustes.borrarNota"))
            }
        }
        .tint(Paleta.violetInk)
        .sheet(isPresented: $compra) { CompraView() }
    }
}
