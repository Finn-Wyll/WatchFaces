import SwiftUI

/// Draws one frame of the face. Everything is a pure function of the date
/// plus a couple of animation start times, so it works with TimelineView.
struct FaceRenderer {
    let date: Date
    let bootStart: Date
    let tapPulseStart: Date?
    let theme: Theme
    let dimmed: Bool
    let battery: Double

    // MARK: - Entry point

    func draw(in ctx: inout GraphicsContext, size: CGSize) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let R = min(size.width, size.height) / 2 * 0.97
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 86_400)

        let comps = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond, .weekday, .day], from: date)
        let hour = comps.hour ?? 0
        let minute = comps.minute ?? 0
        let sec = Double(comps.second ?? 0) + Double(comps.nanosecond ?? 0) / 1e9

        let bootElapsed = date.timeIntervalSince(bootStart)
        let boot = dimmed ? 1 : easeOut(clamp(bootElapsed / 1.8))
        let textIn = dimmed ? 1 : clamp((bootElapsed - 0.9) / 0.6)
        let pulse = dimmed ? nil : pulseProgress(minute: minute, sec: sec)
        let spin = pulse.map { easeOut($0) * 360 } ?? 0

        // Background
        let full = Path(CGRect(origin: .zero, size: size))
        ctx.fill(full, with: .color(.black))
        if !dimmed {
            ctx.fill(full, with: .radialGradient(
                Gradient(colors: [theme.deep, .black]),
                center: c, startRadius: 0, endRadius: R * 1.25))
            drawHexGrid(&ctx, size: size, c: c, R: R, t: t, boot: boot, pulse: pulse)
            drawSweep(&ctx, c: c, R: R, t: t, boot: boot)
        }

        drawBezel(&ctx, c: c, R: R, spin: spin, boot: boot)
        drawTicks(&ctx, c: c, R: R, sec: sec, boot: boot, pulse: pulse)
        if !dimmed { drawSecondsComet(&ctx, c: c, R: R, sec: sec, boot: boot) }
        drawMinuteRing(&ctx, c: c, R: R, minute: minute, sec: sec, boot: boot)
        drawHourRing(&ctx, c: c, R: R, hour: hour, minute: minute, boot: boot)
        if !dimmed { drawGlyphRings(&ctx, c: c, R: R, t: t, spin: spin, boot: boot) }
        drawCore(&ctx, c: c, R: R, t: t, spin: spin, boot: boot, pulse: pulse)
        drawText(&ctx, c: c, R: R, hour: hour, minute: minute, sec: sec,
                 weekday: comps.weekday ?? 1, day: comps.day ?? 1, alpha: textIn)
        if let p = pulse { drawActivation(&ctx, size: size, c: c, R: R, p: p) }
    }

    // MARK: - Layers

    private func drawHexGrid(_ ctx: inout GraphicsContext, size: CGSize, c: CGPoint, R: CGFloat,
                             t: Double, boot: Double, pulse: Double?) {
        let hexR = R * 0.12
        let hStep = hexR * sqrt(3)
        let vStep = hexR * 1.5
        let sweep = sweepAngle(t)
        var row = 0
        var y = -vStep
        while y < size.height + vStep {
            var x = (row % 2 == 0 ? 0 : hStep / 2) - hStep
            while x < size.width + hStep {
                let dx = x - c.x, dy = y - c.y
                let dist = sqrt(dx * dx + dy * dy)
                let ang = atan2(dy, dx) * 180 / .pi
                var behind = (sweep - ang).truncatingRemainder(dividingBy: 360)
                if behind < 0 { behind += 360 }
                var alpha = 0.05 + 0.22 * max(0, 1 - behind / 70)
                if let p = pulse {
                    let waveR = p * R * 1.5
                    alpha += 0.5 * max(0, 1 - abs(dist - waveR) / (R * 0.15)) * (1 - p)
                }
                if dist > R { alpha *= 0.5 }
                let hex = polygon(CGPoint(x: x, y: y), hexR * 0.9, sides: 6, rotation: -90)
                ctx.stroke(hex, with: .color(theme.primary.opacity(alpha * boot)), lineWidth: 0.6)
                x += hStep
            }
            y += vStep
            row += 1
        }
    }

    private func drawSweep(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, t: Double, boot: Double) {
        let sweep = sweepAngle(t)
        let disc = Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: R * 2, height: R * 2))
        ctx.fill(disc, with: .conicGradient(
            Gradient(stops: [
                .init(color: .clear, location: 0),
                .init(color: .clear, location: 0.85),
                .init(color: theme.primary.opacity(0.14 * boot), location: 1),
            ]),
            center: c, angle: .degrees(sweep)))
        var line = Path()
        line.move(to: c)
        line.addLine(to: pt(c, R * 0.92, sweep))
        glow(ctx, line, theme.primary, 0.8, intensity: 0.35 * boot)
    }

    /// Chunky gear-tooth bezel ring.
    private func drawBezel(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, spin: Double, boot: Double) {
        let teeth = 24
        let outer = R
        let inner = R * 0.93
        let rot = -spin * 0.25 // turns a quarter-step during activation
        var gear = Path()
        for i in 0..<teeth {
            let a = Double(i) * 360 / Double(teeth) + rot
            let half = 360 / Double(teeth) / 2
            let p0 = pt(c, inner, a - half)
            let p1 = pt(c, outer, a - half * 0.55)
            let p2 = pt(c, outer, a + half * 0.55)
            let p3 = pt(c, inner, a + half)
            if i == 0 { gear.move(to: p0) } else { gear.addLine(to: p0) }
            gear.addLine(to: p1)
            gear.addLine(to: p2)
            gear.addLine(to: p3)
        }
        gear.closeSubpath()
        gear.addEllipse(in: CGRect(x: c.x - R * 0.88, y: c.y - R * 0.88, width: R * 1.76, height: R * 1.76))

        let metal = dimmed ? theme.metal.opacity(0.35) : theme.metal.opacity(boot)
        ctx.fill(gear, with: .color(metal), style: FillStyle(eoFill: true))
        ctx.stroke(gear, with: .color(Color.white.opacity(0.18 * boot)), lineWidth: 0.6)

        // Rivets on every third tooth
        if !dimmed {
            for i in stride(from: 0, to: teeth, by: 3) {
                let a = Double(i) * 360 / Double(teeth) + rot
                let p = pt(c, R * 0.905, a)
                let dot = Path(ellipseIn: CGRect(x: p.x - 1.4, y: p.y - 1.4, width: 2.8, height: 2.8))
                ctx.fill(dot, with: .color(theme.secondary.opacity(0.9 * boot)))
            }
        }
    }

    private func drawTicks(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat,
                           sec: Double, boot: Double, pulse: Double?) {
        let count = Int((60 * boot).rounded(.up))
        let flash = pulse.map { (1 - $0) * 0.6 } ?? 0
        for i in 0..<min(count, 60) {
            let a = -90 + Double(i) * 6
            let major = i % 5 == 0
            let len = major ? R * 0.08 : R * 0.04
            var behind = (sec * 6 - Double(i) * 6).truncatingRemainder(dividingBy: 360)
            if behind < 0 { behind += 360 }
            let near = dimmed ? 0 : max(0, 1 - behind / 90)
            let base = dimmed ? (major ? 0.5 : 0.2) : (major ? 0.7 : 0.3)
            var tick = Path()
            tick.move(to: pt(c, R * 0.865 - len, a))
            tick.addLine(to: pt(c, R * 0.865, a))
            ctx.stroke(tick, with: .color(theme.primary.opacity(min(1, base + near * 0.6 + flash))),
                       style: StrokeStyle(lineWidth: major ? 2.2 : 1.1, lineCap: .round))
        }
    }

    private func drawSecondsComet(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, sec: Double, boot: Double) {
        let r = R * 0.75
        let head = -90 + sec * 6
        let segs = 14
        for k in 0..<segs {
            let f = 1 - Double(k) / Double(segs)
            let seg = arc(c, r, head - Double(k + 1) * 4, head - Double(k) * 4)
            ctx.stroke(seg, with: .color(theme.primary.opacity(0.75 * f * boot)),
                       style: StrokeStyle(lineWidth: 0.6 + 2.4 * f, lineCap: .round))
        }
        let p = pt(c, r, head)
        for (rad, a) in [(7.0, 0.15), (4.5, 0.35)] {
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - rad, y: p.y - rad, width: rad * 2, height: rad * 2)),
                     with: .color(theme.primary.opacity(a * boot)))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: p.x - 2.2, y: p.y - 2.2, width: 4.4, height: 4.4)),
                 with: .color(Color.white.opacity(boot)))
    }

    private func drawMinuteRing(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat,
                                minute: Int, sec: Double, boot: Double) {
        let r = R * 0.69
        let w = R * 0.035
        var lit = Path()
        var dim = Path()
        let count = Int((60 * boot).rounded(.up))
        for i in 0..<min(count, 60) {
            let a0 = -90 + Double(i) * 6 + 0.9
            let seg = arc(c, r, a0, a0 + 4.2)
            if i < minute { lit.addPath(seg) } else { dim.addPath(seg) }
        }
        ctx.stroke(dim, with: .color(theme.primary.opacity(0.12)), style: StrokeStyle(lineWidth: w, lineCap: .butt))
        if dimmed {
            ctx.stroke(lit, with: .color(theme.primary.opacity(0.6)), style: StrokeStyle(lineWidth: w, lineCap: .butt))
        } else {
            glow(ctx, lit, theme.primary, w, intensity: 0.85, cap: .butt)
            // current minute blinks
            let blink = 0.35 + 0.65 * (0.5 + 0.5 * sin(sec * .pi * 2))
            let a0 = -90 + Double(minute) * 6 + 0.9
            ctx.stroke(arc(c, r, a0, a0 + 4.2), with: .color(theme.primary.opacity(blink * boot)),
                       style: StrokeStyle(lineWidth: w, lineCap: .butt))
        }
    }

    private func drawHourRing(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat,
                              hour: Int, minute: Int, boot: Double) {
        let r = R * 0.61
        let w = R * 0.05
        let h12 = hour % 12
        for i in 0..<12 where Double(i) < 12 * boot + 0.5 {
            let a = -90 + Double(i) * 30
            let seg = arc(c, r, a - 11, a + 11)
            if i == h12 {
                if dimmed {
                    ctx.stroke(seg, with: .color(theme.secondary.opacity(0.8)), lineWidth: w)
                } else {
                    glow(ctx, seg, theme.secondary, w, intensity: 1, cap: .butt)
                }
            } else {
                let past = i < h12
                let a = (past ? 0.4 : 0.14) * (dimmed ? 0.6 : 1)
                ctx.stroke(seg, with: .color(theme.secondary.opacity(a)), lineWidth: w)
            }
        }
        // Hour pointer: small triangle riding just outside the ring
        let ha = -90 + (Double(h12) + Double(minute) / 60) * 30
        var tri = Path()
        tri.move(to: pt(c, r + w * 0.7, ha))
        tri.addLine(to: pt(c, r + w * 1.9, ha - 4))
        tri.addLine(to: pt(c, r + w * 1.9, ha + 4))
        tri.closeSubpath()
        ctx.fill(tri, with: .color(Color.white.opacity(dimmed ? 0.6 : boot)))
    }

    private func drawGlyphRings(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat,
                                t: Double, spin: Double, boot: Double) {
        // Broken "alien script" ring
        let r = R * 0.535
        let rot = t * 8 + spin
        for i in 0..<24 where rnd(i + 100) > 0.22 {
            let start = Double(i) * 15 + rot
            let len = (3 + rnd(i) * 9) * boot
            let thick = rnd(i + 50) > 0.6
            ctx.stroke(arc(c, r, start, start + len),
                       with: .color(theme.primary.opacity(thick ? 0.55 : 0.3)),
                       style: StrokeStyle(lineWidth: thick ? 2.2 : 1, lineCap: .round))
            if rnd(i + 200) > 0.6 {
                let p = pt(c, r + 4, start + len + 2)
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - 0.9, y: p.y - 0.9, width: 1.8, height: 1.8)),
                         with: .color(theme.primary.opacity(0.6 * boot)))
            }
        }
        // Counter-rotating dashed ring
        let r2 = R * 0.495
        let ring = Path(ellipseIn: CGRect(x: c.x - r2, y: c.y - r2, width: r2 * 2, height: r2 * 2))
        ctx.stroke(ring, with: .color(theme.secondary.opacity(0.45 * boot)),
                   style: StrokeStyle(lineWidth: 1, dash: [2, 5], dashPhase: CGFloat(t * 12 + spin * 2)))
    }

    private func drawCore(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, t: Double,
                          spin: Double, boot: Double, pulse: Double?) {
        let r = R * 0.46
        let breathe = 0.5 + 0.5 * sin(t * 2)
        let hex = polygon(c, r, sides: 6, rotation: 0)

        if dimmed {
            ctx.stroke(hex, with: .color(theme.primary.opacity(0.45)), lineWidth: 1.2)
            return
        }

        // Energy vortex: two spinning crescent arcs behind the digits
        let vortexRot = t * 90 + spin * 2
        for k in 0..<2 {
            let base = vortexRot + Double(k) * 180
            for j in 0..<6 {
                let f = Double(j) / 6
                let rr = r * (0.55 + 0.3 * f)
                ctx.stroke(arc(c, rr, base + f * 40, base + f * 40 + 70),
                           with: .color(theme.primary.opacity((0.10 + 0.06 * breathe) * (1 - f * 0.5) * boot)),
                           style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
        }

        // Inner glow fill
        ctx.fill(hex, with: .radialGradient(
            Gradient(colors: [theme.primary.opacity(0.12 + 0.08 * breathe), .clear]),
            center: c, startRadius: 0, endRadius: r))
        if let p = pulse {
            ctx.fill(hex, with: .color(theme.primary.opacity(0.4 * (1 - p))))
        }

        glow(ctx, hex.trimmedPath(from: 0, to: boot), theme.primary, 1.6, intensity: 0.6 + 0.4 * breathe)
        let inner = polygon(c, r * 0.9, sides: 6, rotation: -t * 6 - spin)
        ctx.stroke(inner.trimmedPath(from: 0, to: boot), with: .color(theme.primary.opacity(0.25)),
                   style: StrokeStyle(lineWidth: 0.7, dash: [6, 3]))
    }

    private func drawText(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, hour: Int, minute: Int,
                          sec: Double, weekday: Int, day: Int, alpha: Double) {
        guard alpha > 0 else { return }
        let days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        let h = hour % 12 == 0 ? 12 : hour % 12
        let time = String(format: "%d:%02d", h, minute)

        var g = ctx
        g.opacity = alpha
        var glowCtx = g
        if !dimmed { glowCtx.addFilter(.shadow(color: theme.primary.opacity(0.9), radius: 5)) }
        glowCtx.draw(
            Text(time)
                .font(.system(size: R * 0.27, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundColor(dimmed ? .white.opacity(0.85) : .white),
            at: c, anchor: .center)

        let small = Font.system(size: R * 0.085, weight: .semibold, design: .rounded).monospacedDigit()
        g.draw(Text("\(days[(weekday - 1) % 7]) \(String(format: "%02d", day))")
                .font(small).foregroundColor(theme.primary.opacity(0.9)),
               at: CGPoint(x: c.x, y: c.y - R * 0.235), anchor: .center)

        if !dimmed {
            // Battery as a row of power cells
            let cells = 6
            let lit = Int((battery * Double(cells)).rounded(.up))
            let cw = R * 0.05, ch = R * 0.035, gap = R * 0.018
            let totalW = Double(cells) * cw + Double(cells - 1) * gap
            let y = c.y + R * 0.22
            for i in 0..<cells {
                let x = c.x - totalW / 2 + Double(i) * (cw + gap)
                let rect = Path(roundedRect: CGRect(x: x, y: y, width: cw, height: ch), cornerRadius: 1)
                g.fill(rect, with: .color((i < lit ? theme.primary : theme.primary.opacity(0.18))))
            }
            g.draw(Text(String(format: "%02d", Int(sec)))
                    .font(small).foregroundColor(theme.secondary),
                   at: CGPoint(x: c.x, y: c.y + R * 0.33), anchor: .center)
        }
    }

    private func drawActivation(_ ctx: inout GraphicsContext, size: CGSize, c: CGPoint, R: CGFloat, p: Double) {
        // Shockwaves
        for (lag, width) in [(0.0, 3.0), (0.15, 1.5)] {
            let q = clamp((p - lag) / (1 - lag))
            guard q > 0 && q < 1 else { continue }
            let rr = R * (0.46 + q * 0.9)
            let ring = Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2))
            glow(ctx, ring, theme.primary, width, intensity: 1 - q)
        }
        // Scan band sweeping down the screen
        let y = size.height * easeOut(p)
        let band = Path(CGRect(x: 0, y: y - 14, width: size.width, height: 18))
        ctx.fill(band, with: .linearGradient(
            Gradient(colors: [.clear, theme.primary.opacity(0.35 * (1 - p)), .clear]),
            startPoint: CGPoint(x: 0, y: y - 14), endPoint: CGPoint(x: 0, y: y + 4)))
    }

    // MARK: - Timing

    /// Progress (0...1) of the activation effect, from a tap or the top of each hour.
    private func pulseProgress(minute: Int, sec: Double) -> Double? {
        let duration = 1.4
        if let start = tapPulseStart {
            let p = date.timeIntervalSince(start) / duration
            if p >= 0 && p < 1 { return p }
        }
        if minute == 0 && sec < duration { return sec / duration }
        return nil
    }

    private func sweepAngle(_ t: Double) -> Double {
        (t * 45).truncatingRemainder(dividingBy: 360) - 90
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

    private func arc(_ c: CGPoint, _ r: CGFloat, _ a0: Double, _ a1: Double) -> Path {
        var p = Path()
        let steps = max(2, Int(abs(a1 - a0) / 3))
        for i in 0...steps {
            let q = pt(c, r, a0 + (a1 - a0) * Double(i) / Double(steps))
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        return p
    }

    private func polygon(_ c: CGPoint, _ r: CGFloat, sides: Int, rotation: Double) -> Path {
        var p = Path()
        for i in 0..<sides {
            let q = pt(c, r, rotation + Double(i) * 360 / Double(sides))
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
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
