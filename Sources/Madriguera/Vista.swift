import SwiftUI
import MadrigueraCore

let AZUL = Color(red: 0, green: 107/255, blue: 224/255)          // azul Zima
let CIELO = Color(red: 0.42, green: 0.75, blue: 1)
let NOCHE = Color(red: 0.016, green: 0.06, blue: 0.14)
let ALERTA = Color(red: 1, green: 0.66, blue: 0.25)
let VERDE = Color(red: 0.36, green: 0.86, blue: 0.56)

func tono(_ e: Estado) -> Color {
    switch e { case .llama: return ALERTA; case .listo: return VERDE; case .error: return Color(red: 1, green: 0.42, blue: 0.4); default: return CIELO }
}

/// La entrada de la madriguera: nace de la muesca, con las esquinas de arriba hacia afuera.
struct Boca: Shape {
    var abajo: CGFloat, arriba: CGFloat
    var animatableData: AnimatablePair<CGFloat, CGFloat> { get { .init(abajo, arriba) } set { abajo = newValue.first; arriba = newValue.second } }
    func path(in r: CGRect) -> Path {
        var p = Path(); let a = arriba, b = abajo
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.minX + a, y: r.minY + a), control: CGPoint(x: r.minX + a, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + a, y: r.maxY - b))
        p.addQuadCurve(to: CGPoint(x: r.minX + a + b, y: r.maxY), control: CGPoint(x: r.minX + a, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - a - b, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX - a, y: r.maxY - b), control: CGPoint(x: r.maxX - a, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX - a, y: r.minY + a))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.maxX - a, y: r.minY))
        p.closeSubpath(); return p
    }
}

/// El agua del fondo: dos olas que se cruzan.
struct Agua: View {
    let t: Double, nivel: CGFloat, fuerza: CGFloat, adelante: Bool
    var body: some View {
        Canvas { c, z in
            let fase = adelante ? t * 1.5 : -t * 1.1, largo: CGFloat = adelante ? 74 : 98
            func y(_ x: CGFloat) -> CGFloat { z.height - nivel + sin(x / largo * 2 * .pi + fase) * fuerza + sin(x / 31 + fase * 0.7) * fuerza * 0.35 }
            var p = Path(); p.move(to: CGPoint(x: 0, y: z.height)); var l = Path()
            for x in stride(from: CGFloat(0), through: z.width + 3, by: 3) {
                p.addLine(to: CGPoint(x: x, y: y(x))); if x == 0 { l.move(to: CGPoint(x: 0, y: y(0))) } else { l.addLine(to: CGPoint(x: x, y: y(x))) }
            }
            p.addLine(to: CGPoint(x: z.width, y: z.height)); p.closeSubpath()
            c.fill(p, with: .linearGradient(Gradient(colors: adelante ? [AZUL.opacity(0.82), Color(red: 0, green: 0.2, blue: 0.5)] : [AZUL.opacity(0.45), AZUL.opacity(0.3)]),
                                            startPoint: CGPoint(x: 0, y: z.height - nivel), endPoint: CGPoint(x: 0, y: z.height)))
            if adelante { c.stroke(l, with: .color(CIELO.opacity(0.75)), lineWidth: 1.2) }
        }
    }
}

struct Bicho: View {
    let pose: Pose, alto: CGFloat, t: Double
    var body: some View {
        if let i = Animal.fotos[pose] {
            Image(nsImage: i).resizable().interpolation(.high).aspectRatio(contentMode: .fit).frame(height: alto)
                .rotationEffect(.degrees(giro), anchor: .bottom).offset(y: sube)
        }
    }
    private var giro: Double {
        switch pose { case .llama: return sin(t * 7) * 3.2; case .dormido: return sin(t * 0.9) * 1.6; case .listo: return sin(t * 3) * 1.6; default: return sin(t * 1.4) * 0.8 }
    }
    private var sube: CGFloat { CGFloat(sin(t * (pose == .trabajando ? 5 : 1.3)) * (pose == .trabajando ? 0.7 : 1.6)) }
}

struct Vista: View {
    @ObservedObject var m: Modelo
    var fijo: Double? = nil                      // hora fija para sacar fotos de prueba
    static let ala: CGFloat = 66, oreja: CGFloat = 7

    static func medida(_ m: Modelo) -> CGSize {
        if m.abierta {
            let filas = m.anuncio == nil ? min(5, max(1, m.sesiones.count)) : 1
            return CGSize(width: 440, height: m.barra + (m.anuncio == nil ? max(122, CGFloat(filas) * 30 + 58) : 132))
        }
        return CGSize(width: m.muesca + ala * 2 + oreja * 2, height: m.barra)
    }

