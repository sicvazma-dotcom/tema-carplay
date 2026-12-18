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
        WidgetUnidad()
    }
}

// MARK: Mi unidad

struct EntradaUnidad: TimelineEntry {
    let date: Date
    let ajustes: Ajustes
    let unidad: MiUnidad
    let imagen: UIImage?
}

struct ProveedorUnidad: TimelineProvider {
    func placeholder(in context: Context) -> EntradaUnidad {
        EntradaUnidad(date: .now, ajustes: .porDefecto, unidad: .porDefecto, imagen: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (EntradaUnidad) -> Void) {
        completion(EntradaUnidad(date: .now, ajustes: Almacen.cargar(), unidad: Almacen.cargarUnidad(),
                                 imagen: Almacen.renderUnidad()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EntradaUnidad>) -> Void) {
        let a = Almacen.cargar(), u = Almacen.cargarUnidad(), img = Almacen.renderUnidad()
        let inicio = Calendar.current.dateInterval(of: .minute, for: .now)?.start ?? .now
        let entradas = (0..<60).map {
            EntradaUnidad(date: inicio.addingTimeInterval(Double($0) * 60), ajustes: a, unidad: u, imagen: img)
        }
        completion(Timeline(entries: entradas, policy: .atEnd))
    }
}

struct VistaUnidad: View {
    let e: EntradaUnidad
    @Environment(\.widgetFamily) private var familia

    var body: some View {
        let texto = e.ajustes.tema.texto
        if familia == .systemSmall {
            VStack(alignment: .leading, spacing: 2) {
                Text(Formato.hora(e.date, e.ajustes.hora24))
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                Spacer(minLength: 0)
                imagen.frame(maxWidth: .infinity)
                Text(e.unidad.apodo).font(.caption.bold()).lineLimit(1)
            }
            .foregroundStyle(texto)
        } else {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Formato.hora(e.date, e.ajustes.hora24))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                    if e.ajustes.mostrarFecha {
                        Text(Formato.fecha(e.date)).font(.caption).lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    Text(e.unidad.apodo).font(.headline).lineLimit(1)
                    Text(e.unidad.modelo).font(.caption2).opacity(0.8).lineLimit(1)
                }
                .foregroundStyle(texto)
                imagen.frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder private var imagen: some View {
        if let img = e.imagen {
            Image(uiImage: img).resizable().scaledToFit()
        } else {
            Image(systemName: "truck.pickup.side.fill").resizable().scaledToFit()
                .foregroundStyle(e.ajustes.tema.texto.opacity(0.85)).padding(10)
        }
    }
}

struct WidgetUnidad: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TemaUnidad", provider: ProveedorUnidad()) { e in
            VistaUnidad(e: e)
                .containerBackground(for: .widget) { FondoTema(ajustes: e.ajustes, foto: nil) }
        }
        .configurationDisplayName("Mi unidad")
        .description("Tu RAM 700 con el color y el tema que elegiste.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
