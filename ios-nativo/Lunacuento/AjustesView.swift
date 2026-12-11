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
    #if DEBUG
    @AppStorage(Tienda.claveSimular10) private var simular10 = false
    #endif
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
                #if DEBUG
                Section {
                    Toggle(isOn: $simular10) { Text(verbatim: "Simular comprador de la 1.0") }
                        .tint(Paleta.violet)
                        .onChange(of: simular10) { _, _ in Task { await Tienda.compartida.actualizar() } }
                } header: {
                    Text(verbatim: "Solo DEBUG")
                } footer: {
                    Text(verbatim: "En sandbox y TestFlight originalAppVersion vale \"1.0\": este interruptor simula a quien compró la 1.0 (build < \(CompradorAnterior.primerBuildGratis)).")
                }
                #endif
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
