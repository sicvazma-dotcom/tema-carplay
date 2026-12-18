import SwiftUI
import SceneKit
import Metal
import UIKit

/// Piezas del modelo que se abren (nombres de los objetos en 3ds Max → RAM700.usdz).
enum Pieza: String, CaseIterable, Identifiable {
    case puertaIzq = "PuertaIzq", puertaDer = "PuertaDer", cofre = "Cofre", tapa = "Tapa"
    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .puertaIzq: "Puerta piloto"
        case .puertaDer: "Puerta copiloto"
        case .cofre: "Cofre"
        case .tapa: "Batea"
        }
    }
    var icono: String {
        switch self {
        case .puertaIzq, .puertaDer: "car.side"
        case .cofre: "car.top.door.front.left.open"
        case .tapa: "truck.pickup.side"
        }
    }

    /// Eje (en coordenadas de la escena, Y arriba, X hacia el frente) y ángulo de apertura.
    var giro: (eje: SCNVector3, angulo: Float) {
        switch self {
        case .puertaIzq: (SCNVector3(0, 1, 0), -1.15)
        case .puertaDer: (SCNVector3(0, 1, 0), 1.15)
        case .cofre:     (SCNVector3(0, 0, 1), 0.85)
        case .tapa:      (SCNVector3(0, 0, 1), 1.45)
        }
    }
}

/// Carga la RAM 700 en SceneKit, cambia la pintura, abre/cierra piezas y genera la imagen para los widgets.
@MainActor
final class Escena3D: ObservableObject {
    let escena = SCNScene()
    let camara = SCNNode()
    @Published private(set) var abiertas: Set<Pieza> = []
    private(set) var cargada = false
    private var nodos: [Pieza: SCNNode] = [:]
    private var pintura: [SCNMaterial] = []

    init() {
        escena.background.contents = UIColor.clear
        escena.lightingEnvironment.contents = Self.entorno()
        escena.lightingEnvironment.intensity = 1.4

        if let url = Bundle.main.url(forResource: "RAM700", withExtension: "usdz"),
           let modelo = try? SCNScene(url: url, options: [.checkConsistency: false]) {
            let contenedor = SCNNode()
            for hijo in modelo.rootNode.childNodes { contenedor.addChildNode(hijo) }
            // Centra la unidad sobre el origen (el piso queda en y = 0).
            let (mn, mx) = contenedor.boundingBox
            contenedor.position = SCNVector3(-(mn.x + mx.x) / 2, -mn.y, -(mn.z + mx.z) / 2)
            escena.rootNode.addChildNode(contenedor)
            for p in Pieza.allCases {
                nodos[p] = contenedor.childNode(withName: p.rawValue, recursively: true)
            }
            contenedor.enumerateHierarchy { n, _ in
                for m in n.geometry?.materials ?? [] where Self.esPintura(m, nodo: n) {
                    if !self.pintura.contains(where: { $0 === m }) { self.pintura.append(m) }
                }
            }
            cargada = true
        }

        // Sombra suave en el piso.
        let piso = SCNFloor()
        piso.reflectivity = 0
        let mPiso = SCNMaterial()
        mPiso.lightingModel = .shadowOnly
        piso.materials = [mPiso]
        escena.rootNode.addChildNode(SCNNode(geometry: piso))

        let sol = SCNLight()
        sol.type = .directional
        sol.intensity = 900
        sol.castsShadow = true
        sol.shadowMode = .deferred
        sol.shadowColor = UIColor.black.withAlphaComponent(0.45)
        sol.shadowRadius = 8
        sol.shadowSampleCount = 16
        let nSol = SCNNode()
        nSol.light = sol
        nSol.eulerAngles = SCNVector3(-1.1, 0.6, 0)
        escena.rootNode.addChildNode(nSol)

        let ambiente = SCNLight()
        ambiente.type = .ambient
        ambiente.intensity = 250
        let nAmb = SCNNode()
        nAmb.light = ambiente
        escena.rootNode.addChildNode(nAmb)

        let cam = SCNCamera()
        cam.fieldOfView = 34
        cam.zNear = 0.05
        cam.wantsHDR = false
        camara.camera = cam
        camara.position = SCNVector3(5.6, 2.1, 5.2)
        camara.look(at: SCNVector3(0, 0.75, 0))
        escena.rootNode.addChildNode(camara)
    }

    /// El material «Pintura» de 3ds Max; si el exportador cambió el nombre, se reconocen las piezas de carrocería.
    private static func esPintura(_ m: SCNMaterial, nodo: SCNNode) -> Bool {
        if let n = m.name?.lowercased(), n.contains("pintura") { return true }
        guard m.name == nil || m.name == "" else { return false }
        let nombre = (nodo.parent?.name ?? "") + (nodo.name ?? "")
        return ["Carroceria", "Cofre", "Espejo"].contains { nombre.contains($0) }
            || nombre.hasSuffix("PuertaIzq_Shape") || nombre.hasSuffix("PuertaDer_Shape") || nombre.contains("Tapa_Shape")
    }

