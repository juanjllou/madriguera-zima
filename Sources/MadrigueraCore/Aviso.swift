import Foundation

/// Lo único que sale de Claude Code hacia la app. Nunca lleva lo que escribiste, archivos ni comandos.
public struct Aviso: Codable, Equatable {
    public var evento: String
    public var sesion: String
    public var proyecto: String        // solo el nombre de la carpeta
    public var herramienta: String?
    public var tipo: String?           // notification_type
    public var agente: Bool            // viene de un ayudante de Claude, no de la sesión principal
    public var pids: [Int32]           // Claude y los programas que lo abrieron
    public var hora: Double

    public init(evento: String, sesion: String, proyecto: String, herramienta: String? = nil, tipo: String? = nil,
                agente: Bool = false, pids: [Int32] = [], hora: Double) {
        self.evento = evento; self.sesion = sesion; self.proyecto = proyecto; self.herramienta = herramienta
        self.tipo = tipo; self.agente = agente; self.pids = pids; self.hora = hora
    }

    /// Lee el JSON del hook y se queda solo con estos campos.
    public init?(hook datos: Data, pids: [Int32], hora: Double, casa: String = NSHomeDirectory()) {
        guard let d = (try? JSONSerialization.jsonObject(with: datos)) as? [String: Any],
              let e = d["hook_event_name"] as? String, let s = d["session_id"] as? String, !s.isEmpty else { return nil }
        let carpeta = (d["cwd"] as? String ?? "") as NSString
        var nombre = carpeta.lastPathComponent
        if nombre.isEmpty || nombre == "/" || carpeta as String == casa { nombre = "Claude" }      // en tu carpeta personal no muestra tu usuario
        self.init(evento: String(e.prefix(40)), sesion: String(s.prefix(64)), proyecto: String(nombre.prefix(40)),
                  herramienta: (d["tool_name"] as? String).map { String($0.prefix(60)) },
                  tipo: (d["notification_type"] as? String).map { String($0.prefix(40)) },
                  agente: d["agent_id"] is String, pids: Array(pids.prefix(12)), hora: hora)
    }
}
