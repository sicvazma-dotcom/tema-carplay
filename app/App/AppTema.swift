import SwiftUI

@main
struct AppTema: App {
    init() { Captura.aplicarArgumentos() }

    var body: some Scene {
        WindowGroup {
            ContenidoView()
        }
    }
}

/// Argumentos para sacar capturas en el simulador (workflow «Capturas»):
///   -temaCaptura atardecer   aplica ese tema al abrir
///   -irA carplay             abre la pantalla desplazada a esa sección
enum Captura {
    static func valor(_ nombre: String) -> String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-" + nombre), i + 1 < a.count else { return nil }
        return a[i + 1]
    }

    static func aplicarArgumentos() {
        guard let id = valor("temaCaptura"),
              let t = Tema.predefinidos.first(where: { $0.id == id }) else { return }
        var a = Almacen.cargar()
        a.tema = t
        Almacen.guardar(a)
    }

    static var irA: String? { valor("irA") }
}

enum VersionApp {
    static var texto: String {
        let i = Bundle.main.infoDictionary
        let v = i?["CFBundleShortVersionString"] as? String ?? "?"
        let b = i?["CFBundleVersion"] as? String ?? "?"
        return "v\(v) (\(b))"
    }
}
