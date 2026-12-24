import Compras
import Contenido
import Diseno
import Dormir
import SwiftUI

/// Ajustes para adultos (se llega tras el portón): sonido y músicas, la nana del modo dormir, sonidos para
/// dormir, Mi biblioteca, la compra y borrar progreso. Ya no se pregunta el nombre del niño.
struct AjustesView: View {
    @AppStorage(Sonidos.claveAjuste) private var sonido = true
    @AppStorage(MusicaFondo.claveAjuste) private var musica = true
    @AppStorage("lc_music_track") private var pistaJugar = PistaMusica.juguetona.rawValue
    @AppStorage(AjustesDormir.claveNana) private var nana = AjustesDormir.nanaPorDefecto
    @State private var confirmarBorrar = false
    @State private var borrado = false
    @State private var compra = false
    @State private var dormirAbierto = false
    @State private var bibliotecaAbierta = false
    @ObservedObject private var acceso = EstadoAcceso.compartido
    @Environment(\.dismiss) private var cerrar

    private let ingles = Idioma.actual == .en

    var body: some View {
        NavigationStack {
            Form {
                Section(L("ajustes.musica")) {
                    Toggle(isOn: $sonido) {
                        Label(L("ajustes.sonido"), systemImage: sonido ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    }
                    Toggle(isOn: $musica) {
                        Label(L("ajustes.musica"), systemImage: musica ? "music.note" : "music.note.slash")
                    }
                    .onChange(of: musica) { _, _ in MusicaFondo.sincronizar() }
                    Picker(selection: $pistaJugar) {
                        ForEach(PistaMusica.deJugar) { p in
                            Text(verbatim: ingles ? p.nombre.en : p.nombre.es).tag(p.rawValue)
                        }
                    } label: {
                        Label(L("ajustes.musicaJugar"), systemImage: "puzzlepiece.extension.fill")
                    }
                    .onChange(of: pistaJugar) { _, nueva in
                        guard let p = PistaMusica(rawValue: nueva) else { return }
                        MusicaFondo.pistaElegida = p
                        MusicaFondo.previsualizar(p) // suena unos segundos para oírla
                    }
                }
                .tint(Paleta.violet)
                Section {
                    Picker(selection: $nana) {
                        ForEach(AjustesDormir.opcionesNana, id: \.self) { m in
                            Text(verbatim: L("ajustes.nanaMin").replacingOccurrences(of: "{m}", with: "\(m)")).tag(m)
                        }
                    } label: {
                        Label(L("ajustes.nana"), systemImage: "moon.zzz.fill")
                    }
                    Button { dormirAbierto = true } label: {
                        Label(L("ajustes.sonidosDormir"), systemImage: "cloud.rain.fill")
                    }
                } header: {
                    Text(verbatim: L("ajustes.dormir"))
                } footer: {
                    Text(verbatim: L("ajustes.dormirNota"))
                }
                Section {
                    Button { bibliotecaAbierta = true } label: {
                        Label(L("ajustes.biblioteca"), systemImage: "books.vertical.fill")
                    }
                    Button { compra = true } label: {
                        Label(acceso.completo ? L("compra.yaTienes") : L("compra.titulo"),
                              systemImage: acceso.completo ? "checkmark.seal.fill" : "lock.open.fill")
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
        .fullScreenCover(isPresented: $dormirAbierto) { DormirView { dormirAbierto = false } }
        .fullScreenCover(isPresented: $bibliotecaAbierta) { MiBibliotecaView { bibliotecaAbierta = false } }
    }
}