    func pintar(_ hex: String) {
        let c = UIColor(Color(hex: hex))
        for m in pintura {
            m.diffuse.contents = c
            m.lightingModel = .physicallyBased
            m.metalness.contents = 0.15
            m.roughness.contents = 0.28
            m.clearCoat.contents = 1.0
            m.clearCoatRoughness.contents = 0.05
        }
    }

    func alternar(_ p: Pieza) {
        guard let n = nodos[p] else { return }
        let abrir = !abiertas.contains(p)
        let g = p.giro
        let eje = n.parent?.convertVector(g.eje, from: nil) ?? g.eje
        let accion = SCNAction.rotate(by: CGFloat(abrir ? g.angulo : -g.angulo), around: eje, duration: 0.7)
        accion.timingMode = .easeInEaseOut
        n.runAction(accion, forKey: "giro")
        if abrir { abiertas.insert(p) } else { abiertas.remove(p) }
    }

    func cerrarTodo() { for p in abiertas { alternar(p) } }

    /// Busca la pieza tocada subiendo por los padres del nodo.
    func pieza(de nodo: SCNNode) -> Pieza? {
        var n: SCNNode? = nodo
        while let actual = n {
            if let nombre = actual.name, let p = Pieza(rawValue: nombre) { return p }
            n = actual.parent
        }
        return nil
    }

    /// Imagen 3/4 frontal con fondo transparente para el widget «Mi unidad» y el tablero.
    func generarImagen(tamano: CGSize = CGSize(width: 900, height: 560)) -> UIImage? {
        guard cargada, let dispositivo = MTLCreateSystemDefaultDevice() else { return nil }
        let r = SCNRenderer(device: dispositivo, options: nil)
        r.scene = escena
        let foto = SCNNode()
        foto.camera = camara.camera
        foto.position = SCNVector3(5.4, 1.7, 4.4)
        foto.look(at: SCNVector3(0, 0.72, 0))
        escena.rootNode.addChildNode(foto)
        defer { foto.removeFromParentNode() }
        r.pointOfView = foto
        return r.snapshot(atTime: 0, with: tamano, antialiasingMode: .multisampling4X)
    }

    @discardableResult
    func guardarImagenParaWidgets() -> Bool {
        guard let img = generarImagen(), let png = img.pngData() else { return false }
        return (try? png.write(to: Almacen.urlRenderUnidad, options: .atomic)) != nil
    }

    /// Mapa de entorno sencillo (cielo claro arriba, piso oscuro abajo) para los reflejos de la pintura.
    private static func entorno() -> UIImage {
        let tam = CGSize(width: 512, height: 256)
        return UIGraphicsImageRenderer(size: tam).image { ctx in
            let colores = [UIColor(white: 0.98, alpha: 1).cgColor, UIColor(white: 0.75, alpha: 1).cgColor,
                           UIColor(white: 0.35, alpha: 1).cgColor, UIColor(white: 0.12, alpha: 1).cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colores, locations: [0, 0.48, 0.52, 1])!
            ctx.cgContext.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: tam.height), options: [])
        }
    }
}

/// Visor 3D: arrastrar para girar, pellizcar para acercar, tocar una puerta/cofre/batea para abrirla.
struct Visor3D: UIViewRepresentable {
    @ObservedObject var escena: Escena3D

    func makeUIView(context: Context) -> SCNView {
        let v = SCNView()
        v.scene = escena.escena
        v.pointOfView = escena.camara
        v.backgroundColor = .clear
        v.antialiasingMode = .multisampling4X
        v.allowsCameraControl = true
        v.defaultCameraController.interactionMode = .orbitTurntable
        v.defaultCameraController.target = SCNVector3(0, 0.75, 0)
        v.defaultCameraController.maximumVerticalAngle = 60
        v.defaultCameraController.minimumVerticalAngle = -5
        v.preferredFramesPerSecond = 60
        let toque = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinador.tocar(_:)))
        v.addGestureRecognizer(toque)
        context.coordinator.vista = v
        return v
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}

    func makeCoordinator() -> Coordinador { Coordinador(escena: escena) }

    @MainActor
    final class Coordinador: NSObject {
        let escena: Escena3D
        weak var vista: SCNView?
        init(escena: Escena3D) { self.escena = escena }

        @objc func tocar(_ g: UITapGestureRecognizer) {
            guard let v = vista else { return }
            // Solo cuenta lo más cercano al dedo (si tocas la carrocería no se abre una puerta de atrás).
            guard let h = v.hitTest(g.location(in: v), options: nil).first,
                  let p = escena.pieza(de: h.node) else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            escena.alternar(p)
        }
    }
}
