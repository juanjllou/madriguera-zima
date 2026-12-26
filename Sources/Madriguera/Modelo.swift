import AppKit
import SwiftUI
import MadrigueraCore

/// Lo que cada persona cambia: ~/Library/Application Support/Madriguera/config.json
struct Config: Codable {
    var nombre = "Zima"
    var voz = "Paulina"
    var callado = true           // solo el aviso en la muesca; la voz se prende con el botón del parlante
    var minimo = 20.0            // segundos: un turno más corto no se anuncia

    static var archivo: URL { Buzon.carpeta.appendingPathComponent("config.json") }
    static func leer() -> Config {
        guard let d = try? Data(contentsOf: archivo), let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return Config() }
        var c = Config()
        if let v = j["nombre"] as? String, !v.isEmpty { c.nombre = String(v.prefix(24)) }
        if let v = j["voz"] as? String { c.voz = v }
        if let v = j["callado"] as? Bool { c.callado = v }
        if let v = j["minimo"] as? Double { c.minimo = max(0, v) }
        return c
    }
    func guardar() {
        let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? e.encode(self).write(to: Self.archivo, options: .atomic)
    }
}

enum Pose: String, CaseIterable { case dormido, trabajando, llama, listo, error }

/// Dibujos del animal: los tuyos (carpeta `animal` junto a config.json) o los que trae la app.
enum Animal {
    static let fotos: [Pose: NSImage] = {
        var r: [Pose: NSImage] = [:]
        let propia = Buzon.carpeta.appendingPathComponent("animal"), base = Bundle.main.resourceURL!.appendingPathComponent("animal")
        for p in Pose.allCases {
            for c in [propia, base] { if let i = NSImage(contentsOf: c.appendingPathComponent(p.rawValue + ".png")) { r[p] = i; break } }
        }
        return r
    }()
}

final class Modelo: ObservableObject {
    @Published var tablero: Tablero
    @Published var anuncio: Anuncio?            // lo que se está diciendo ahora
    @Published var encima = false               // el cursor está sobre la madriguera
    @Published var muesca: CGFloat = 179
    @Published var barra: CGFloat = 32
    var config = Config.leer()
    private var pendientes: [Anuncio] = []
    private var hasta = Date.distantPast
    private var voz: Process?

    init() { tablero = Tablero(minimo: Config.leer().minimo) }

    var abierta: Bool { anuncio != nil || encima }
    var sesiones: [Sesion] { tablero.orden }
    var pose: Pose {
        switch anuncio?.estado ?? sesiones.first?.estado ?? .quieto {
        case .trabajando: return .trabajando
        case .llama: return .llama
        case .listo: return .listo
        case .error: return .error
        case .quieto: return .dormido
        }
    }

    func recibir(_ a: Aviso) {
        if let n = tablero.recibir(a) { decir(n) }
        repasar()
    }
    func tic() {
        for n in tablero.tic(Date().timeIntervalSince1970, vivo: Procesos.vivo, ocupado: Procesos.hijoNuevo) { decir(n) }
        repasar()
    }

    private func decir(_ n: Anuncio) { pendientes.removeAll { $0.sesion == n.sesion }; pendientes.append(n) }

    /// Un anuncio a la vez; si ya contestaste, se quita solo.
    private func repasar() {
        if let a = anuncio, Date() > hasta || tablero.sesiones[a.sesion]?.estado != a.estado { if !encima || tablero.sesiones[a.sesion]?.estado != a.estado { anuncio = nil } }
        pendientes.removeAll { tablero.sesiones[$0.sesion]?.estado != $0.estado }
        guard anuncio == nil, !pendientes.isEmpty else { return }
        let n = pendientes.removeFirst()
        anuncio = n
        if case .llama = n.estado { hasta = Date().addingTimeInterval(12) } else { hasta = Date().addingTimeInterval(7) }
        hablar(Textos.voz(n.estado, n.proyecto))
    }

    /// `prueba`: la pediste tú desde el menú, así que suena aunque esté callada.
    func hablar(_ t: String?, prueba: Bool = false) {
        guard let t, prueba || !config.callado else { return }
        voz?.terminate()
        decirCon(["-v", config.voz, "--", t]) { [weak self] in self?.decirCon(["--", t]) }      // sin esa voz instalada usa la del Mac
    }
    private func decirCon(_ a: [String], siFalla: (() -> Void)? = nil) {
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/say"); p.arguments = a
        p.standardError = FileHandle.nullDevice
        p.terminationHandler = { r in if r.terminationReason == .exit, r.terminationStatus != 0 { DispatchQueue.main.async { siFalla?() } } }
        try? p.run(); voz = p
    }
    func callar() { config.callado.toggle(); config.guardar(); if config.callado { voz?.terminate() }; objectWillChange.send() }

    /// Va a la pestaña exacta de Terminal donde está esa sesión; si está en otro programa (VS Code, iTerm…), lo trae al frente.
    func ir(_ id: String) {
        let pids = tablero.sesiones[id]?.pids ?? []
        let app = pids.lazy.compactMap { NSRunningApplication(processIdentifier: $0) }.first { $0.activationPolicy == .regular }
        tablero.visto(id); anuncio = nil; encima = false
        guard let app else { return }
        guard app.bundleIdentifier == "com.apple.Terminal", let c = pids.first, let t = Procesos.terminal(c) else { app.activate(options: []); return }
        // En su propio proceso: la primera vez macOS pide permiso y eso no puede congelar la muesca.
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript"); p.arguments = ["-e", Self.guionPestana, t]
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        p.terminationHandler = { r in if r.terminationStatus != 0 { DispatchQueue.main.async { app.activate(options: []) } } }
        if (try? p.run()) == nil { app.activate(options: []) }
    }
    private static let guionPestana = """
    on run {destino}
        tell application "Terminal"
            repeat with v in windows
                try
                    repeat with p in tabs of v
                        if (tty of p) is destino then
                            if miniaturized of v then set miniaturized of v to false
                            set selected of p to true
                            set index of v to 1
                            activate
                            return
                        end if
                    end repeat
                end try
            end repeat
        end tell
        error "no está esa pestaña"
    end run
    """
}
