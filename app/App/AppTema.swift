import SwiftUI
import UIKit
import WidgetKit

@main
struct AppTema: App {
    init() { Captura.aplicarArgumentos() }

    var body: some Scene {
        WindowGroup {
            Principal()
        }
    }
}

/// Pestañas: Widgets (tema de CarPlay) · Mi unidad (3D) · Manejo (tablero horizontal).
struct Principal: View {
    enum Pestana: Hashable { case widgets, unidad, manejo }

    @StateObject private var escena = Escena3D()
    @State private var unidad = Almacen.cargarUnidad()
    @State private var pestana: Pestana = Captura.pestanaInicial
    @State private var ajustes = Almacen.cargar()

    var body: some View {
        TabView(selection: $pestana) {
            Tab("Widgets", systemImage: "square.grid.2x2.fill", value: Pestana.widgets) {
                ContenidoView()
            }
            Tab("Mi unidad", systemImage: "truck.pickup.side.fill", value: Pestana.unidad) {
                UnidadView(escena: escena, unidad: $unidad, ajustes: ajustes)
            }
            Tab("Manejo", systemImage: "gauge.open.with.lines.needle.33percent", value: Pestana.manejo) {
                TableroView(ajustes: ajustes, unidad: $unidad)
            }
        }
        .onChange(of: pestana) { _, _ in ajustes = Almacen.cargar() }   // toma el tema que se eligió en «Widgets»
        .onChange(of: unidad) { _, u in Almacen.guardarUnidad(u) }
        .task {
            escena.pintar(unidad.colorPintura)
            // Primera vez: genera la imagen de la unidad para el widget «Mi unidad».
            if Almacen.renderUnidad() == nil || Captura.irA != nil {
                escena.guardarImagenParaWidgets()
                WidgetCenter.shared.reloadAllTimelines()
            }
            if Captura.irA == "manejo" { Captura.girarHorizontal() }
        }
    }
}

/// Argumentos para sacar capturas en el simulador (workflow «Capturas»):
///   -temaCaptura atardecer   aplica ese tema al abrir
///   -irA carplay             abre la pantalla en esa sección (foto, carplay) o pestaña (unidad, manejo)
///   -colorCaptura rojo       pinta la unidad con ese color del catálogo
enum Captura {
    static func valor(_ nombre: String) -> String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-" + nombre), i + 1 < a.count else { return nil }
        return a[i + 1]
    }

    static func aplicarArgumentos() {
        if let id = valor("temaCaptura"), let t = Tema.predefinidos.first(where: { $0.id == id }) {
            var a = Almacen.cargar()
            a.tema = t
            Almacen.guardar(a)
        }
        if let id = valor("colorCaptura"), let c = ColorPintura.catalogo.first(where: { $0.id == id }) {
            var u = Almacen.cargarUnidad()
            u.colorPintura = c.hex
            Almacen.guardarUnidad(u)
        }
    }

    static var irA: String? { valor("irA") }

    static var pestanaInicial: Principal.Pestana {
        switch irA {
        case "unidad": .unidad
        case "manejo": .manejo
        default: .widgets
        }
    }

    static func girarHorizontal() {
        guard let escena = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        escena.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight)) { _ in }
    }
}

enum VersionApp {
    static var texto: String {
        let i = Bundle.main.infoDictionary
        let v = i?["CFBundleShortVersionString"] as? String ?? "?"
        let b = i?["CFBundleVersion"] as? String ?? "?"
        return "v\(v) (\(b))"
    }
}
