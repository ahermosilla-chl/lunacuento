import Contenido
import Diseno
import SwiftUI
import UIKit

/// Mis dibujos: miniaturas, ver en grande, borrar con confirmación y compartir tras el portón.
struct GaleriaDibujosView: View {
    let galeria: GaleriaDibujos
    @State private var dibujos: [DibujoGuardado] = []
    @State private var abierto: DibujoGuardado?
    @Environment(\.horizontalSizeClass) private var claseAncho

    var body: some View {
        ScrollView {
            if dibujos.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "paintpalette.fill")
                        .font(.system(size: 48, weight: .bold))
                        .foregroundStyle(Paleta.violetInk)
                        .accessibilityHidden(true)
                    Text(verbatim: T("Aún no hay dibujos", "No drawings yet"))
                        .font(.baloo(24, .semi, relativoA: .title2))
                        .foregroundStyle(Paleta.ink)
                    Text(verbatim: T("Pinta uno y toca ¡Listo!", "Paint one and tap Done!"))
                        .font(.nunito(16, .semi))
                        .foregroundStyle(Paleta.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 80)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: claseAncho == .regular ? 220 : 150), spacing: 14)], spacing: 14) {
                    ForEach(dibujos) { d in
                        Button { abierto = d } label: {
                            Group {
                                if let ui = UIImage(contentsOfFile: d.miniatura.path) {
                                    Image(uiImage: ui).resizable().scaledToFit()
                                } else {
                                    Color.white.aspectRatio(4 / 3, contentMode: .fit)
                                }
                            }
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .shadow(color: Paleta.ink.opacity(0.10), radius: 8, x: 0, y: 4)
                        }
                        .buttonStyle(PulsarEscala())
                        .accessibilityLabel(T("Dibujo", "Drawing"))
                    }
                }
                .padding(20)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Paleta.bg.ignoresSafeArea())
        .navigationTitle(T("Mis dibujos", "My drawings"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: cargar)
        .sheet(item: $abierto, onDismiss: cargar) { d in
            DetalleDibujoView(dibujo: d, galeria: galeria)
        }
    }

    private func cargar() { dibujos = galeria.listar() }
}

struct DetalleDibujoView: View {
    let dibujo: DibujoGuardado
    let galeria: GaleriaDibujos
    @Environment(\.dismiss) private var cerrar
    @State private var confirmarBorrar = false
    @State private var porton = false
    @State private var compartir = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                if let ui = UIImage(contentsOfFile: dibujo.png.path) {
                    Image(uiImage: ui).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: Paleta.ink.opacity(0.12), radius: 10, x: 0, y: 6)
                        .accessibilityLabel(T("Mi dibujo", "My drawing"))
                }
                HStack(spacing: 14) {
                    Button {
                        Sonidos.tocar(.click)
                        confirmarBorrar = true
                    } label: {
                        Label(T("Borrar", "Delete"), systemImage: "trash.fill")
                            .font(.nunito(17, .negrita))
                            .foregroundStyle(Paleta.ink)
                            .padding(.horizontal, 20)
                            .frame(minHeight: 52)
                            .background(Capsule().fill(Paleta.surface))
                            .overlay(Capsule().stroke(Paleta.line, lineWidth: 1))
                    }
                    Button {
                        Sonidos.tocar(.click)
                        porton = true
                    } label: {
                        Label(T("Compartir", "Share"), systemImage: "square.and.arrow.up")
                            .font(.nunito(17, .negrita))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .frame(minHeight: 52)
                            .background(Capsule().fill(Paleta.violet))
                    }
                    .accessibilityHint(T("Solo para adultos", "For grown-ups"))
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Paleta.bg.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(T("Cerrar", "Close")) { cerrar() }
                }
            }
            .confirmationDialog(T("¿Borrar este dibujo?", "Delete this drawing?"), isPresented: $confirmarBorrar, titleVisibility: .visible) {
                Button(T("Borrar", "Delete"), role: .destructive) {
                    try? galeria.borrar(dibujo)
                    cerrar()
                }
                Button(T("Cancelar", "Cancel"), role: .cancel) {}
            }
            .sheet(isPresented: $porton) {
                PortonAdultos(ingles: Idioma.actual == .en) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { compartir = true }
                }
            }
            .sheet(isPresented: $compartir) {
                HojaCompartir(elementos: [dibujo.png])
            }
        }
    }
}

/// Hoja de compartir del sistema (exportar PNG). Solo se abre tras el portón para adultos.
struct HojaCompartir: UIViewControllerRepresentable {
    let elementos: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: elementos, applicationActivities: nil)
    }

    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
