import SwiftUI
import Combine
import PhotosUI
import WidgetKit

struct ContenidoView: View {
    @State private var ajustes = Almacen.cargar()
    @State private var foto: UIImage? = Almacen.foto()
    @State private var itemFoto: PhotosPickerItem?
    @State private var ahora = Date()

    private let reloj = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Form {
                    vistaPrevia
                    seccionTemas
                    seccionColores
                    seccionMensaje
                    seccionFoto.id("foto")
                    seccionReloj
                    seccionCarPlay.id("carplay")
                }
                .navigationTitle("Tema CarPlay")
                .onAppear {
                    guard let destino = Captura.irA else { return }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        proxy.scrollTo(destino, anchor: .top)
                    }
                }
            }
        }
        .onChange(of: ajustes) { _, nuevos in
            Almacen.guardar(nuevos)
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onChange(of: itemFoto) { _, item in
            guard let item else { return }
            Task {
                if let datos = try? await item.loadTransferable(type: Data.self),
                   Almacen.guardarFoto(datos) {
                    foto = Almacen.foto()
                    ajustes.fotoActiva = true
                    WidgetCenter.shared.reloadAllTimelines()
                }
                itemFoto = nil
            }
        }
        .onReceive(reloj) { ahora = $0 }
    }

    // MARK: Secciones

    private var vistaPrevia: some View {
        Section("Vista previa") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    mosaico { VistaReloj(ajustes: ajustes, fecha: ahora) }
                    mosaico { VistaMensaje(ajustes: ajustes, fecha: ahora) }
                    mosaico(forzarFoto: true) { VistaFoto(ajustes: ajustes, fecha: ahora) }
                }
                .padding(.vertical, 6)
            }
        }
    }

    private func mosaico<V: View>(forzarFoto: Bool = false, @ViewBuilder _ contenido: () -> V) -> some View {
        var a = ajustes
        if forzarFoto { a.fotoActiva = true }
        return contenido()
            .padding(14)
            .frame(width: 158, height: 158)
            .background(FondoTema(ajustes: a, foto: foto))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var seccionTemas: some View {
        Section("Temas") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 12)], spacing: 12) {
                ForEach(Tema.predefinidos) { t in
                    Button {
                        ajustes.tema = t
                    } label: {
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(t.gradiente)
                                .frame(height: 54)
                                .overlay(Text("Aa").font(.headline).foregroundStyle(t.texto))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Color.accentColor, lineWidth: ajustes.tema.id == t.id ? 3 : 0)
                                )
                            Text(t.nombre).font(.caption).foregroundStyle(.primary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var seccionColores: some View {
        Section {
            ColorPicker("Color 1", selection: enlaceColor(\.color1), supportsOpacity: false)
            ColorPicker("Color 2", selection: enlaceColor(\.color2), supportsOpacity: false)
            ColorPicker("Texto", selection: enlaceColor(\.colorTexto), supportsOpacity: false)
        } header: {
            Text("Colores")
        } footer: {
            Text("Al cambiar un color el tema pasa a «Personalizado».")
        }
    }

    private var seccionMensaje: some View {
        Section("Mensaje") {
            TextField("Escribe tu frase", text: $ajustes.mensaje, axis: .vertical)
                .lineLimit(1...3)
        }
    }

    private var seccionFoto: some View {
        Section("Foto de fondo") {
            PhotosPicker(selection: $itemFoto, matching: .images) {
                Label(foto == nil ? "Elegir foto" : "Cambiar foto", systemImage: "photo")
            }
            if foto != nil {
                Toggle("Usar foto en todos los widgets", isOn: $ajustes.fotoActiva)
                VStack(alignment: .leading) {
                    Text("Oscurecer foto")
                    Slider(value: $ajustes.oscurecerFoto, in: 0...0.8)
                }
                Button("Quitar foto", role: .destructive) {
                    Almacen.borrarFoto()
                    foto = nil
                    ajustes.fotoActiva = false
                    WidgetCenter.shared.reloadAllTimelines()
                }
            }
        }
    }

    private var seccionReloj: some View {
        Section("Reloj") {
            Toggle("Formato 24 horas", isOn: $ajustes.hora24)
            Toggle("Mostrar fecha", isOn: $ajustes.mostrarFecha)
        }
    }

    private var seccionCarPlay: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Label("Cómo verlo en CarPlay", systemImage: "car.fill").font(.headline)
                Text("1. En el iPhone abre Ajustes › General › CarPlay y elige tu auto.")
                Text("2. Entra a «Widgets», actívalos y agrega «Reloj con tema», «Mensaje», «Foto» o «Mi unidad».")
                Text("3. Conecta el iPhone: los widgets aparecen en la pantalla de CarPlay con el tema que elegiste aquí.")
                Text("El fondo de pantalla de CarPlay se cambia en ese mismo menú (Fondo de pantalla); Apple no deja que las apps lo cambien.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .padding(.vertical, 4)
        } footer: {
            Text("Requiere iOS 26 o posterior para widgets en CarPlay · \(VersionApp.texto)")
        }
    }

    // MARK: Utilidades

    private func enlaceColor(_ ruta: WritableKeyPath<Tema, String>) -> Binding<Color> {
        Binding(
            get: { Color(hex: ajustes.tema[keyPath: ruta]) },
            set: { nuevo in
                var t = ajustes.tema
                t[keyPath: ruta] = nuevo.hex
                t.id = "personal"
                t.nombre = "Personalizado"
                ajustes.tema = t
            }
        )
    }
}
