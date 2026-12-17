import WidgetKit
import SwiftUI
import UIKit

struct EntradaTema: TimelineEntry {
    let date: Date
    let ajustes: Ajustes
    let foto: UIImage?
}

/// Lee los ajustes que guardó la app y prepara una entrada por minuto (así el reloj avanza solo).
struct ProveedorTema: TimelineProvider {
    func placeholder(in context: Context) -> EntradaTema {
        EntradaTema(date: .now, ajustes: .porDefecto, foto: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (EntradaTema) -> Void) {
        completion(EntradaTema(date: .now, ajustes: Almacen.cargar(), foto: Almacen.foto()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EntradaTema>) -> Void) {
        let ajustes = Almacen.cargar()
        let foto = ajustes.fotoActiva ? Almacen.foto() : nil
        let inicio = Calendar.current.dateInterval(of: .minute, for: .now)?.start ?? .now
        let entradas = (0..<60).map {
            EntradaTema(date: inicio.addingTimeInterval(Double($0) * 60), ajustes: ajustes, foto: foto)
        }
        completion(Timeline(entries: entradas, policy: .atEnd))
    }
}

struct WidgetReloj: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TemaReloj", provider: ProveedorTema()) { e in
            VistaReloj(ajustes: e.ajustes, fecha: e.date)
                .containerBackground(for: .widget) { FondoTema(ajustes: e.ajustes, foto: e.foto) }
        }
        .configurationDisplayName("Reloj con tema")
        .description("Hora y fecha con los colores que elegiste en Tema CarPlay.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct WidgetMensaje: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TemaMensaje", provider: ProveedorTema()) { e in
            VistaMensaje(ajustes: e.ajustes, fecha: e.date)
                .containerBackground(for: .widget) { FondoTema(ajustes: e.ajustes, foto: e.foto) }
        }
        .configurationDisplayName("Mensaje")
        .description("Tu frase o recordatorio con el tema elegido.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct WidgetFoto: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TemaFoto", provider: ProveedorTema()) { e in
            VistaFoto(ajustes: e.ajustes, fecha: e.date)
                .containerBackground(for: .widget) {
                    FondoTema(ajustes: Self.conFoto(e.ajustes), foto: e.foto ?? Almacen.foto())
                }
        }
        .configurationDisplayName("Foto")
        .description("Tu foto de fondo con la hora.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }

    /// El widget de foto siempre muestra la foto si hay una, aunque esté apagada para los demás.
    static func conFoto(_ a: Ajustes) -> Ajustes { var b = a; b.fotoActiva = true; return b }
}

@main
struct PaqueteWidgets: WidgetBundle {
    var body: some Widget {
        WidgetReloj()
        WidgetMensaje()
        WidgetFoto()
    }
}
