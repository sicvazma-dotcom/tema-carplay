import SwiftUI
import Combine
import CoreLocation
import MapKit
import UIKit

/// GPS: velocidad, rumbo y altitud para el tablero.
@MainActor
final class Ubicacion: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var kmh: Double = 0
    @Published var rumbo: Double = 0          // grados, 0 = norte
    @Published var altitud: Double = 0
    @Published var autorizado = false
    private let gestor = CLLocationManager()
    private let demo: Bool

    init(demo: Bool = false) {
        self.demo = demo
        super.init()
        gestor.delegate = self
        gestor.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        gestor.activityType = .automotiveNavigation
        if demo { kmh = 62; rumbo = 48; altitud = 2240 }
    }

    func iniciar() {
        guard !demo else { return }
        gestor.requestWhenInUseAuthorization()
        gestor.startUpdatingLocation()
        gestor.startUpdatingHeading()
    }

    func detener() {
        gestor.stopUpdatingLocation()
        gestor.stopUpdatingHeading()
    }

    nonisolated func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let s = m.authorizationStatus
        Task { @MainActor in self.autorizado = (s == .authorizedWhenInUse || s == .authorizedAlways) }
    }

    nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations l: [CLLocation]) {
        guard let u = l.last else { return }
        let v = max(0, u.speed) * 3.6
        let curso = u.course
        let alt = u.altitude
        Task { @MainActor in
            self.kmh = v
            self.altitud = alt
            if curso >= 0, v > 5 { self.rumbo = curso }   // en movimiento el curso GPS es más fiable que la brújula
        }
    }

    nonisolated func locationManager(_ m: CLLocationManager, didUpdateHeading h: CLHeading) {
        let r = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
        Task { @MainActor in if self.kmh <= 5 { self.rumbo = r } }
    }
}

/// Pestaña «Manejo»: tablero para usar con el iPhone en horizontal.
struct TableroView: View {
    let ajustes: Ajustes
    @Binding var unidad: MiUnidad
    @StateObject private var gps = Ubicacion(demo: Captura.irA == "manejo")
    @State private var ahora = Date()
    @State private var bateria: Float = UIDevice.current.batteryLevel
    @State private var posicion: MapCameraPosition = .userLocation(followsHeading: true, fallback: .automatic)
    private let reloj = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var acento: Color {
        switch unidad.estilo {
        case .neon: Color(hex: "#21E6C1")
        case .clasico: Color(hex: "#FFB300")
        case .minimal: ajustes.tema.texto
        }
    }

