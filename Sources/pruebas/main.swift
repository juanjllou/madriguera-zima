import Foundation
import MadrigueraCore

var bien = 0, mal = 0
func es<T: Equatable>(_ a: T, _ b: T, _ que: String) {
    if a == b { bien += 1 } else { mal += 1; print("FALLA \(que): \(a) ≠ \(b)") }
}
func av(_ e: String, _ h: Double, _ s: String = "s", t: String? = nil, n: String? = nil, ag: Bool = false, p: [Int32] = [9]) -> Aviso {
    Aviso(evento: e, sesion: s, proyecto: "tienda", herramienta: t, tipo: n, agente: ag, pids: p, hora: h)
}
func est(_ t: Tablero, _ s: String = "s") -> Estado? { t.sesiones[s]?.estado }

do { // lo privado no sale
    let j = #"{"hook_event_name":"PreToolUse","session_id":"abc","cwd":"/Users/ana/clientes/tienda","tool_name":"Bash","tool_input":{"command":"SECRETO"},"prompt":"SECRETO"}"#
    let a = Aviso(hook: Data(j.utf8), pids: [1, 2], hora: 5)!
    let s = String(data: try! JSONEncoder().encode(a), encoding: .utf8)!
    es(s.contains("SECRETO"), false, "no manda comandos ni lo que escribiste")
    es(s.contains("ana"), false, "no manda la ruta")
    es(a.proyecto, "tienda", "nombre de carpeta")
    func nombre(_ c: String) -> String? { Aviso(hook: Data(#"{"hook_event_name":"Stop","session_id":"a","cwd":"\#(c)"}"#.utf8), pids: [], hora: 0, casa: "/Users/ana")?.proyecto }
    es(nombre("/Users/ana"), "Claude", "la carpeta personal no muestra tu usuario"); es(nombre("/Users/ana/ana"), "ana", "una carpeta que se llama igual sí"); es(nombre("/"), "Claude", "sin carpeta")
    es(Aviso(hook: Data("roto".utf8), pids: [], hora: 0) == nil, true, "json roto")
}
do { // la pestaña exacta: /dev/ttysNNN de un programa con terminal, nada para los demás
    es(Procesos.terminal(1), nil, "un programa sin terminal"); es(Procesos.terminal(-5), nil, "un programa que no existe")
    let p = Process(), dentro = Pipe(), fuera = Pipe()          // script abre una terminal de verdad
    p.executableURL = URL(fileURLWithPath: "/usr/bin/script"); p.arguments = ["-q", "/dev/null", "/bin/sh", "-c", "echo $$ $(tty); sleep 3"]
    p.standardInput = dentro; p.standardOutput = fuera
    try! p.run()
    let l = String(data: fuera.fileHandleForReading.availableData, encoding: .utf8)!.replacingOccurrences(of: "^D\u{8}\u{8}", with: "").split(whereSeparator: { $0.isWhitespace })
    es(l.count, 2, "la terminal de prueba contestó")
    if l.count == 2 { es(Procesos.terminal(Int32(l[0]) ?? 0), String(l[1]), "la terminal de un programa") }
    p.terminate()
}
do { // turno normal
    var t = Tablero()
    es(t.recibir(av("SessionStart", 0)), nil, "abrir no anuncia"); es(t.orden.count, 0, "abrir no la muestra")
    _ = t.recibir(av("UserPromptSubmit", 10)); es(est(t), .trabajando, "trabaja")
    _ = t.recibir(av("PreToolUse", 12, t: "Bash")); _ = t.recibir(av("PostToolUse", 13, t: "Bash"))
    let a = t.recibir(av("Stop", 70)); es(a?.estado, .listo, "anuncia listo"); es(a?.segundos, 60, "cuánto tardó")
    _ = t.recibir(av("Notification", 130, n: "idle_prompt")); es(est(t), .listo, "el recordatorio de Claude no cambia nada")
    t.visto("s"); es(est(t), .quieto, "visto")
}
do { // turno corto no molesta
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 0)); es(t.recibir(av("Stop", 5)), nil, "corto sin anuncio"); es(est(t), .listo, "corto queda listo")
}
do { // permiso contestado rápido: silencio
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 0)); _ = t.recibir(av("PermissionRequest", 5, t: "Bash"))
    es(t.tic(20), [], "aprobado rápido, comando largo: no llama"); es(est(t), .trabajando, "sigue trabajando")
    _ = t.recibir(av("PostToolUse", 40, t: "Bash")); es(est(t), .trabajando, "sigue")
}
do { // permiso sin contestar: una sola vez
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 1)); _ = t.recibir(av("PermissionRequest", 5, t: "Bash"))
    es(t.recibir(av("Notification", 11, n: "permission_prompt"))?.estado, .llama(.permiso), "llama"); es(t.tic(12), [], "no repite")
    es(t.recibir(av("Notification", 13, n: "permission_prompt")), nil, "otra notificación no repite")
    _ = t.recibir(av("PostToolUse", 40, t: "Bash")); es(est(t), .trabajando, "vuelve a trabajar")
    es(t.recibir(av("Stop", 60))?.segundos, 59, "el turno cuenta desde el principio")
}
do { // pregunta
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 0)); _ = t.recibir(av("PreToolUse", 5, t: "AskUserQuestion"))
    _ = t.recibir(av("PermissionRequest", 5.1, t: "AskUserQuestion"))
    es(t.tic(9).map(\.estado), [.llama(.pregunta)], "es pregunta, no permiso")
}
do { // aprobado después de llamar: vuelve a trabajar sin esperar a que el comando termine
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 0)); _ = t.recibir(av("Notification", 8, n: "permission_prompt"))
    _ = t.tic(10, ocupado: { _, _ in false }); es(est(t), .llama(.permiso), "sigue esperando")
    _ = t.tic(12, ocupado: { p, d in p == 9 && d == 8 }); es(est(t), .trabajando, "aprobado")
}
do { // permiso negado: Claude sigue o para
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 0)); _ = t.recibir(av("Notification", 11, n: "permission_prompt"))
    _ = t.recibir(av("Stop", 12)); es(est(t), .listo, "negado y terminado"); es(t.tic(30), [], "sin llamada fantasma")
}
do { // ayudantes de fondo
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 0)); _ = t.recibir(av("Stop", 30))
    _ = t.recibir(av("PreToolUse", 31, t: "Read", ag: true)); _ = t.recibir(av("PostToolUse", 32, t: "Read", ag: true))
    es(est(t), .listo, "un ayudante no revive el turno")
    es(t.recibir(av("Notification", 39, n: "permission_prompt"))?.estado, .llama(.permiso), "pero sí puede necesitarte")
}
do { // error, Esc, cierre, muerte y orden
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 0)); es(t.recibir(av("StopFailure", 2))?.estado, .error, "error siempre avisa")
    _ = t.recibir(av("UserPromptSubmit", 3)); _ = t.recibir(av("Interrupt", 4)); es(est(t), .quieto, "Esc"); es(t.orden.count, 0, "Esc no se muestra")
    _ = t.recibir(av("UserPromptSubmit", 5)); es(t.recibir(av("Stop", 4)), nil, "llegó tarde"); es(est(t), .trabajando, "tarde no cuenta")
    _ = t.recibir(av("UserPromptSubmit", 6, "b", p: [7])); _ = t.recibir(av("Notification", 7, "b", n: "permission_prompt", p: [7]))
    es(t.orden.map(\.id), ["b", "s"], "primero quien te necesita")
    _ = t.tic(8, vivo: { $0 != 7 }); es(t.orden.map(\.id), ["s"], "terminal cerrada a la fuerza")
    _ = t.recibir(av("SessionEnd", 9)); es(t.sesiones.count, 0, "cerrada")
}
do { // el «listo» no se queda para siempre
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 0)); _ = t.recibir(av("Stop", 30)); _ = t.tic(700); es(t.orden.count, 0, "olvida")
}
do { // textos
    es(Textos.reloj(252), "4:12", "reloj"); es(Textos.reloj(3700), "1:01:40", "reloj con horas")
    es(Textos.duracion(59), "59 s", "s"); es(Textos.duracion(120), "2 min", "min"); es(Textos.duracion(252), "4 min 12 s", "min y s"); es(Textos.duracion(3900), "1 h 5 min", "h")
    es(Textos.voz(.listo, "mi-tienda_web"), "Listo, ya terminé en mi tienda web.", "voz"); es(Textos.voz(.trabajando, "x"), nil, "trabajando calla")
}
do { // programas de verdad
    let desde = Date().timeIntervalSince1970 - 0.6, yo = getpid()
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sleep"); p.arguments = ["5"]; try! p.run()
    es(Procesos.hijoNuevo(yo, desde), false, "recién abierto todavía no cuenta")
    Thread.sleep(forTimeInterval: 2.1)
    es(Procesos.hijoNuevo(yo, desde), true, "programa corriendo"); es(Procesos.hijoNuevo(yo, desde + 60), false, "uno viejo no cuenta")
    es(Procesos.vivo(p.processIdentifier), true, "vivo"); p.terminate()
}
do { // un ayudante de fondo trabaja mientras Claude te espera: el aviso no se borra
    var t = Tablero(); _ = t.recibir(av("UserPromptSubmit", 0)); _ = t.recibir(av("PreToolUse", 5, t: "AskUserQuestion"))
    _ = t.recibir(av("PostToolUse", 6, t: "Read", ag: true)); es(t.tic(9).map(\.estado), [.llama(.pregunta)], "la pregunta sigue aunque el ayudante trabaje")
    _ = t.recibir(av("PostToolUse", 10, t: "Read", ag: true)); es(est(t), .llama(.pregunta), "pregunta sin contestar")
    _ = t.recibir(av("PostToolUse", 11, t: "AskUserQuestion")); es(est(t), .trabajando, "contestada")
    _ = t.recibir(av("PermissionRequest", 20, t: "Bash")); _ = t.recibir(av("PostToolUse", 22, t: "Read", ag: true)); _ = t.recibir(av("Notification", 26, n: "permission_prompt"))
    _ = t.recibir(av("PostToolUse", 27, t: "Read", ag: true)); es(est(t), .llama(.permiso), "permiso sin contestar")
    _ = t.recibir(av("PostToolUse", 28, t: "Bash")); es(est(t), .trabajando, "permiso dado")
    _ = t.recibir(av("PermissionRequest", 30, t: "Bash", ag: true)); _ = t.recibir(av("Notification", 36, n: "permission_prompt"))
    _ = t.recibir(av("PostToolUse", 37, t: "Read")); es(est(t), .llama(.permiso), "lo pidió el ayudante")
    _ = t.recibir(av("PostToolUse", 38, t: "Bash", ag: true)); es(est(t), .trabajando, "permiso dado al ayudante")
}
do { // si el buzón no se puede abrir, no deja archivos abiertos
    let antes = ProcessInfo.processInfo.environment["MADRIGUERA_CARPETA"], c = NSTemporaryDirectory() + "mad-malo-\(getpid())"
    try! FileManager.default.createDirectory(atPath: c + "/buzon/lleno", withIntermediateDirectories: true); setenv("MADRIGUERA_CARPETA", c, 1)
    func abiertos() -> Int { (0..<256).filter { fcntl($0, F_GETFD) != -1 }.count }
    let n = abiertos(); for _ in 0..<5 { es(Buzon.abrir { _ in } == nil, true, "no abre") }; es(abiertos(), n, "sin fugas")
    try? FileManager.default.removeItem(atPath: c); if let antes { setenv("MADRIGUERA_CARPETA", antes, 1) } else { unsetenv("MADRIGUERA_CARPETA") }
}
do { // buzón de verdad
    let c = NSTemporaryDirectory() + "mad-\(getpid())"; setenv("MADRIGUERA_CARPETA", c, 1)
    Buzon.mandar(av("Stop", 1)); bien += 1            // sin nadie escuchando no falla ni espera
    var llego: [String] = []
    let f = Buzon.abrir { llego.append($0.evento) }
    es(f != nil, true, "abre"); es(Buzon.abrir { _ in } == nil, true, "segunda copia no abre")
    for i in 0..<20 { Buzon.mandar(av("E\(i)", 1)) }
    RunLoop.main.run(until: Date().addingTimeInterval(0.4)); es(llego.count, 20, "llegan todos")
    let m = (try? FileManager.default.attributesOfItem(atPath: c + "/buzon")[.posixPermissions]) as? Int
    es(m, 0o600, "solo tú puedes escribirle"); f?.cancel(); try? FileManager.default.removeItem(atPath: c)
}
print(mal == 0 ? "OK: \(bien) pruebas" : "\(mal) fallas, \(bien) bien"); exit(mal == 0 ? 0 : 1)
