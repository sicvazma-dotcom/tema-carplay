import SwiftUI
import WidgetKit

/// Pestaña «Mi unidad»: la RAM 700 en 3D, su color y las piezas que se abren.
struct UnidadView: View {
    @ObservedObject var escena: Escena3D
    @Binding var unidad: MiUnidad
    let ajustes: Ajustes

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    visor
                    piezas
                    colores
                    datos
                }
                .padding()
            }
            .navigationTitle("Mi unidad")
        }
        .onAppear { escena.pintar(unidad.colorPintura) }
        .onChange(of: unidad.colorPintura) { _, hex in
            escena.pintar(hex)
            escena.guardarImagenParaWidgets()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private var visor: some View {
        ZStack(alignment: .bottomLeading) {
            ajustes.tema.gradiente
            if escena.cargada {
                Visor3D(escena: escena)
            } else {
                ContentUnavailableView("Modelo 3D no disponible", systemImage: "cube.transparent")
                    .foregroundStyle(ajustes.tema.texto)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(unidad.apodo).font(.title3.bold())
                Text(unidad.modelo).font(.caption)
            }
            .foregroundStyle(ajustes.tema.texto)
            .padding(14)
            .allowsHitTesting(false)
        }
        .frame(height: 330)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Text("Arrastra para girar · toca una puerta")
                .font(.caption2.weight(.medium))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(10)
                .allowsHitTesting(false)
        }
    }

    private var piezas: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Abrir y cerrar").font(.headline)
                Spacer()
                if !escena.abiertas.isEmpty {
                    Button("Cerrar todo") { escena.cerrarTodo() }.font(.subheadline)
                }
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(Pieza.allCases) { p in
                    let abierta = escena.abiertas.contains(p)
                    Button { escena.alternar(p) } label: {
                        HStack {
                            Image(systemName: p.icono)
                            Text(p.nombre).lineLimit(1).minimumScaleFactor(0.8)
                            Spacer()
                            Text(abierta ? "Abierta" : "Cerrada")
                                .font(.caption.bold())
                                .foregroundStyle(abierta ? .orange : .secondary)
                        }
                        .padding(12)
                        .background(abierta ? Color.orange.opacity(0.15) : Color(.secondarySystemBackground),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var colores: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Color de la unidad").font(.headline)
            HStack(spacing: 12) {
                ForEach(ColorPintura.catalogo) { c in
                    Button { unidad.colorPintura = c.hex } label: {
                        VStack(spacing: 4) {
                            Circle()
                                .fill(Color(hex: c.hex))
                                .frame(width: 38, height: 38)
                                .overlay(Circle().stroke(Color.primary.opacity(0.25), lineWidth: 1))
                                .overlay(Circle().stroke(Color.accentColor,
                                                         lineWidth: unidad.colorPintura == c.hex ? 3 : 0).padding(-4))
                            Text(c.nombre).font(.caption2)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            ColorPicker("Otro color", selection: Binding(
                get: { Color(hex: unidad.colorPintura) },
                set: { unidad.colorPintura = $0.hex }
            ), supportsOpacity: false)
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var datos: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Datos").font(.headline)
            TextField("Nombre de tu unidad", text: $unidad.apodo)
                .textFieldStyle(.roundedBorder)
            LabeledContent("Modelo", value: unidad.modelo)
            Text("El iPhone no puede leer el estado real de las puertas del vehículo: aquí las abres tú para ver la unidad. El widget «Mi unidad» de CarPlay muestra tu RAM con el color que elijas.")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
