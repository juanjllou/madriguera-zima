// Lo corre Claude Code en cada paso. Lee el evento, se queda con el nombre de la carpeta y el estado, y se lo pasa a la app.
// No guarda nada, no usa internet y siempre termina bien: nunca detiene a Claude.
import Foundation
import MadrigueraCore

let ahora = Date().timeIntervalSince1970

func proceso(_ p: Int32) -> (padre: Int32, terminal: Bool)? {
    var i = kinfo_proc(), n = MemoryLayout<kinfo_proc>.stride, m: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, p]
    guard sysctl(&m, 4, &i, &n, nil, 0) == 0, n > 0 else { return nil }
    return (i.kp_eproc.e_ppid, i.kp_eproc.e_tdev != -1)
}

let datos = FileHandle.standardInput.readDataToEndOfFile()
// aviso ← sh ← claude ← zsh ← … ← Terminal
var pids: [Int32] = [], p = proceso(getppid())?.padre ?? 0
let conTerminal = proceso(p)?.terminal ?? false
while p > 1, pids.count < 12 { pids.append(p); p = proceso(p)?.padre ?? 0 }
// Los trabajos automáticos (sin ventana de terminal) no son tuyos para atender: no se muestran.
if conTerminal || ProcessInfo.processInfo.environment["MADRIGUERA_TODO"] != nil,
   let a = Aviso(hook: datos, pids: pids, hora: ahora) { Buzon.mandar(a) }
exit(0)