    var body: some View {
        let z = Self.medida(m)
        TimelineView(.animation(minimumInterval: m.abierta ? 1/30 : 1/12)) { linea in
            let t = fijo ?? linea.date.timeIntervalSinceReferenceDate
            ZStack(alignment: .top) {
                Color.black
                if m.abierta { escenario(t).padding(.top, m.barra).transition(.opacity) } else { pastilla(t).transition(.opacity) }
            }
            .frame(width: z.width, height: z.height)
            .clipShape(Boca(abajo: m.abierta ? 26 : 12, arriba: Self.oreja))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: m.abierta)
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: z.height)
        .environment(\.colorScheme, .dark)
    }

    // MARK: cerrada

    private func pastilla(_ t: Double) -> some View {
        HStack(spacing: 0) {
            ZStack {
                if m.pose == .dormido {
                    Agua(t: t, nivel: 9, fuerza: 1, adelante: false)
                    Bicho(pose: .dormido, alto: 16, t: t).offset(y: 2)
                    Agua(t: t, nivel: 6, fuerza: 1, adelante: true)
                } else {
                    Bicho(pose: m.pose, alto: 86, t: t).frame(width: Self.ala, height: m.barra - 3, alignment: .top).offset(y: 3)
                }
            }
            .frame(width: Self.ala, height: m.barra).clipped()
            .mask(LinearGradient(stops: [.init(color: .black, location: 0.72), .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
            Spacer(minLength: 0)
            derecha(t).frame(width: Self.ala, height: m.barra)
        }
        .padding(.horizontal, Self.oreja)
    }

    @ViewBuilder private func derecha(_ t: Double) -> some View {
        if let s = m.sesiones.first {
            HStack(spacing: 5) {
                switch s.estado {
                case .trabajando:
                    Text(Textos.reloj(ahora - s.inicio)).foregroundColor(CIELO)
                case .llama:
                    Circle().fill(ALERTA).frame(width: 8, height: 8).opacity(0.65 + 0.35 * sin(t * 5)); Text("\(cuantas(s))").foregroundColor(ALERTA)
                case .listo: Image(systemName: "checkmark").foregroundColor(VERDE)
                case .error: Image(systemName: "exclamationmark").foregroundColor(tono(.error))
                case .quieto: EmptyView()
                }
            }
            .font(.system(size: 12, weight: .semibold, design: .rounded)).monospacedDigit()
        } else {
            Text("z z z").font(.system(size: 10, weight: .medium, design: .rounded)).foregroundColor(.white.opacity(0.28 + 0.14 * sin(t * 0.9)))
        }
    }
    private var ahora: Double { Date().timeIntervalSince1970 }
    private func cuantas(_ s: Sesion) -> Int { m.sesiones.filter { if case .llama = $0.estado { return true }; return false }.count }

    // MARK: abierta

    private func escenario(_ t: Double) -> some View {
        ZStack {
            LinearGradient(colors: [.black, NOCHE, Color(red: 0.02, green: 0.13, blue: 0.3)], startPoint: .top, endPoint: .bottom)
            Agua(t: t, nivel: 32, fuerza: 3, adelante: false)
            // El animal va en una capa aparte: su tamaño no mueve el agua ni el texto.
            Color.clear.overlay(alignment: .bottomLeading) {
                if m.pose == .dormido { Bicho(pose: .dormido, alto: 46, t: t).offset(x: 14, y: -9) }
                else { Bicho(pose: m.pose, alto: 196, t: t).frame(width: 150).offset(x: 10, y: 84) }
            }.clipped()
            Agua(t: t, nivel: 21, fuerza: 2.6, adelante: true).allowsHitTesting(false)
            Group { if let a = m.anuncio { aviso(a) } else { lista } }
                .padding(.leading, 172).padding(.trailing, 26).padding(.bottom, m.anuncio == nil ? 34 : 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }

    private func aviso(_ a: Anuncio) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(Textos.titulo(a.estado)).font(.system(size: 22, weight: .bold, design: .rounded)).foregroundColor(tono(a.estado))
            Text(a.proyecto).font(.system(size: 14, weight: .semibold)).foregroundColor(.white).lineLimit(1).truncationMode(.middle)
            HStack(alignment: .firstTextBaseline) {
                Text(Textos.detalle(a.estado, a.segundos)).font(.system(size: 12)).foregroundColor(.white.opacity(0.75)).lineLimit(1)
                Spacer(minLength: 6)
                Button { m.ir(a.sesion) } label: {
                    Text("Ir").font(.system(size: 12, weight: .bold)).foregroundColor(.black).padding(.horizontal, 14).padding(.vertical, 5)
                        .background(Capsule().fill(tono(a.estado)))
                }.buttonStyle(.plain)
            }
        }
    }

    private var lista: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(m.sesiones.isEmpty ? "\(m.config.nombre) está durmiendo" : m.config.nombre)
                    .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(.white)
                Spacer()
                Button { m.callar() } label: { Image(systemName: m.config.callado ? "speaker.slash.fill" : "speaker.wave.2.fill").foregroundColor(.white.opacity(0.7)) }
                    .buttonStyle(.plain).help(m.config.callado ? "Volver a hablar" : "Callar")
            }
            if m.sesiones.isEmpty {
                Text("Se despierta cuando Claude empiece a trabajar.").font(.system(size: 12)).foregroundColor(.white.opacity(0.7)).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(m.sesiones.prefix(5)) { s in
                Button { m.ir(s.id) } label: {
                    HStack(spacing: 8) {
                        Circle().fill(tono(s.estado)).frame(width: 7, height: 7)
                        Text(s.proyecto).font(.system(size: 12, weight: .semibold)).foregroundColor(.white).lineLimit(1).truncationMode(.middle)
                        Spacer(minLength: 6)
                        Text(s.estado == .trabajando ? Textos.reloj(ahora - s.inicio) : Textos.titulo(s.estado))
                            .font(.system(size: 11, weight: .medium, design: .rounded)).monospacedDigit().foregroundColor(tono(s.estado))
                    }.frame(height: 24).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }
    }
}