    var body: some View {
        GeometryReader { geo in
            let horizontal = geo.size.width > geo.size.height
            ZStack {
                fondo.ignoresSafeArea()
                if horizontal {
                    HStack(spacing: 14) {
                        VStack(spacing: 14) {
                            velocimetro
                            HStack(spacing: 14) { brujula; datosViaje }
                        }
                        .frame(width: geo.size.width * 0.36)
                        mapa
                        VStack(spacing: 14) {
                            fechaHora
                            tarjetaUnidad
                        }
                        .frame(width: geo.size.width * 0.24)
                    }
                    .padding(14)
                } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            estilos
                            velocimetro.frame(height: 260)
                            HStack(spacing: 14) { brujula; datosViaje }.frame(height: 150)
                            mapa.frame(height: 260)
                            HStack(spacing: 14) { fechaHora; tarjetaUnidad }.frame(height: 170)
                            Text("Gira el iPhone para verlo en horizontal.")
                                .font(.footnote).foregroundStyle(ajustes.tema.texto.opacity(0.7))
                        }
                        .padding()
                    }
                }
            }
        }
        .onAppear {
            gps.iniciar()
            UIDevice.current.isBatteryMonitoringEnabled = true
            bateria = UIDevice.current.batteryLevel
            UIApplication.shared.isIdleTimerDisabled = true     // la pantalla no se apaga mientras manejas
        }
        .onDisappear {
            gps.detener()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onReceive(reloj) { t in
            ahora = t
            bateria = UIDevice.current.batteryLevel
        }
    }

    // MARK: Piezas del tablero

    private var fondo: some View {
        ZStack {
            Color.black
            ajustes.tema.gradiente.opacity(unidad.estilo == .minimal ? 0.9 : 0.45)
        }
    }

    private func tarjeta<V: View>(@ViewBuilder _ c: () -> V) -> some View {
        c()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.black.opacity(unidad.estilo == .minimal ? 0.15 : 0.45),
                        in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(acento.opacity(unidad.estilo == .neon ? 0.55 : 0.12), lineWidth: 1))
    }

    private var estilos: some View {
        Picker("Estilo", selection: $unidad.estilo) {
            ForEach(EstiloTablero.allCases) { Text($0.nombre).tag($0) }
        }
        .pickerStyle(.segmented)
    }

    private var velocimetro: some View {
        tarjeta {
            Velocimetro(kmh: gps.kmh, acento: acento, estilo: unidad.estilo, texto: .white)
                .padding(16)
        }
        .contextMenu {
            ForEach(EstiloTablero.allCases) { e in
                Button(e.nombre) { unidad.estilo = e }
            }
        }
    }

    private var brujula: some View {
        tarjeta {
            VStack(spacing: 6) {
                ZStack {
                    Circle().stroke(.white.opacity(0.2), lineWidth: 2)
                    ForEach(Array(["N", "E", "S", "O"].enumerated()), id: \.offset) { i, l in
                        Text(l)
                            .font(.caption2.bold())
                            .foregroundStyle(l == "N" ? acento : .white.opacity(0.8))
                            .offset(y: -34)
                            .rotationEffect(.degrees(Double(i) * 90))
                    }
                    .rotationEffect(.degrees(-gps.rumbo))
                    Image(systemName: "location.north.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                }
                .frame(width: 86, height: 86)
                Text("\(Int(gps.rumbo.rounded()))° \(Self.puntoCardinal(gps.rumbo))")
                    .font(.caption.monospacedDigit().bold())
                    .foregroundStyle(.white)
            }
            .padding(8)
        }
    }

    private var datosViaje: some View {
        tarjeta {
            VStack(alignment: .leading, spacing: 8) {
                dato("mountain.2.fill", "\(Int(gps.altitud)) m", "Altitud")
                dato(iconoBateria, bateria < 0 ? "—" : "\(Int(bateria * 100)) %", "Batería")
            }
            .padding(10)
        }
    }

    private func dato(_ icono: String, _ valor: String, _ titulo: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icono).foregroundStyle(acento).frame(width: 22)
            VStack(alignment: .leading, spacing: 0) {
                Text(valor).font(.headline.monospacedDigit()).foregroundStyle(.white)
                Text(titulo).font(.caption2).foregroundStyle(.white.opacity(0.6))
            }
            Spacer(minLength: 0)
        }
    }

    private var iconoBateria: String {
        switch bateria {
        case ..<0: "battery.100"
        case ..<0.2: "battery.0"
        case ..<0.45: "battery.25"
        case ..<0.7: "battery.50"
        case ..<0.9: "battery.75"
        default: "battery.100"
        }
    }

    private var mapa: some View {
        Map(position: $posicion) {
            UserAnnotation()
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        .mapControls { MapCompass().mapControlVisibility(.hidden) }
        .colorScheme(.dark)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(alignment: .bottomTrailing) {
            Button {
                posicion = .userLocation(followsHeading: true, fallback: .automatic)
            } label: {
                Image(systemName: "location.fill")
                    .padding(10)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .padding(10)
        }
    }

    private var fechaHora: some View {
        tarjeta {
            VStack(spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(Formato.hora(ahora, ajustes.hora24))
                        .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                    if !ajustes.hora24 {
                        Text(Formato.ampm(ahora)).font(.caption.bold())
                    }
                }
                Text(Formato.fecha(ahora)).font(.caption).multilineTextAlignment(.center)
            }
            .foregroundStyle(.white)
            .minimumScaleFactor(0.6)
            .padding(8)
        }
    }

    private var tarjetaUnidad: some View {
        tarjeta {
            VStack(spacing: 4) {
                if let img = Almacen.renderUnidad() {
                    Image(uiImage: img).resizable().scaledToFit()
                } else {
                    Image(systemName: "truck.pickup.side.fill")
                        .font(.system(size: 44)).foregroundStyle(acento)
                }
                Text(unidad.apodo).font(.subheadline.bold()).foregroundStyle(.white).lineLimit(1)
            }
            .padding(8)
        }
    }

    static func puntoCardinal(_ g: Double) -> String {
        let p = ["N", "NE", "E", "SE", "S", "SO", "O", "NO"]
        return p[Int(((g.truncatingRemainder(dividingBy: 360) + 360 + 22.5) / 45)) % 8]
    }
}

/// Velocímetro dibujado: arco de 0 a 180 km/h con la velocidad grande al centro.
struct Velocimetro: View {
    let kmh: Double
    let acento: Color
    let estilo: EstiloTablero
    let texto: Color
    private let maximo = 180.0

    var body: some View {
        GeometryReader { g in
            let lado = min(g.size.width, g.size.height * 1.25)
            let fr = min(kmh / maximo, 1)
            ZStack {
                Circle()
                    .trim(from: 0, to: 0.75)
                    .stroke(.white.opacity(0.12), style: StrokeStyle(lineWidth: lado * 0.06, lineCap: .round))
                    .rotationEffect(.degrees(135))
                Circle()
                    .trim(from: 0, to: 0.75 * fr)
                    .stroke(
                        estilo == .clasico
                            ? AnyShapeStyle(acento)
                            : AnyShapeStyle(AngularGradient(colors: [acento.opacity(0.4), acento], center: .center,
                                                            startAngle: .degrees(0), endAngle: .degrees(270 * fr))),
                        style: StrokeStyle(lineWidth: lado * 0.06, lineCap: .round))
                    .rotationEffect(.degrees(135))
                    .shadow(color: estilo == .neon ? acento.opacity(0.8) : .clear, radius: 10)
                    .animation(.easeOut(duration: 0.4), value: fr)
                if estilo != .minimal {
                    ForEach(0...9, id: \.self) { i in
                        Capsule()
                            .fill(.white.opacity(0.5))
                            .frame(width: 2, height: lado * 0.05)
                            .offset(y: -lado * 0.36)
                            .rotationEffect(.degrees(-135 + Double(i) * 30))
                    }
                }
                VStack(spacing: 0) {
                    Text("\(Int(kmh.rounded()))")
                        .font(.system(size: lado * 0.26, weight: .heavy, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                        .animation(.default, value: Int(kmh.rounded()))
                    Text("km/h").font(.system(size: lado * 0.06, weight: .semibold))
                        .foregroundStyle(acento)
                }
                .foregroundStyle(texto)
            }
            .frame(width: lado * 0.86, height: lado * 0.86)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
