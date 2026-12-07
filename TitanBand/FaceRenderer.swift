import SwiftUI

/// Draws one frame of the face. Everything is a pure function of the date
/// plus a couple of animation start times, so it works with TimelineView.
///
/// Layout, outside in: faceted octagonal metal case -> rotating toothed ring
/// (seconds comet runs on it) -> grey dial ring with ticks, date and time
/// plates -> dark core with the yellow energy bolt and swirl.
struct FaceRenderer {
    let date: Date
    let bootStart: Date
    let tapPulseStart: Date?
    let theme: Theme
    let dimmed: Bool
    let battery: Double

    private let ink = Color(hex: 0x16131C)

    func draw(in ctx: inout GraphicsContext, size: CGSize) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let R = min(size.width, size.height) / 2 * 0.98
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 86_400)

        let comps = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond, .weekday, .day], from: date)
        let hour = comps.hour ?? 0
        let minute = comps.minute ?? 0
        let sec = Double(comps.second ?? 0) + Double(comps.nanosecond ?? 0) / 1e9

        let bootElapsed = date.timeIntervalSince(bootStart)
        let boot = dimmed ? 1 : easeOut(clamp(bootElapsed / 1.8))
        let pulse = dimmed ? nil : pulseProgress(minute: minute, sec: sec)
        let spin = pulse.map { easeOut($0) * 360 } ?? 0

        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))

        drawCase(&ctx, c: c, R: R)
        drawToothRing(&ctx, c: c, R: R, t: t, spin: spin, boot: boot)
        if !dimmed { drawSecondsComet(&ctx, c: c, R: R, sec: sec, boot: boot) }
        drawDial(&ctx, c: c, R: R, hour: hour, minute: minute, boot: boot, pulse: pulse)
        drawCore(&ctx, c: c, R: R, t: t, spin: spin, boot: boot, pulse: pulse)
        drawPlates(&ctx, c: c, R: R, hour: hour, minute: minute,
                   weekday: comps.weekday ?? 1, day: comps.day ?? 1, boot: boot)
        if let p = pulse { drawActivation(&ctx, c: c, R: R, t: t, p: p) }
    }

    // MARK: - Case

    private func drawCase(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat) {
        let k = 1 / cos(Double.pi / 8)           // octagon circumradius per unit apothem
        let outer = octagon(c, R * k)
        let inner = octagon(c, R * 0.9 * k)
        let ov = octagonPoints(c, R * k)
        let iv = octagonPoints(c, R * 0.9 * k)
        let fade = dimmed ? 0.35 : 1.0

        ctx.fill(outer, with: .color(theme.metal.opacity(fade)))
        // Bevel facets lit from the top-left
        for i in 0..<8 {
            let j = (i + 1) % 8
            var facet = Path()
            facet.move(to: ov[i]); facet.addLine(to: ov[j])
            facet.addLine(to: iv[j]); facet.addLine(to: iv[i]); facet.closeSubpath()
            let mid = 22.5 + 45 * Double(i) + 22.5
            let light = cos((mid + 135) * .pi / 180)   // 1 = facing the light
            let shade: Color = light > 0 ? .white.opacity(0.28 * light * fade)
                                         : .black.opacity(0.45 * -light * fade)
            ctx.fill(facet, with: .color(shade))
            ctx.stroke(facet, with: .color(.black.opacity(0.35 * fade)), lineWidth: 0.6)
        }
        // Inner plate with a soft metallic gradient
        ctx.fill(inner, with: .linearGradient(
            Gradient(colors: [theme.metal.opacity(fade), theme.metal.opacity(0.55 * fade)]),
            startPoint: CGPoint(x: c.x - R, y: c.y - R), endPoint: CGPoint(x: c.x + R, y: c.y + R)))
        ctx.stroke(outer, with: .color(.white.opacity(0.25 * fade)), lineWidth: 0.8)

        // Screws in the four diagonal corners
        if !dimmed {
            for i in 0..<4 {
                let p = pt(c, R * 0.98, 45 + Double(i) * 90)
                let s = Path(ellipseIn: CGRect(x: p.x - 3, y: p.y - 3, width: 6, height: 6))
                ctx.fill(s, with: .radialGradient(Gradient(colors: [.white.opacity(0.6), theme.metal, .black.opacity(0.6)]),
                                                  center: CGPoint(x: p.x - 1, y: p.y - 1), startRadius: 0, endRadius: 4))
                var slot = Path()
                slot.move(to: CGPoint(x: p.x - 2, y: p.y + 2)); slot.addLine(to: CGPoint(x: p.x + 2, y: p.y - 2))
                ctx.stroke(slot, with: .color(.black.opacity(0.6)), lineWidth: 0.8)
            }
        }
    }

    // MARK: - Toothed ring

    private func drawToothRing(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat,
                               t: Double, spin: Double, boot: Double) {
        let r = R * 0.86
        ctx.fill(circle(c, r), with: .color(ink))
        ctx.stroke(circle(c, r), with: .color(.black.opacity(0.7)), lineWidth: 1.5)
        let teeth = 40
        let rot = t * 3 - spin * 0.5
        let shown = Int((Double(teeth) * boot).rounded(.up))
        for i in 0..<min(shown, teeth) {
            let a = Double(i) * 360 / Double(teeth) + rot
            var tooth = Path()
            tooth.move(to: pt(c, R * 0.8, a))
            tooth.addLine(to: pt(c, R * 0.855, a))
            let shade = 0.55 + 0.45 * cos((a + 135) * .pi / 180)
            ctx.stroke(tooth, with: .color(theme.dial.opacity((dimmed ? 0.3 : 0.45 + 0.5 * shade))),
                       style: StrokeStyle(lineWidth: R * 0.03, lineCap: .butt))
        }
    }

    private func drawSecondsComet(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, sec: Double, boot: Double) {
        let r = R * 0.83
        let head = -90 + sec * 6
        for k in 0..<16 {
            let f = 1 - Double(k) / 16
            ctx.stroke(arc(c, r, head - Double(k + 1) * 3.5, head - Double(k) * 3.5),
                       with: .color(theme.primary.opacity(0.8 * f * boot)),
                       style: StrokeStyle(lineWidth: 0.6 + 2.8 * f, lineCap: .round))
        }
        let p = pt(c, r, head)
        ctx.fill(circle(p, 6), with: .color(theme.primary.opacity(0.25 * boot)))
        ctx.fill(circle(p, 2.6), with: .color(.white.opacity(boot)))
    }

    // MARK: - Dial ring

    private func drawDial(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat,
                          hour: Int, minute: Int, boot: Double, pulse: Double?) {
        let ro = R * 0.79, ri = R * 0.56
        var ring = circle(c, ro)
        ring.addPath(circle(c, ri))
        let fade = dimmed ? 0.3 : 1.0
        ctx.fill(ring, with: .linearGradient(
            Gradient(colors: [theme.dial.opacity(fade), theme.dial.opacity(0.6 * fade)]),
            startPoint: CGPoint(x: c.x - ro, y: c.y - ro), endPoint: CGPoint(x: c.x + ro, y: c.y + ro)),
                 style: FillStyle(eoFill: true))
        ctx.stroke(circle(c, ro), with: .color(.black.opacity(0.5)), lineWidth: 1)
        ctx.stroke(circle(c, ri), with: .color(.black.opacity(0.6)), lineWidth: 1.2)

        // Minute ticks: dark when pending, glowing energy colour once passed
        let flash = pulse.map { 1 - $0 } ?? 0
        let shown = Int((60 * boot).rounded(.up))
        var lit = Path(), unlit = Path(), litMajor = Path(), unlitMajor = Path()
        for i in 0..<min(shown, 60) {
            let a = -90 + Double(i) * 6
            let major = i % 5 == 0
            var tick = Path()
            tick.move(to: pt(c, ro - R * 0.02, a))
            tick.addLine(to: pt(c, ro - R * (major ? 0.11 : 0.06), a))
            let isLit = i < minute || flash > 0
            switch (isLit, major) {
            case (true, true): litMajor.addPath(tick)
            case (true, false): lit.addPath(tick)
            case (false, true): unlitMajor.addPath(tick)
            case (false, false): unlit.addPath(tick)
            }
        }
        ctx.stroke(unlit, with: .color(ink.opacity(0.8)), lineWidth: 1.2)
        ctx.stroke(unlitMajor, with: .color(ink.opacity(0.9)), lineWidth: 2.4)
        if dimmed {
            ctx.stroke(lit, with: .color(theme.primary.opacity(0.5)), lineWidth: 1.2)
            ctx.stroke(litMajor, with: .color(theme.primary.opacity(0.6)), lineWidth: 2.4)
        } else {
            ctx.stroke(lit, with: .color(ink.opacity(0.8)), lineWidth: 2.4)
            ctx.stroke(litMajor, with: .color(ink.opacity(0.9)), lineWidth: 3.6)
            ctx.stroke(lit, with: .color(theme.primary), lineWidth: 1.2)
            ctx.stroke(litMajor, with: .color(theme.primary), lineWidth: 2.4)
        }

        // Hour marker: red wedge riding the inner edge of the dial
        let ha = -90 + (Double(hour % 12) + Double(minute) / 60) * 30
        var tri = Path()
        tri.move(to: pt(c, ri + R * 0.015, ha))
        tri.addLine(to: pt(c, ri + R * 0.1, ha - 6))
        tri.addLine(to: pt(c, ri + R * 0.1, ha + 6))
        tri.closeSubpath()
        ctx.fill(tri, with: .color(theme.secondary.opacity(dimmed ? 0.6 : boot)))
        ctx.stroke(tri, with: .color(ink), lineWidth: 0.8)
    }

    // MARK: - Core (energy bolt)

    private func drawCore(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, t: Double,
                          spin: Double, boot: Double, pulse: Double?) {
        let r = R * 0.55
        ctx.fill(circle(c, r), with: .radialGradient(
            Gradient(colors: [Color(hex: 0x241E2E), ink, .black]),
            center: c, startRadius: 0, endRadius: r))
        // Raised rim
        ctx.stroke(circle(c, r - 1.5), with: .color(theme.metal.opacity(dimmed ? 0.4 : 1)), lineWidth: 3)

        let s = r * 0.92
        let bolt = boltPath(c, s)
        if dimmed {
            ctx.stroke(bolt, with: .color(theme.primary.opacity(0.55)), lineWidth: 1.2)
            return
        }

        let breathe = 0.5 + 0.5 * sin(t * 2.2)
        let charge = pulse.map { 1 - $0 } ?? 0

        // Swirl: two tapered crescents orbiting behind the bolt
        let rot = t * 40 + spin * 3
        for base in [rot + 200, rot + 20] {
            let n = 14
            for j in 0..<n {
                let f = Double(j) / Double(n)
                let a0 = base + f * 130
                ctx.stroke(arc(c, s * 0.74, a0, a0 + 130 / Double(n) + 1),
                           with: .color(theme.primary.opacity((0.35 + 0.5 * f) * boot)),
                           style: StrokeStyle(lineWidth: 1 + s * 0.09 * f, lineCap: .round))
            }
        }

        // Bolt: glow, fill, moving highlight, outline
        let reveal = clamp((boot - 0.35) / 0.65)
        var halo = ctx
        halo.addFilter(.shadow(color: theme.primary.opacity(0.6 + 0.4 * max(breathe, charge)), radius: 6 + 6 * charge))
        halo.fill(bolt, with: .color(theme.primary.opacity(reveal)))

        var shine = ctx
        shine.clip(to: bolt)
        let phase = (t / 2.5).truncatingRemainder(dividingBy: 1) * 2 - 0.5
        let sx = c.x - s + 2 * s * phase
        shine.fill(Path(CGRect(x: c.x - s, y: c.y - s, width: 2 * s, height: 2 * s)), with: .linearGradient(
            Gradient(colors: [.clear, .white.opacity(0.55 * reveal), .clear]),
            startPoint: CGPoint(x: sx - s * 0.25, y: c.y - s * 0.25),
            endPoint: CGPoint(x: sx + s * 0.25, y: c.y + s * 0.25)))
        if charge > 0 {
            shine.fill(bolt, with: .color(.white.opacity(0.8 * charge)))
        }
        ctx.stroke(bolt.trimmedPath(from: 0, to: boot), with: .color(Color(hex: 0x3A2A00)), lineWidth: 1)
    }

    /// An original jagged bolt, upper right to lower left, in a unit box scaled by s.
    private func boltPath(_ c: CGPoint, _ s: CGFloat) -> Path {
        let pts: [(CGFloat, CGFloat)] = [
            (0.48, -0.78), (-0.22, 0.04), (0.06, 0.02), (-0.46, 0.80),
            (0.30, -0.12), (0.02, -0.10),
        ]
        var p = Path()
        for (i, q) in pts.enumerated() {
            let point = CGPoint(x: c.x + q.0 * s, y: c.y + q.1 * s)
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        p.closeSubpath()
        return p
    }

    // MARK: - Readout plates

    private func drawPlates(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, hour: Int, minute: Int,
                            weekday: Int, day: Int, boot: Double) {
        let alpha = dimmed ? 1 : clamp((boot - 0.6) / 0.4)
        guard alpha > 0 else { return }
        let h = hour % 12 == 0 ? 12 : hour % 12
        let days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]

        var g = ctx
        g.opacity = alpha

        // Time plate at the bottom of the dial ring
        let tp = CGRect(x: c.x - R * 0.33, y: c.y + R * 0.575, width: R * 0.66, height: R * 0.2)
        plate(&g, tp)
        var glowCtx = g
        if !dimmed { glowCtx.addFilter(.shadow(color: theme.primary.opacity(0.8), radius: 3)) }
        glowCtx.draw(Text(String(format: "%d:%02d", h, minute))
                        .font(.system(size: R * 0.17, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundColor(theme.primary.opacity(dimmed ? 0.85 : 1)),
                     at: CGPoint(x: tp.midX, y: tp.midY), anchor: .center)

        // Date plate at the top
        let dp = CGRect(x: c.x - R * 0.24, y: c.y - R * 0.765, width: R * 0.48, height: R * 0.15)
        plate(&g, dp)
        g.draw(Text("\(days[(weekday - 1) % 7]) \(String(format: "%02d", day))")
                .font(.system(size: R * 0.095, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundColor(theme.primary.opacity(0.9)),
               at: CGPoint(x: dp.midX, y: dp.midY), anchor: .center)

        // Battery as small cells on the left and right of the dial
        if !dimmed {
            let cells = 5
            let litCount = Int((battery * Double(cells)).rounded(.up))
            for i in 0..<cells {
                let a = 180 - 12 + Double(i) * 6
                var cell = Path()
                cell.move(to: pt(c, R * 0.6, a)); cell.addLine(to: pt(c, R * 0.66, a))
                g.stroke(cell, with: .color(i < litCount ? theme.primary : ink.opacity(0.6)),
                         style: StrokeStyle(lineWidth: R * 0.03, lineCap: .butt))
            }
        }
    }

    private func plate(_ ctx: inout GraphicsContext, _ rect: CGRect) {
        let p = Path(roundedRect: rect, cornerRadius: rect.height * 0.3)
        ctx.fill(p, with: .color(ink))
        ctx.stroke(p, with: .color(theme.metal), lineWidth: 1.5)
    }

    // MARK: - Activation

    private func drawActivation(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, t: Double, p: Double) {
        // Electric crackles jumping from the bolt out to the dial
        if p < 0.8 {
            let seed = Int(t * 18)
            for k in 0..<5 {
                let a = rnd(seed * 7 + k) * 360
                var path = Path()
                let steps = 6
                for i in 0...steps {
                    let f = Double(i) / Double(steps)
                    let r = R * (0.25 + 0.55 * f)
                    let jitter = (rnd(seed * 31 + k * 13 + i) - 0.5) * 18
                    let q = pt(c, r, a + jitter)
                    if i == 0 { path.move(to: q) } else { path.addLine(to: q) }
                }
                glow(ctx, path, theme.primary, 1, intensity: (1 - p / 0.8))
            }
        }
        // Shockwaves
        for (lag, width) in [(0.0, 3.0), (0.15, 1.5)] {
            let q = clamp((p - lag) / (1 - lag))
            guard q > 0 && q < 1 else { continue }
            glow(ctx, circle(c, R * (0.55 + q * 0.7)), theme.primary, width, intensity: 1 - q)
        }
    }

    // MARK: - Timing

    private func pulseProgress(minute: Int, sec: Double) -> Double? {
        let duration = 1.4
        if let start = tapPulseStart {
            let p = date.timeIntervalSince(start) / duration
            if p >= 0 && p < 1 { return p }
        }
        if minute == 0 && sec < duration { return sec / duration }
        return nil
    }

    // MARK: - Helpers

    private func glow(_ ctx: GraphicsContext, _ path: Path, _ color: Color, _ w: CGFloat,
                      intensity: Double = 1, cap: CGLineCap = .round) {
        ctx.stroke(path, with: .color(color.opacity(0.12 * intensity)), style: StrokeStyle(lineWidth: w * 5, lineCap: cap))
        ctx.stroke(path, with: .color(color.opacity(0.3 * intensity)), style: StrokeStyle(lineWidth: w * 2.4, lineCap: cap))
        ctx.stroke(path, with: .color(color.opacity(intensity)), style: StrokeStyle(lineWidth: w, lineCap: cap))
    }

    private func pt(_ c: CGPoint, _ r: CGFloat, _ deg: Double) -> CGPoint {
        let a = deg * .pi / 180
        return CGPoint(x: c.x + r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a)))
    }

    private func circle(_ c: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    }

    private func arc(_ c: CGPoint, _ r: CGFloat, _ a0: Double, _ a1: Double) -> Path {
        var p = Path()
        let steps = max(2, Int(abs(a1 - a0) / 3))
        for i in 0...steps {
            let q = pt(c, r, a0 + (a1 - a0) * Double(i) / Double(steps))
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        return p
    }

    private func octagonPoints(_ c: CGPoint, _ r: CGFloat) -> [CGPoint] {
        (0..<8).map { pt(c, r, 22.5 + Double($0) * 45) }
    }

    private func octagon(_ c: CGPoint, _ r: CGFloat) -> Path {
        var p = Path()
        p.addLines(octagonPoints(c, r))
        p.closeSubpath()
        return p
    }

    private func rnd(_ i: Int) -> Double {
        let x = sin(Double(i) * 12.9898) * 43758.5453
        return x - floor(x)
    }

    private func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
    private func easeOut(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
}
