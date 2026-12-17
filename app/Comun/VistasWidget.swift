import SwiftUI
import UIKit

/// Vistas de los widgets. Están en «Comun» para que la app muestre exactamente lo mismo en la vista previa.

struct FondoTema: View {
    let ajustes: Ajustes
    let foto: UIImage?

    var body: some View {
        ZStack {
            ajustes.tema.gradiente
            if ajustes.fotoActiva, let foto {
                Image(uiImage: foto)
                    .resizable()
                    .scaledToFill()
                Color.black.opacity(ajustes.oscurecerFoto)
            }
        }
    }
}

enum Formato {
    static func hora(_ d: Date, _ h24: Bool) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_MX")
        f.dateFormat = h24 ? "HH:mm" : "h:mm"
        return f.string(from: d)
    }
    static func ampm(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "a"
        return f.string(from: d)
    }
    static func fecha(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_MX")
        f.dateFormat = "EEEE d 'de' MMMM"
        return f.string(from: d).capitalized(with: f.locale)
    }
}

struct VistaReloj: View {
    let ajustes: Ajustes
    let fecha: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(Formato.hora(fecha, ajustes.hora24))
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                if !ajustes.hora24 {
                    Text(Formato.ampm(fecha)).font(.headline)
                }
            }
            if ajustes.mostrarFecha {
                Text(Formato.fecha(fecha))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                    .opacity(0.85)
            }
        }
        .foregroundStyle(ajustes.tema.texto)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }
}

struct VistaMensaje: View {
    let ajustes: Ajustes
    let fecha: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Formato.hora(fecha, ajustes.hora24))
                .font(.headline.monospacedDigit())
                .opacity(0.8)
            Spacer(minLength: 0)
            Text(ajustes.mensaje.isEmpty ? " " : ajustes.mensaje)
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .minimumScaleFactor(0.4)
                .lineLimit(4)
        }
        .foregroundStyle(ajustes.tema.texto)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct VistaFoto: View {
    let ajustes: Ajustes
    let fecha: Date

    var body: some View {
        VStack {
            Spacer(minLength: 0)
            HStack {
                Text(Formato.hora(fecha, ajustes.hora24))
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Spacer()
            }
        }
        .foregroundStyle(ajustes.tema.texto)
        .shadow(radius: 3)
    }
}
