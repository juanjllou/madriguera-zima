import Foundation

public enum Textos {
    public static func reloj(_ s: Double) -> String {
        let t = max(0, Int(s)); let h = t / 3600, m = t / 60 % 60, x = t % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, x) : String(format: "%d:%02d", m, x)
    }
    public static func duracion(_ s: Double) -> String {
        let t = max(0, Int(s))
        if t < 60 { return "\(t) s" }
        if t < 3600 { return t % 60 == 0 ? "\(t / 60) min" : "\(t / 60) min \(t % 60) s" }
        return "\(t / 3600) h \(t / 60 % 60) min"
    }
    public static func titulo(_ e: Estado) -> String {
        switch e {
        case .llama: return "Te necesito"
        case .listo: return "¡Listo!"
        case .error: return "Algo falló"
        case .trabajando: return "Trabajando"
        case .quieto: return "Durmiendo"
        }
    }
    public static func detalle(_ e: Estado, _ segundos: Double) -> String {
        switch e {
        case .llama(.permiso): return "Claude espera tu permiso"
        case .llama(.pregunta): return "Claude te hizo una pregunta"
        case .listo: return "Terminé en \(duracion(segundos))"
        case .error: return "Claude se detuvo por un error"
        case .trabajando: return "Lleva \(duracion(segundos))"
        case .quieto: return ""
        }
    }
    /// Lo que dice en voz alta. El nombre de la carpeta se lee como palabras.
    public static func voz(_ e: Estado, _ proyecto: String) -> String? {
        let p = proyecto.replacingOccurrences(of: "[-_.]+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        switch e {
        case .llama(.permiso): return "Te necesito en \(p). Claude espera tu permiso."
        case .llama(.pregunta): return "Te necesito en \(p). Claude te hizo una pregunta."
        case .listo: return "Listo, ya terminé en \(p)."
        case .error: return "Algo falló en \(p)."
        default: return nil
        }
    }
}
