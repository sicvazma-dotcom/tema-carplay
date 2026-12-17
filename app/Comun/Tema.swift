import SwiftUI
import UIKit

/// Colores de un tema. Se guardan como texto hex («#1E90FF») para poder compartirlos con el widget.
struct Tema: Codable, Equatable, Identifiable {
    var id: String
    var nombre: String
    var color1: String
    var color2: String
    var colorTexto: String

    var gradiente: LinearGradient {
        LinearGradient(colors: [Color(hex: color1), Color(hex: color2)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    var texto: Color { Color(hex: colorTexto) }

    static let predefinidos: [Tema] = [
        Tema(id: "noche",     nombre: "Noche",     color1: "#0F2027", color2: "#2C5364", colorTexto: "#FFFFFF"),
        Tema(id: "oceano",    nombre: "Océano",    color1: "#1E90FF", color2: "#00C9A7", colorTexto: "#FFFFFF"),
        Tema(id: "atardecer", nombre: "Atardecer", color1: "#FF5F6D", color2: "#FFC371", colorTexto: "#FFFFFF"),
        Tema(id: "bosque",    nombre: "Bosque",    color1: "#134E5E", color2: "#71B280", colorTexto: "#FFFFFF"),
        Tema(id: "uva",       nombre: "Uva",       color1: "#41295A", color2: "#2F0743", colorTexto: "#F5D0FF"),
        Tema(id: "carbon",    nombre: "Carbón",    color1: "#232526", color2: "#414345", colorTexto: "#FFB300"),
        Tema(id: "hielo",     nombre: "Hielo",     color1: "#E0EAFC", color2: "#CFDEF3", colorTexto: "#1B2A41"),
        Tema(id: "deportivo", nombre: "Deportivo", color1: "#000000", color2: "#B71C1C", colorTexto: "#FFFFFF"),
    ]
}

/// Todo lo que el usuario configura en la app y que leen los widgets.
struct Ajustes: Codable, Equatable {
    var tema: Tema
    var mensaje: String
    var fotoActiva: Bool
    var oscurecerFoto: Double     // 0 = foto tal cual, 0.8 = muy oscura (mejor lectura del texto)
    var hora24: Bool
    var mostrarFecha: Bool

    static let porDefecto = Ajustes(tema: Tema.predefinidos[0], mensaje: "Buen viaje 🚗",
                                    fotoActiva: false, oscurecerFoto: 0.35, hora24: false, mostrarFecha: true)
}

/// Almacenamiento compartido entre la app y los widgets (App Group).
enum Almacen {
    static let grupo = "group.mx.vazma.temacarplay"
    private static let clave = "ajustes"

    static var defaults: UserDefaults { UserDefaults(suiteName: grupo) ?? .standard }

    static var carpeta: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: grupo)
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    static var urlFoto: URL { carpeta.appendingPathComponent("fondo.jpg") }

    static func cargar() -> Ajustes {
        guard let datos = defaults.data(forKey: clave),
              let a = try? JSONDecoder().decode(Ajustes.self, from: datos) else { return .porDefecto }
        return a
    }

    static func guardar(_ a: Ajustes) {
        if let datos = try? JSONEncoder().encode(a) { defaults.set(datos, forKey: clave) }
    }

    static func foto() -> UIImage? { UIImage(contentsOfFile: urlFoto.path) }

    /// Reduce la foto a ~900 px: los widgets tienen poca memoria y una foto grande no se dibuja.
    @discardableResult
    static func guardarFoto(_ datos: Data) -> Bool {
        guard let img = UIImage(data: datos) else { return false }
        let maximo: CGFloat = 900
        let escala = min(1, maximo / max(img.size.width, img.size.height))
        let tam = CGSize(width: img.size.width * escala, height: img.size.height * escala)
        let formato = UIGraphicsImageRendererFormat(); formato.scale = 1
        let reducida = UIGraphicsImageRenderer(size: tam, format: formato).image { _ in
            img.draw(in: CGRect(origin: .zero, size: tam))
        }
        guard let jpg = reducida.jpegData(compressionQuality: 0.8) else { return false }
        return (try? jpg.write(to: urlFoto, options: .atomic)) != nil
    }

    static func borrarFoto() { try? FileManager.default.removeItem(at: urlFoto) }
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        self.init(.sRGB,
                  red: Double((v >> 16) & 0xFF) / 255,
                  green: Double((v >> 8) & 0xFF) / 255,
                  blue: Double(v & 0xFF) / 255,
                  opacity: 1)
    }

    var hex: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        func c(_ x: CGFloat) -> Int { Int((min(max(x, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", c(r), c(g), c(b))
    }
}
