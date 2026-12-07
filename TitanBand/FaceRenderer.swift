import SwiftUI

/// Draws one frame of the face: a smoked-glass ring with emissive light markers
/// around a deep black dial, a glowing energy core and floating light-shard hands.
/// Proportions follow the reference: the dial is about 62% of the ring's diameter.
struct FaceRenderer {
    let date: Date
    /// When the face appeared: the hands spring from 12 to the current time.
    let wakeStart: Date
    /// Last tap: fires the activation (beams, flare, wavefront).
    let tapStart: Date?
    let theme: Theme
    let dimmed: Bool

    private static let particles: [(r: Double, a: Double, v: Double, s: Double, o: Double)] = (0..<46).map { i in
        (0.14 + rnd(i) * 0.8, rnd(i + 99) * 360, (rnd(i + 7) - 0.5) * 6, 0.4 + rnd(i + 3) * 0.8, 0.1 + rnd(i + 5) * 0.35)
    }

    func draw(in ctx: inout GraphicsContext, size: CGSize) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let R = min(size.width, size.height) / 2 - 1
        let dialR = R * 0.62
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)

        let comps = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond, .weekday, .day], from: date)
        let hour24 = comps.hour ?? 0
        let minute = comps.minute ?? 0
        let sec = Double(comps.second ?? 0) + Double(comps.nanosecond ?? 0) / 1e9

        let s = dimmed ? 0 : springRemaining(date.timeIntervalSince(wakeStart), response: 0.7, damping: 0.82)
        let hourA = (Double(hour24 % 12) + Double(minute) / 60 + sec / 3600) * 30 * (1 - s) - 90
        let minA = (Double(minute) + sec / 60) * 6 * (1 - s) - 90
        let secA = sec * 6 - 90
        let act = dimmed ? nil : activation(minute: minute, sec: sec)
        let flash = act.map { $0 < 0.08 ? $0 / 0.08 : exp(-($0 - 0.08) * 4) } ?? 0

        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
        drawRing(&ctx, c: c, R: R, dialR: dialR, t: t, act: act)
        drawDial(&ctx, c: c, R: R, dialR: dialR, t: t, secA: secA)
        drawReadouts(&ctx, c: c, R: R, dialR: dialR, hour: hour24, minute: minute,
                     weekday: comps.weekday ?? 1, day: comps.day ?? 1)
        if let p = act { drawActivation(&ctx, c: c, R: R, dialR: dialR, p: p, flash: flash) }
        drawShard(&ctx, c: c, angle: hourA, from: R * 0.13, to: R * 0.4, width: R * 0.055, flash: flash)
        drawShard(&ctx, c: c, angle: minA, from: R * 0.13, to: R * 0.57, width: R * 0.038, flash: flash)
        drawCore(&ctx, c: c, R: R, t: t, flash: flash)
    }

    // MARK: - Ring

    private func drawRing(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, dialR: CGFloat, t: Double, act: Double?) {
        var ring = Path(ellipseIn: square(c, R))
        ring.addEllipse(in: square(c, dialR))
        let eo = FillStyle(eoFill: true)

        if !dimmed {
            // Smoked glass, darkest mid-way through its thickness
            ctx.fill(ring, with: .radialGradient(
                Gradient(stops: [.init(color: theme.glass, location: 0),
                                 .init(color: Color(hex: 0x05050A), location: 0.55),
                                 .init(color: theme.glass, location: 1)]),
                center: c, startRadius: dialR, endRadius: R), style: eo)
            // Faint refraction sheen drifting through the glass
            ctx.fill(ring, with: .conicGradient(
                Gradient(stops: [.init(color: .clear, location: 0),
                                 .init(color: .white.opacity(0.045), location: 0.12),
                                 .init(color: .clear, location: 0.25),
                                 .init(color: .clear, location: 0.62),
                                 .init(color: theme.trim.opacity(0.035), location: 0.7),
                                 .init(color: .clear, location: 0.8),
                                 .init(color: .clear, location: 1)]),
                center: c, angle: .degrees(t * 4)), style: eo)
        }

        // Hairlines and micro ticks
        ctx.stroke(Path(ellipseIn: square(c, R - 0.5)), with: .color(theme.trim.opacity(dimmed ? 0.15 : 0.28)), lineWidth: 0.5)
        var micro = Path()
        for i in 0..<120 {
            let a = Double(i) * 3
            micro.move(to: pt(c, R * 0.955, a))
            micro.addLine(to: pt(c, R * (i % 5 == 0 ? 0.99 : 0.975), a))
        }
        ctx.stroke(micro, with: .color(.white.opacity(dimmed ? 0.12 : 0.22)), lineWidth: 0.4)
        ctx.stroke(Path(ellipseIn: square(c, R * 0.9)), with: .color(.white.opacity(dimmed ? 0.05 : 0.08)), lineWidth: 0.4)

        // Sixteen emissive markers; a scanner light passes under the glass every 8 s
        let scan = (t * 45).truncatingRemainder(dividingBy: 360) - 90
        for i in 0..<16 {
            let a = -90 + Double(i) * 22.5
            var d = (scan - a).truncatingRemainder(dividingBy: 360)
            if d < 0 { d += 360 }
            d = min(d, 360 - d)
            var level = dimmed ? 0.35 : 0.62 + 0.38 * max(0, 1 - d / 25)
            if let p = act {
                let k = p * 2.2 * 16
                level = min(1, level + 0.8 * max(0, 1 - abs(k - Double(i)) / 2.5))
            }
            let major = i % 4 == 0
            var bar = Path()
            bar.move(to: pt(c, R * (major ? 0.7 : 0.73), a))
            bar.addLine(to: pt(c, R * (major ? 0.87 : 0.84), a))
            let style = StrokeStyle(lineWidth: major ? 2.2 : 1.5, lineCap: .round)
            emit(ctx) { $0.stroke(bar, with: .color(.white.opacity(level)), style: style) }

            let dot = pt(c, R * 0.785, a + 11.25)
            ctx.fill(Path(ellipseIn: CGRect(x: dot.x - 0.8, y: dot.y - 0.8, width: 1.6, height: 1.6)),
                     with: .color(.white.opacity(dimmed ? 0.2 : 0.32)))
        }
        if !dimmed {
            let glint = arc(c, R * 0.9, scan - 6, scan + 6)
            emit(ctx, blurs: [(3, 0.6)]) {
                $0.stroke(glint, with: .color(theme.trim.opacity(0.35)), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
            }
        }
        // Bright inner edge where the dial falls away
        let edge = Path(ellipseIn: square(c, dialR))
        emit(ctx, blurs: [(2, 0.5)]) { $0.stroke(edge, with: .color(theme.trim.opacity(dimmed ? 0.25 : 0.55)), lineWidth: 0.7) }
    }

    // MARK: - Dial

    private func drawDial(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, dialR: CGFloat, t: Double, secA: Double) {
        let dial = Path(ellipseIn: square(c, dialR))
        if !dimmed {
            ctx.fill(dial, with: .radialGradient(
                Gradient(stops: [.init(color: theme.core.opacity(0.07), location: 0),
                                 .init(color: .clear, location: 0.5),
                                 .init(color: .black.opacity(0.6), location: 1)]),
                center: c, startRadius: 0, endRadius: dialR))
            for k in [0.3, 0.5, 0.72] {
                ctx.stroke(Path(ellipseIn: square(c, dialR * k)), with: .color(.white.opacity(0.04)), lineWidth: 0.4)
            }
            var grid = Path()
            for i in 0..<12 {
                grid.move(to: pt(c, dialR * 0.2, Double(i) * 30))
                grid.addLine(to: pt(c, dialR * 0.86, Double(i) * 30))
            }
            ctx.stroke(grid, with: .color(.white.opacity(0.035)), lineWidth: 0.4)

            // Particles drifting at different depths
            var field = ctx
            field.clip(to: Path(ellipseIn: square(c, dialR - 1)))
            for q in Self.particles {
                let p = pt(c, dialR * q.r, q.a + t * q.v)
                let r = q.s * 0.6
                field.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                           with: .color(theme.hot.opacity(q.o * (0.6 + 0.4 * sin(t * 0.7 + q.a)))))
            }
        }

        var track = Path()
        for i in 0..<60 {
            let a = Double(i) * 6
            track.move(to: pt(c, dialR * (i % 5 == 0 ? 0.89 : 0.93), a))
            track.addLine(to: pt(c, dialR * 0.96, a))
        }
        ctx.stroke(track, with: .color(.white.opacity(dimmed ? 0.18 : 0.3)), lineWidth: 0.45)

        // Seconds bead running along the inner edge
        guard !dimmed else { return }
        for k in 0..<10 {
            ctx.stroke(arc(c, dialR, secA - Double(k + 1) * 2.5, secA - Double(k) * 2.5),
                       with: .color(theme.hot.opacity(0.5 * (1 - Double(k) / 10))),
                       style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        }
        let b = pt(c, dialR, secA)
        let bead = Path(ellipseIn: CGRect(x: b.x - 1.5, y: b.y - 1.5, width: 3, height: 3))
        emit(ctx, blurs: [(3, 1), (7, 0.6)]) { $0.fill(bead, with: .color(theme.hot)) }
    }

    private func drawReadouts(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, dialR: CGFloat,
                              hour: Int, minute: Int, weekday: Int, day: Int) {
        ctx.draw(Text(String(format: "%02d:%02d", hour, minute))
                    .font(.system(size: R * 0.085, weight: .light, design: .monospaced))
                    .foregroundColor(.white.opacity(dimmed ? 0.45 : 0.7)),
                 at: CGPoint(x: c.x, y: c.y + dialR * 0.55), anchor: .center)
        guard !dimmed else { return }
        let days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        ctx.draw(Text("\(days[(weekday - 1) % 7]) \(String(format: "%02d", day))")
                    .font(.system(size: R * 0.055, weight: .regular, design: .monospaced))
                    .foregroundColor(theme.core.opacity(0.75)),
                 at: CGPoint(x: c.x, y: c.y - dialR * 0.55), anchor: .center)
    }

    // MARK: - Activation

    private func drawActivation(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, dialR: CGFloat, p: Double, flash: Double) {
        let reach = R * 2.2 * easeOut(min(1, p * 3.5))
        let fade = pow(1 - p, 1.5)
        let beams: [(Double, Color, CGFloat)] = [(-62, .white, 0.8), (-20, theme.warm, 1.6), (28, .white, 0.6),
                                                  (121, .white, 0.9), (207, theme.warm, 1.3)]
        for (a, col, w) in beams {
            let end = pt(c, reach, a - 90)
            var line = Path()
            line.move(to: c)
            line.addLine(to: end)
            let shade = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [col.opacity(fade), col.opacity(0)]), startPoint: c, endPoint: end)
            emit(ctx, blurs: [(2, 0.8), (6, 0.5)]) {
                $0.stroke(line, with: shade, style: StrokeStyle(lineWidth: w, lineCap: .round))
            }
        }
        // Anamorphic lens flare
        var flare = Path()
        flare.move(to: CGPoint(x: c.x - R * 1.1, y: c.y))
        flare.addLine(to: CGPoint(x: c.x + R * 1.1, y: c.y))
        let flareShade = GraphicsContext.Shading.linearGradient(
            Gradient(colors: [theme.warm.opacity(0), theme.hot.opacity(0.8 * flash), theme.warm.opacity(0)]),
            startPoint: CGPoint(x: c.x - R, y: c.y), endPoint: CGPoint(x: c.x + R, y: c.y))
        emit(ctx, blurs: [(3, 0.8)]) { $0.stroke(flare, with: flareShade, lineWidth: 1) }

        // Wavefront with chromatic fringes
        let wr = dialR * 0.2 + CGFloat(easeOut(p)) * R * 1.1
        let wa = (1 - p) * 0.7
        var light = ctx
        light.blendMode = .plusLighter
        light.stroke(Path(ellipseIn: square(CGPoint(x: c.x - 0.8, y: c.y), wr)),
                     with: .color(Color(red: 1, green: 0.24, blue: 0.24).opacity(wa * 0.6)), lineWidth: 0.8)
        light.stroke(Path(ellipseIn: square(CGPoint(x: c.x + 0.8, y: c.y), wr)),
                     with: .color(Color(red: 0.24, green: 0.63, blue: 1).opacity(wa * 0.6)), lineWidth: 0.8)
        light.stroke(Path(ellipseIn: square(c, wr)), with: .color(.white.opacity(wa)), lineWidth: 0.7)
    }

    // MARK: - Hands and core

    /// A hand as a floating, tapered shard of light that starts clear of the core.
    private func drawShard(_ ctx: inout GraphicsContext, c: CGPoint, angle: Double,
                           from: CGFloat, to: CGFloat, width w: CGFloat, flash: Double) {
        let a = angle * .pi / 180
        let nx = CGFloat(-sin(a)), ny = CGFloat(cos(a))
        let b = pt(c, from, angle), tip = pt(c, to, angle)
        var shard = Path()
        shard.move(to: CGPoint(x: b.x + nx * w / 2, y: b.y + ny * w / 2))
        shard.addLine(to: tip)
        shard.addLine(to: CGPoint(x: b.x - nx * w / 2, y: b.y - ny * w / 2))
        shard.closeSubpath()

        if dimmed {
            ctx.stroke(shard, with: .color(theme.core.opacity(0.55)), lineWidth: 0.8)
            return
        }
        let fill = GraphicsContext.Shading.linearGradient(
            Gradient(stops: [.init(color: theme.core.opacity(0.55), location: 0),
                             .init(color: theme.core, location: 0.7),
                             .init(color: theme.hot, location: 1)]),
            startPoint: b, endPoint: tip)
        emit(ctx, blurs: [(2, 0.9), (7, 0.55 + flash * 0.6)]) { $0.fill(shard, with: fill) }
        var spine = Path()
        spine.move(to: b)
        spine.addLine(to: tip)
        ctx.stroke(spine, with: .color(theme.hot.opacity(0.85)), lineWidth: 0.5)
    }

    private func drawCore(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, t: Double, flash: Double) {
        if dimmed {
            ctx.stroke(Path(ellipseIn: square(c, R * 0.07)), with: .color(theme.core.opacity(0.5)), lineWidth: 0.8)
            ctx.fill(Path(ellipseIn: square(c, R * 0.025)), with: .color(theme.core.opacity(0.5)))
            return
        }
        let pulse = 0.5 + 0.5 * sin(t * 1.6)
        var light = ctx
        light.blendMode = .plusLighter
        light.fill(Path(ellipseIn: square(c, R * 0.45)), with: .radialGradient(
            Gradient(colors: [theme.core.opacity(0.35 + 0.15 * pulse + flash * 0.5), theme.core.opacity(0)]),
            center: c, startRadius: 0, endRadius: R * (0.22 + flash * 0.2)))

        // Counter-rotating rings
        ctx.stroke(Path(ellipseIn: square(c, R * 0.115)), with: .color(theme.core.opacity(0.55)),
                   style: StrokeStyle(lineWidth: 0.7, dash: [1.2, 2.6], dashPhase: CGFloat(-t * 6)))
        var ticks = Path()
        for i in 0..<24 {
            let a = Double(i) * 15 - t * 10
            ticks.move(to: pt(c, R * 0.135, a))
            ticks.addLine(to: pt(c, R * (i % 6 == 0 ? 0.155 : 0.145), a))
        }
        ctx.stroke(ticks, with: .color(theme.core.opacity(0.45)), lineWidth: 0.5)

        let ring = Path(ellipseIn: square(c, R * 0.08))
        emit(ctx, blurs: [(2, 0.8), (5, 0.5)]) { $0.stroke(ring, with: .color(theme.core.opacity(0.95)), lineWidth: 1.1) }
        let coreR = R * (0.045 + 0.004 * pulse)
        let core = Path(ellipseIn: square(c, coreR))
        let shade = GraphicsContext.Shading.radialGradient(
            Gradient(stops: [.init(color: .white, location: 0),
                             .init(color: theme.hot, location: 0.45),
                             .init(color: theme.core.opacity(0.9), location: 1)]),
            center: c, startRadius: 0, endRadius: R * 0.05)
        emit(ctx, blurs: [(3, 1), (9, min(1, 0.7 + flash))]) { $0.fill(core, with: shade) }
    }

    // MARK: - Light

    /// Draws a shape, then adds blurred copies on top so it reads as emitted light (bloom).
    private func emit(_ ctx: GraphicsContext, blurs: [(CGFloat, Double)] = [(2, 0.9), (6, 0.5)],
                      _ draw: (inout GraphicsContext) -> Void) {
        var base = ctx
        draw(&base)
        guard !dimmed else { return }
        for (radius, alpha) in blurs {
            var bloom = ctx
            bloom.blendMode = .plusLighter
            bloom.opacity = alpha
            bloom.addFilter(.blur(radius: radius))
            draw(&bloom)
        }
    }

    // MARK: - Motion

    /// Fraction of the distance still to travel for a spring released from rest.
    private func springRemaining(_ t: Double, response: Double, damping z: Double) -> Double {
        guard t > 0 else { return 1 }
        guard t < 4 else { return 0 }
        let w = 2 * .pi / response
        let wd = w * sqrt(1 - z * z)
        return exp(-z * w * t) * (cos(wd * t) + z / sqrt(1 - z * z) * sin(wd * t))
    }

    /// Progress (0...1) of the activation, from a tap or the top of each hour.
    private func activation(minute: Int, sec: Double) -> Double? {
        let duration = 1.8
        if let start = tapStart {
            let p = date.timeIntervalSince(start) / duration
            if p >= 0 && p < 1 { return p }
        }
        if minute == 0 && sec < duration { return sec / duration }
        return nil
    }

    // MARK: - Helpers

    private func square(_ c: CGPoint, _ r: CGFloat) -> CGRect {
        CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
    }

    private func pt(_ c: CGPoint, _ r: CGFloat, _ deg: Double) -> CGPoint {
        let a = deg * .pi / 180
        return CGPoint(x: c.x + r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a)))
    }

    private func arc(_ c: CGPoint, _ r: CGFloat, _ a0: Double, _ a1: Double) -> Path {
        var p = Path()
        let steps = max(2, Int(abs(a1 - a0) / 2))
        for i in 0...steps {
            let q = pt(c, r, a0 + (a1 - a0) * Double(i) / Double(steps))
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        return p
    }

    private func easeOut(_ x: Double) -> Double { 1 - pow(1 - x, 3) }

    private static func rnd(_ i: Int) -> Double {
        let x = sin(Double(i) * 12.9898) * 43758.5453
        return x - floor(x)
    }
}
