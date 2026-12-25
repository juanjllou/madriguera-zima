import Foundation

public enum Procesos {
    public static func vivo(_ p: Int32) -> Bool { kill(p, 0) == 0 || errno == EPERM }

    /// ¿`padre` abrió algún programa después de `desde` que ya lleva 2 s? (los avisos y la barra de estado duran menos)
    public static func hijoNuevo(_ padre: Int32, _ desde: Double) -> Bool {
        var hijos = [Int32](repeating: 0, count: 256)
        let n = Int(proc_listchildpids(padre, &hijos, Int32(hijos.count * MemoryLayout<Int32>.stride)))
        let ahora = Date().timeIntervalSince1970
        return hijos.prefix(max(0, min(n, hijos.count))).contains { h in
            var i = proc_bsdinfo()
            guard h > 0, proc_pidinfo(h, PROC_PIDTBSDINFO, 0, &i, Int32(MemoryLayout<proc_bsdinfo>.stride)) > 0 else { return false }
            let nacio = Double(i.pbi_start_tvsec) + Double(i.pbi_start_tvusec) / 1e6
            return nacio > desde + 0.5 && ahora - nacio >= 2
        }
    }
}
