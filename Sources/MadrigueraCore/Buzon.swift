import Foundation

/// Un buzón local (socket de datagramas) dentro de la carpeta de la app. Solo tu usuario puede escribirle; no abre puertos de red.
public enum Buzon {
    public static var carpeta: URL {
        if let c = ProcessInfo.processInfo.environment["MADRIGUERA_CARPETA"] { return URL(fileURLWithPath: c) }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Madriguera")
    }
    static var ruta: String { carpeta.appendingPathComponent("buzon").path }

    private static func direccion<T>(_ f: (UnsafePointer<sockaddr>, socklen_t) -> T) -> T? {
        var d = sockaddr_un(); d.sun_family = sa_family_t(AF_UNIX)
        let b = Array(ruta.utf8)
        guard b.count < MemoryLayout.size(ofValue: d.sun_path) else { return nil }
        withUnsafeMutableBytes(of: &d.sun_path) { $0.copyBytes(from: b) }
        return withUnsafePointer(to: &d) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { f($0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
    }

    /// Manda y sigue: si la app está cerrada no espera ni se queja.
    public static func mandar(_ a: Aviso) {
        guard let datos = try? JSONEncoder().encode(a) else { return }
        let s = socket(AF_UNIX, SOCK_DGRAM, 0); guard s >= 0 else { return }
        defer { close(s) }
        _ = datos.withUnsafeBytes { p in direccion { sendto(s, p.baseAddress, datos.count, MSG_DONTWAIT, $0, $1) } }
    }

    /// Abre el buzón. nil si ya hay otra copia de la app escuchando o si no se pudo.
    public static func abrir(_ recibir: @escaping (Aviso) -> Void) -> DispatchSourceRead? {
        try? FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let prueba = socket(AF_UNIX, SOCK_DGRAM, 0)
        let ocupado = direccion { connect(prueba, $0, $1) } == 0
        close(prueba)
        guard !ocupado else { return nil }
        unlink(ruta)
        let s = socket(AF_UNIX, SOCK_DGRAM, 0)
        let antes = umask(0o177); let ok = direccion { bind(s, $0, $1) } == 0; umask(antes)
        guard s >= 0, ok else { if s >= 0 { close(s) }; return nil }
        _ = fcntl(s, F_SETFL, O_NONBLOCK)
        let f = DispatchSource.makeReadSource(fileDescriptor: s, queue: .main)
        f.setEventHandler {
            var b = [UInt8](repeating: 0, count: 4096)
            while true {
                let n = recv(s, &b, b.count, 0)
                if n <= 0 { break }
                if let a = try? JSONDecoder().decode(Aviso.self, from: Data(b[0..<n])) { recibir(a) }
            }
        }
        f.setCancelHandler { close(s) }
        f.resume()
        return f
    }
}
