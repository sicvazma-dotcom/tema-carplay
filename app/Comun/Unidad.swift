import SwiftUI
import UIKit

/// Estilos del tablero de manejo (pantalla horizontal).
enum EstiloTablero: String, Codable, CaseIterable, Identifiable {
    case neon, clasico, minimal
    var id: String { rawValue }
    var nombre: String {
        switch self {
        case .neon: "Neón"
        case .clasico: "Clásico"
        case .minimal: "Minimal"
        }
    }
}

/// Colores de pintura disponibles para la unidad.
struct ColorPintura: Identifiable, Equatable {
    let id: String
    let nombre: String
    let hex: String

    static let catalogo: [ColorPintura] = [
        ColorPintura(id: "blanco", nombre: "Blanco", hex: "#ECECEA"),
        ColorPintura(id: "negro",  nombre: "Negro",  hex: "#141518"),
        ColorPintura(id: "plata",  nombre: "Plata",  hex: "#A9ADB3"),
        ColorPintura(id: "gris",   nombre: "Gris",   hex: "#5A5E64"),
        ColorPintura(id: "rojo",   nombre: "Rojo",   hex: "#A3141C"),
        ColorPintura(id: "azul",   nombre: "Azul",   hex: "#1D3E7A"),
    ]
}

/// La unidad del usuario: se comparte con los widgets por el App Group.
struct MiUnidad: Codable, Equatable {
    var modelo: String
    var apodo: String
    var colorPintura: String
    var estilo: EstiloTablero

    static let porDefecto = MiUnidad(modelo: "RAM 700 2023 · Cabina regular", apodo: "Mi RAM",
                                     colorPintura: "#ECECEA", estilo: .neon)

    /// Lee los campos uno por uno para no perder la configuración si en otra versión se agregan campos.
    init(modelo: String, apodo: String, colorPintura: String, estilo: EstiloTablero) {
        self.modelo = modelo; self.apodo = apodo; self.colorPintura = colorPintura; self.estilo = estilo
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = MiUnidad.porDefecto
        modelo = (try? c.decode(String.self, forKey: .modelo)) ?? d.modelo
        apodo = (try? c.decode(String.self, forKey: .apodo)) ?? d.apodo
        colorPintura = (try? c.decode(String.self, forKey: .colorPintura)) ?? d.colorPintura
        estilo = (try? c.decode(EstiloTablero.self, forKey: .estilo)) ?? d.estilo
    }
}

extension Almacen {
    private static let claveUnidad = "unidad"

    static func cargarUnidad() -> MiUnidad {
        guard let datos = defaults.data(forKey: claveUnidad),
              let u = try? JSONDecoder().decode(MiUnidad.self, from: datos) else { return .porDefecto }
        return u
    }

    static func guardarUnidad(_ u: MiUnidad) {
        if let datos = try? JSONEncoder().encode(u) { defaults.set(datos, forKey: claveUnidad) }
    }

    /// Imagen de la unidad (fondo transparente) que la app genera desde el modelo 3D para los widgets.
    static var urlRenderUnidad: URL { carpeta.appendingPathComponent("unidad.png") }
    static func renderUnidad() -> UIImage? { UIImage(contentsOfFile: urlRenderUnidad.path) }
}
