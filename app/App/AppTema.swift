import SwiftUI

@main
struct AppTema: App {
    var body: some Scene {
        WindowGroup {
            ContenidoView()
        }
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
