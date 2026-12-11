// swift-tools-version: 6.0
import PackageDescription

// Módulos de Lunacuento. Modo de lenguaje Swift 5 para mantener el código simple.
let package = Package(
    name: "Modulos",
    defaultLocalization: "es",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "Diseno", targets: ["Diseno"]),
        .library(name: "Contenido", targets: ["Contenido"]),
        .library(name: "Lector", targets: ["Lector"]),
        .library(name: "Puzzle", targets: ["Puzzle"]),
        .library(name: "Dibujo", targets: ["Dibujo"]),
        .library(name: "Juegos", targets: ["Juegos"]),
        .library(name: "Dormir", targets: ["Dormir"]),
        .library(name: "Compras", targets: ["Compras"]),
    ],
    targets: [
        .target(name: "Diseno", resources: [.copy("Fuentes"), .copy("Imagenes"), .copy("Resources/Sonidos")]),
        .target(name: "Contenido", resources: [
            .copy("Ilustraciones"),
            .copy("cuentos.json"),
            .copy("Narracion"),
            .process("Localizable.xcstrings"),
        ]),
        .target(name: "Lector", dependencies: ["Diseno", "Contenido"]),
        .target(name: "Puzzle", dependencies: ["Diseno", "Contenido", "Juegos"]),
        .target(name: "Dibujo", dependencies: ["Diseno", "Contenido", "Juegos"], resources: [.process("Resources")]),
        .target(name: "Juegos", dependencies: ["Diseno", "Contenido"], resources: [.copy("Resources/Voz"), .copy("Resources/comprension.json")]),
        .target(name: "Dormir", dependencies: ["Diseno", "Contenido"]),
        .target(name: "Compras", dependencies: ["Diseno", "Contenido"]),
    ],
    swiftLanguageModes: [.v5]
)
