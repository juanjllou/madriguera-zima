import Foundation

public enum Motivo: String, Equatable { case permiso, pregunta }

public enum Estado: Equatable {
    case trabajando, llama(Motivo), listo, error, quieto
}

public struct Sesion: Equatable, Identifiable {
    public let id: String
    public var proyecto: String
    public var estado: Estado = .quieto
    public var inicio: Double = 0           // cuándo empezó el turno
    public var cambio: Double = 0           // cuándo entró al estado actual
    public var pids: [Int32] = []
    var ultimaHora: Double = 0
    var pidio: Bool?                                    // quién pidió el último permiso o hizo la pregunta: true = un ayudante de fondo
    var sospecha: (motivo: Motivo, desde: Double)?      // pidió algo; se confirma si nadie contesta en unos segundos

    public static func == (a: Sesion, b: Sesion) -> Bool {
        a.id == b.id && a.proyecto == b.proyecto && a.estado == b.estado && a.inicio == b.inicio && a.cambio == b.cambio && a.pids == b.pids
    }
}

public struct Anuncio: Equatable {
    public let sesion: String, proyecto: String, estado: Estado, segundos: Double
}

/// Qué está haciendo cada sesión de Claude Code. No sabe de pantallas ni de sonido.
public struct Tablero {
    public private(set) var sesiones: [String: Sesion] = [:]
    public var minimo: Double                 // un turno más corto que esto no se anuncia
    static let paciencia = 3.0                // segundos antes de decir «te necesito»
    static let recuerdo = 600.0               // cuánto se conserva un «listo» sin que vuelvas

    public init(minimo: Double = 20) { self.minimo = minimo }

    public mutating func recibir(_ a: Aviso) -> Anuncio? {
        if a.evento == "SessionEnd" { sesiones[a.sesion] = nil; return nil }
        var s = sesiones[a.sesion] ?? Sesion(id: a.sesion, proyecto: a.proyecto)
        guard a.hora >= s.ultimaHora else { return nil }          // llegó tarde
        s.ultimaHora = a.hora
        s.proyecto = a.proyecto
        if !a.pids.isEmpty { s.pids = a.pids }
        var anuncio: Anuncio?

        func pasa(_ e: Estado) {
            if s.estado != e { s.estado = e; s.cambio = a.hora }
            s.sospecha = nil
            if !esLlamada(e), s.pidio == a.agente || e != .trabajando { s.pidio = nil }
        }
        func trabaja() {
            // Lo que hace un ayudante no contesta lo que pidió la sesión principal, ni al revés.
            if s.sospecha != nil || esLlamada(s.estado), let p = s.pidio, p != a.agente { return }
            if s.estado == .listo || s.estado == .quieto || s.estado == .error { s.inicio = a.hora }
            pasa(.trabajando)
        }

        switch a.evento {
        case "UserPromptSubmit":
            s.inicio = a.hora; s.cambio = a.hora; pasa(.trabajando)
        case "PreToolUse":
            if a.herramienta == "AskUserQuestion" || a.herramienta == "ExitPlanMode" {
                if s.estado != .trabajando { trabaja() }
                s.sospecha = (.pregunta, a.hora); s.pidio = a.agente
            } else if !a.agente { trabaja() }                       // un ayudante de fondo no revive un turno terminado
        case "PostToolUse", "PostToolUseFailure":
            if !a.agente || s.estado == .trabajando || esLlamada(s.estado) { trabaja() }
        case "PermissionRequest":
            if !esLlamada(s.estado), s.sospecha == nil { s.pidio = a.agente }
        // PermissionRequest solo dice quién lo pidió, no avisa: si apruebas rápido un comando largo, parecería que Claude sigue esperando.
        // Claude mismo avisa (Notification permission_prompt) cuando lleva 6 s sin respuesta.
        case "Notification":
            let motivo: Motivo? = a.tipo == "permission_prompt" ? .permiso
                : ["agent_needs_input", "elicitation_dialog", "elicitation_url_dialog"].contains(a.tipo ?? "") ? .pregunta : nil
            if let motivo, !esLlamada(s.estado) {
                let m = s.sospecha?.motivo ?? motivo                // Claude también avisa «permission_prompt» cuando es una pregunta
                pasa(.llama(m)); anuncio = hacer(s, a.hora)
            }
        case "Stop", "StopFailure":
            let e: Estado = a.evento == "Stop" ? .listo : .error
            let largo = s.inicio > 0 && a.hora - s.inicio >= minimo
            pasa(e)
            if largo || e == .error { anuncio = hacer(s, a.hora) }
        case "Interrupt":
            pasa(.quieto)
        default: break
        }
        sesiones[a.sesion] = s
        return anuncio
    }

    /// Se llama cada segundo: confirma las esperas y olvida lo viejo o cerrado.
    /// `ocupado`: Claude abrió un programa después de esa hora, o sea que ya le diste el permiso y está corriendo.
    public mutating func tic(_ ahora: Double, vivo: (Int32) -> Bool = { _ in true }, ocupado: (Int32, Double) -> Bool = { _, _ in false }) -> [Anuncio] {
        var salida: [Anuncio] = []
        for (id, var s) in sesiones {
            if let p = s.pids.first, !vivo(p) { sesiones[id] = nil; continue }
            if s.estado == .listo || s.estado == .error, ahora - s.cambio > Self.recuerdo { s.estado = .quieto; s.cambio = ahora }
            if s.estado == .llama(.permiso), let p = s.pids.first, ocupado(p, s.cambio) { s.estado = .trabajando; s.cambio = ahora }
            if let q = s.sospecha, ahora - q.desde >= Self.paciencia {
                s.estado = .llama(q.motivo); s.cambio = ahora; s.sospecha = nil
                salida.append(hacer(s, ahora))
            }
            sesiones[id] = s
        }
        return salida.sorted { $0.proyecto < $1.proyecto }
    }

    /// Ya lo viste: el «listo» se guarda.
    public mutating func visto(_ id: String) {
        if let e = sesiones[id]?.estado, e == .listo || e == .error { sesiones[id]?.estado = .quieto }
    }

    /// Primero quien te necesita, luego quien falló, quien trabaja y quien terminó.
    public var orden: [Sesion] {
        sesiones.values.filter { $0.estado != .quieto }.sorted {
            let a = peso($0.estado), b = peso($1.estado)
            return a != b ? a < b : ($0.cambio != $1.cambio ? $0.cambio > $1.cambio : $0.id < $1.id)
        }
    }

    private func peso(_ e: Estado) -> Int {
        switch e { case .llama: return 0; case .error: return 1; case .trabajando: return 2; case .listo: return 3; case .quieto: return 4 }
    }
    private func esLlamada(_ e: Estado) -> Bool { if case .llama = e { return true }; return false }
    private func hacer(_ s: Sesion, _ h: Double) -> Anuncio {
        Anuncio(sesion: s.id, proyecto: s.proyecto, estado: s.estado, segundos: s.inicio > 0 ? h - s.inicio : 0)
    }
}
