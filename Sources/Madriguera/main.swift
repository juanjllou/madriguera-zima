import AppKit
import SwiftUI
import MadrigueraCore

final class Ventana: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class App: NSObject, NSApplicationDelegate {
    let m = Modelo()
    var v: Ventana!, buzon: DispatchSourceRead?, reloj: Timer?, icono: NSStatusItem!
    var encoge: DispatchWorkItem?

    func applicationDidFinishLaunching(_ n: Notification) {
        buzon = Buzon.abrir { [weak self] a in self?.m.recibir(a); self?.acomodar() }
        guard buzon != nil else { NSApp.terminate(nil); return }        // ya hay una abierta
        v = Ventana(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        v.isOpaque = false; v.backgroundColor = .clear; v.hasShadow = false
        v.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        v.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        v.contentView = NSHostingView(rootView: Vista(m: m))
        acomodar(); v.orderFrontRegardless()
        reloj = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.latido() }
        RunLoop.main.add(reloj!, forMode: .common)
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in self?.acomodar() }
        icono = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        icono.button?.image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "Madriguera")
        let menu = NSMenu()
        menu.addItem(withTitle: "Probar la voz", action: #selector(probar), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Cambiar animal, nombre y voz…", action: #selector(carpeta), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Cerrar Madriguera", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        icono.menu = menu
    }

    @objc func probar() { m.hablar("Hola, soy \(m.config.nombre). Te aviso cuando Claude te necesite.", prueba: true) }
    @objc func carpeta() { if !FileManager.default.fileExists(atPath: Config.archivo.path) { m.config.guardar() }; NSWorkspace.shared.open(Buzon.carpeta) }

    private var cuenta = 0
    func latido() {
        cuenta += 1
        if cuenta % 4 == 0 { m.tic() }
        // El cursor se mira aquí para no pedir permisos de accesibilidad.
        let p = NSEvent.mouseLocation, z = Vista.medida(m), f = v.frame
        let zona = CGRect(x: f.midX - z.width / 2, y: f.maxY - z.height, width: z.width, height: z.height + 2)
        let dentro = zona.contains(p) && NSEvent.pressedMouseButtons == 0
        if dentro != m.encima, dentro || !zona.contains(p) { m.encima = dentro }
        acomodar()
    }

    /// La ventana mide lo mismo que lo que se ve: así no tapa los menús ni roba clics.
    func acomodar() {
        let s = NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main ?? NSScreen.screens[0]
        let muesca: CGFloat, barra: CGFloat
        if s.safeAreaInsets.top > 0, let i = s.auxiliaryTopLeftArea, let d = s.auxiliaryTopRightArea { muesca = d.minX - i.maxX; barra = s.safeAreaInsets.top }
        else { muesca = 60; barra = NSStatusBar.system.thickness }
        if m.muesca != muesca { m.muesca = muesca }; if m.barra != barra { m.barra = barra }
        let z = Vista.medida(m)
        let f = CGRect(x: s.frame.midX - z.width / 2, y: s.frame.maxY - z.height, width: z.width, height: z.height)
        if v.frame == f { encoge?.cancel(); encoge = nil; return }
        if f.width >= v.frame.width && f.height >= v.frame.height { encoge?.cancel(); encoge = nil; v.setFrame(f, display: true) }
        else if encoge == nil {           // al cerrar, primero termina la animación
            let w = DispatchWorkItem { [weak self] in guard let self else { return }; self.encoge = nil
                let z = Vista.medida(self.m); self.v.setFrame(CGRect(x: s.frame.midX - z.width / 2, y: s.frame.maxY - z.height, width: z.width, height: z.height), display: true) }
            encoge = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: w)
        }
    }
}

/// Fotos de cada estado sin abrir la app: Madriguera --fotos <carpeta>
@MainActor func fotos(_ carpeta: String) {
    let h = Date().timeIntervalSince1970
    func a(_ e: String, _ s: String, _ p: String, _ d: Double, _ n: String? = nil) -> Aviso { Aviso(evento: e, sesion: s, proyecto: p, tipo: n, hora: h - d) }
    var casos: [(String, Modelo)] = []
    func caso(_ n: String, _ av: [Aviso], encima: Bool = false, mudo: Bool = true) {
        let m = Modelo(); m.config = Config(); m.config.callado = true; m.muesca = 179; m.barra = 32
        for x in av { m.recibir(x) }
        if encima { m.anuncio = nil; m.encima = true }
        if n.hasPrefix("cerrada") { m.anuncio = nil }
        casos.append((n, m))
    }
    let t = [a("UserPromptSubmit", "1", "tienda-de-tortas", 252)]
    caso("cerrada-dormida", []); caso("cerrada-trabaja", t)
    caso("cerrada-llama", t + [a("Notification", "1", "tienda-de-tortas", 2, "permission_prompt")]); caso("cerrada-listo", t + [a("Stop", "1", "tienda-de-tortas", 1)])
    caso("abierta-llama", t + [a("Notification", "1", "tienda-de-tortas", 0, "permission_prompt")]); caso("abierta-listo", t + [a("Stop", "1", "tienda-de-tortas", 0)])
    caso("abierta-error", t + [a("StopFailure", "1", "tienda-de-tortas", 0)]); caso("abierta-durmiendo", [], encima: true)
    caso("abierta-lista", t + [a("UserPromptSubmit", "2", "pagina-web", 900), a("Notification", "2", "pagina-web", 9, "permission_prompt"), a("UserPromptSubmit", "3", "facturas", 90), a("Stop", "3", "facturas", 5)], encima: true)
    for (n, m) in casos {
        let r = ImageRenderer(content: Vista(m: m, fijo: 1.1).frame(width: 460, height: 210).background(Color(red: 0.55, green: 0.62, blue: 0.7)))
        r.scale = 2
        if let c = r.cgImage { try? NSBitmapImageRep(cgImage: c).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: carpeta + "/" + n + ".png")) }
    }
}

if let i = CommandLine.arguments.firstIndex(of: "--fotos"), CommandLine.arguments.count > i + 1 {
    MainActor.assumeIsolated { fotos(CommandLine.arguments[i + 1]) }; exit(0)
}
let app = NSApplication.shared, d = App()
app.setActivationPolicy(.accessory); app.delegate = d; app.run()
