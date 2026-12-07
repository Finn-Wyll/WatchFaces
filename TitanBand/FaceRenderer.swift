import SwiftUI

/// Draws one frame of the face. Everything is a pure function of the date
/// plus a couple of animation start times, so it works with TimelineView.
struct FaceRenderer {
    let date: Date
    let bootStart: Date
    let tapPulseStart: Date?
    let theme: Theme
    let dimmed: Bool

    // MARK: - Entry point

    func draw(in ctx: inout GraphicsContext, size: CGSize) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let R = min(size.width, size.height) / 2
        let half = CGSize(width: size.width / 2, height: size.height / 2)
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 86_400)

        let comps = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond, .weekday, .day], from: date)
        let hour = comps.hour ?? 0
        let minute = comps.minute ?? 0
        let sec = Double(comps.second ?? 0) + Double(comps.nanosecond ?? 0) / 1e9

        let bootElapsed = date.timeIntervalSince(bootStart)
        let boot = dimmed ? 1 : easeOut(clamp(bootElapsed / 1.8))
        let pulse = dimmed ? nil : pulseProgress(minute: minute, sec: sec)

        drawDial(&ctx, size: size, c: c, R: R, t: t, boot: boot)
        drawMarkers(&ctx, c: c, half: half, R: R, boot: boot, pulse: pulse)
        if !dimmed {
            drawTraces(&ctx, c: c, R: R, t: t, boot: boot)
            drawSeconds(&ctx, c: c, half: half, sec: sec, boot: boot)
        }
        drawDate(&ctx, c: c, dialR: R, weekday: comps.weekday ?? 1, day: comps.day ?? 1,
                 alpha: dimmed ? 1 : clamp((bootElapsed - 1.0) / 0.6))
        if let p = pulse { drawBeams(&ctx, c: c, R: R, p: p) }

        let h12 = Double(hour % 12)
        let hourAngle = (h12 + Double(minute) / 60 + sec / 3600) * 30
        let minuteAngle = (Double(minute) + sec / 60) * 6
        let glowAmt = 0.25 + (pulse.map { 0.75 * (1 - $0) } ?? 0)
        drawBlade(&ctx, c: c, angle: minuteAngle, length: R * 0.8 * boot, width: R * 0.045,
                  tail: R * 0.16 * boot, glowAmt: glowAmt)
        drawBlade(&ctx, c: c, angle: hourAngle, length: R * 0.56 * boot, width: R * 0.075,
                  tail: R * 0.14 * boot, glowAmt: glowAmt)
        drawHub(&ctx, c: c, R: R, t: t, pulse: pulse, boot: boot)
    }

    // MARK: - Edge markers

    /// Point on a rounded-rectangle (superellipse) track that hugs the screen edge.
    private func edge(_ c: CGPoint, _ half: CGSize, inset: CGFloat, _ deg: Double) -> CGPoint {
        let a = Double(half.width - inset), b = Double(half.height - inset), n = 4.0
        let th = deg * .pi / 180
        let r = pow(pow(abs(cos(th)) / a, n) + pow(abs(sin(th)) / b, n), -1 / n)
        return CGPoint(x: c.x + CGFloat(r * cos(th)), y: c.y + CGFloat(r * sin(th)))
    }

    private func edgeArc(_ c: CGPoint, _ half: CGSize, inset: CGFloat, _ a0: Double, _ a1: Double) -> Path {
        var p = Path()
        let steps = max(2, Int(abs(a1 - a0) / 2))
        for i in 0...steps {
            let q = edge(c, half, inset: inset, a0 + (a1 - a0) * Double(i) / Double(steps))
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        return p
    }

    /// Twelve white "alien numeral" glyphs around the screen edge, with dots between.
    private func drawMarkers(_ ctx: inout GraphicsContext, c: CGPoint, half: CGSize, R: CGFloat,
                             boot: Double, pulse: Double?) {
        let inset = R * 0.13
        let chase = pulse.map { $0 * 360 * 1.3 }
        for i in 0..<12 {
            let appear = clamp(boot * 12 - Double(i))
            guard appear > 0 else { continue }
            let a = -90 + Double(i) * 30

            for off in [10.0, 20.0] {
                let p = edge(c, half, inset: inset, a + off)
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - R * 0.009, y: p.y - R * 0.009, width: R * 0.018, height: R * 0.018)),
                         with: .color(theme.dots.opacity((dimmed ? 0.3 : 0.6) * appear)))
            }

            var g = ctx
            let p = edge(c, half, inset: inset, a)
            g.translateBy(x: p.x, y: p.y)
            g.rotate(by: .degrees(a + 90)) // local -y points outward
            let glyph = glyphPath(i, R: R)
            g.fill(glyph, with: .color(Color.white.opacity((dimmed ? 0.45 : 0.92) * appear)))
            if let ch = chase {
                var d = abs(ch - Double(i) * 30).truncatingRemainder(dividingBy: 360)
                d = min(d, 360 - d)
                let lit = max(0, 1 - d / 45)
                if lit > 0 { g.fill(glyph, with: .color(theme.primary.opacity(lit))) }
            }
        }
    }

    /// An "alien numeral": one to three bars of varied height, sometimes capped.
    private func glyphPath(_ i: Int, R: CGFloat) -> Path {
        var p = Path()
        if i == 0 {
            // 12 o'clock: an inward-pointing triangle plus a bar
            p.move(to: CGPoint(x: -R * 0.035, y: -R * 0.035))
            p.addLine(to: CGPoint(x: R * 0.035, y: -R * 0.035))
            p.addLine(to: CGPoint(x: 0, y: R * 0.03))
            p.closeSubpath()
            return p
        }
        let n = 1 + Int(rnd(i) * 3)
        let bw = R * 0.022, gap = R * 0.016
        let total = CGFloat(n) * bw + CGFloat(n - 1) * gap
        for j in 0..<n {
            let h = R * (0.045 + rnd(i * 7 + j) * 0.055)
            let x = -total / 2 + CGFloat(j) * (bw + gap)
            p.addRect(CGRect(x: x, y: -h / 2, width: bw, height: h))
        }
        if rnd(i + 33) > 0.5 {
            p.addRect(CGRect(x: -total / 2 - R * 0.01, y: -R * 0.045, width: total + R * 0.02, height: R * 0.011))
        }
        return p
    }

    // MARK: - Dial

    private func drawDial(_ ctx: inout GraphicsContext, size: CGSize, c: CGPoint, R: CGFloat, t: Double, boot: Double) {
        let screen = Path(CGRect(origin: .zero, size: size))
        let far = sqrt(size.width * size.width + size.height * size.height) / 2
        ctx.fill(screen, with: .color(.black))
        guard !dimmed else { return }
        ctx.fill(screen, with: .radialGradient(Gradient(colors: [theme.dial, .black]),
                                               center: c, startRadius: 0, endRadius: far))
        for k in 1...4 {
            let rr = R * 0.8 * CGFloat(k) / 4
            ctx.stroke(Path(ellipseIn: square(c, rr)), with: .color(Color.white.opacity(0.035 * boot)), lineWidth: 0.6)
        }
        // Rotating dark shutter wedge
        let sweep = (t * 30).truncatingRemainder(dividingBy: 360)
        ctx.fill(screen, with: .conicGradient(
            Gradient(stops: [
                .init(color: .black.opacity(0.85), location: 0),
                .init(color: .black.opacity(0.85), location: 0.11),
                .init(color: .clear, location: 0.18),
                .init(color: .clear, location: 1),
            ]),
            center: c, angle: .degrees(sweep)))
    }

    /// Thin circuit traces running out from the hub, with light pulses flowing along them.
    private func drawTraces(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, t: Double, boot: Double) {
        let angles: [Double] = [-128, -74, -22, 38, 102, 158]
        var all = Path()
        for (i, a) in angles.enumerated() {
            let r1 = R * (0.3 + rnd(i + 60) * 0.15)
            let bend = rnd(i + 70) > 0.5 ? 12.0 : -12.0
            var p = Path()
            p.move(to: pt(c, R * 0.11, a))
            p.addLine(to: pt(c, r1, a))
            p.addPath(arc(c, r1, a, a + bend))
            p.addLine(to: pt(c, R * 0.68, a + bend))
            all.addPath(p)
            let end = pt(c, R * 0.68, a + bend)
            ctx.fill(Path(ellipseIn: CGRect(x: end.x - 1.6, y: end.y - 1.6, width: 3.2, height: 3.2)),
                     with: .color(theme.primary.opacity(0.5 * boot)))
        }
        let shown = all.trimmedPath(from: 0, to: boot)
        ctx.stroke(shown, with: .color(theme.primary.opacity(0.22)), lineWidth: 0.8)
        ctx.stroke(shown, with: .color(theme.primary.opacity(0.85)),
                   style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [4, 26], dashPhase: CGFloat(-t * 30)))
    }

    private func drawSeconds(_ ctx: inout GraphicsContext, c: CGPoint, half: CGSize, sec: Double, boot: Double) {
        let inset = min(half.width, half.height) * 0.27
        let head = -90 + sec * 6
        for k in 0..<8 {
            let f = 1 - Double(k) / 8
            ctx.stroke(edgeArc(c, half, inset: inset, head - Double(k + 1) * 3, head - Double(k) * 3),
                       with: .color(theme.primary.opacity(0.6 * f * boot)),
                       style: StrokeStyle(lineWidth: 0.5 + 1.8 * f, lineCap: .round))
        }
        let p = edge(c, half, inset: inset, head)
        ctx.fill(Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)),
                 with: .color(theme.primary.opacity(0.3 * boot)))
        ctx.fill(Path(ellipseIn: CGRect(x: p.x - 1.8, y: p.y - 1.8, width: 3.6, height: 3.6)),
                 with: .color(Color.white.opacity(boot)))
    }

    private func drawDate(_ ctx: inout GraphicsContext, c: CGPoint, dialR: CGFloat,
                          weekday: Int, day: Int, alpha: Double) {
        guard alpha > 0 else { return }
        let days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        var g = ctx
        g.opacity = alpha
        g.draw(Text("\(days[(weekday - 1) % 7]) \(String(format: "%02d", day))")
                .font(.system(size: dialR * 0.11, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundColor(Color.white.opacity(dimmed ? 0.5 : 0.6)),
               at: CGPoint(x: c.x, y: c.y + dialR * 0.56), anchor: .center)
    }

    // MARK: - Hands and hub

    /// A faceted blade: long point toward `angle` (clock degrees, 0 = 12), short tail behind.
    private func drawBlade(_ ctx: inout GraphicsContext, c: CGPoint, angle: Double, length: CGFloat,
                           width: CGFloat, tail: CGFloat, glowAmt: Double) {
        let th = angle * .pi / 180
        func tr(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: c.x + x * CGFloat(cos(th)) - y * CGFloat(sin(th)),
                    y: c.y + x * CGFloat(sin(th)) + y * CGFloat(cos(th)))
        }
        let tip = tr(0, -length), back = tr(0, tail)
        let left = tr(-width, -length * 0.1), right = tr(width, -length * 0.1)
        var outline = Path()
        outline.move(to: tip); outline.addLine(to: right); outline.addLine(to: back); outline.addLine(to: left)
        outline.closeSubpath()

        if dimmed {
            ctx.stroke(outline, with: .color(theme.primary.opacity(0.7)), lineWidth: 1.2)
            return
        }
        ctx.stroke(outline, with: .color(theme.primary.opacity(0.18 * glowAmt * 4)), style: StrokeStyle(lineWidth: 8, lineJoin: .round))
        var lf = Path(); lf.move(to: tip); lf.addLine(to: left); lf.addLine(to: back); lf.closeSubpath()
        var rf = Path(); rf.move(to: tip); rf.addLine(to: right); rf.addLine(to: back); rf.closeSubpath()
        ctx.fill(lf, with: .color(theme.primary))
        ctx.fill(rf, with: .color(theme.primaryShade))
        ctx.stroke(outline, with: .color(Color.white.opacity(0.35)), lineWidth: 0.5)
    }

    private func drawHub(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, t: Double, pulse: Double?, boot: Double) {
        let iris = 0.5 + 0.5 * sin(t * 1.5)
        let dilate = pulse.map { sin($0 * .pi) } ?? 0
        let r0 = R * 0.095 * boot
        ctx.fill(Path(ellipseIn: square(c, r0)), with: .color(.black))
        ctx.stroke(Path(ellipseIn: square(c, r0)), with: .color(theme.primary.opacity(dimmed ? 0.6 : 1)), lineWidth: 1.6)
        if dimmed { return }
        let r1 = R * (0.06 + 0.008 * iris + 0.015 * dilate)
        ctx.stroke(Path(ellipseIn: square(c, r1)), with: .color(Color.white.opacity(0.75)), lineWidth: 0.8)
        let r2 = R * (0.034 + 0.012 * dilate)
        ctx.fill(Path(ellipseIn: square(c, r2)), with: .color(theme.primary))
        ctx.fill(Path(ellipseIn: square(c, R * 0.013)), with: .color(.black))
        if let p = pulse {
            ctx.fill(Path(ellipseIn: square(c, R * 0.35)), with: .radialGradient(
                Gradient(colors: [theme.primary.opacity(0.6 * (1 - p)), .clear]),
                center: c, startRadius: 0, endRadius: R * 0.35))
        }
    }

    // MARK: - Activation beams

    private func drawBeams(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, p: Double) {
        // (angle, warm?, width)
        let beams: [(Double, Bool, CGFloat)] = [(-58, false, 1.2), (-18, true, 3.2), (34, false, 1),
                                                (118, false, 1.4), (205, true, 2.6), (250, false, 0.9)]
        let reach = R * (0.2 + 2.2 * easeOut(clamp(p * 2.2)))
        let fade = 1 - p
        for (a, warm, w) in beams {
            let col = warm ? theme.secondary : Color.white
            let end = pt(c, reach, a - 90)
            var line = Path()
            line.move(to: c); line.addLine(to: end)
            let shade = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [col.opacity(fade), col.opacity(0)]), startPoint: c, endPoint: end)
            let soft = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [col.opacity(0.3 * fade), col.opacity(0)]), startPoint: c, endPoint: end)
            ctx.stroke(line, with: soft, style: StrokeStyle(lineWidth: w * 5, lineCap: .round))
            ctx.stroke(line, with: shade, style: StrokeStyle(lineWidth: w, lineCap: .round))
        }
    }

    // MARK: - Timing

    /// Progress (0...1) of the activation effect, from a tap or the top of each hour.
    private func pulseProgress(minute: Int, sec: Double) -> Double? {
        let duration = 1.6
        if let start = tapPulseStart {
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
        let steps = max(2, Int(abs(a1 - a0) / 3))
        for i in 0...steps {
            let q = pt(c, r, a0 + (a1 - a0) * Double(i) / Double(steps))
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        return p
    }

    private func rnd(_ i: Int) -> Double {
        let x = sin(Double(i) * 12.9898) * 43758.5453
        return x - floor(x)
    }

    private func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
    private func easeOut(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
}
