import SwiftUI

/// Draws one frame of a realistic analogue face: anodised chapter ring with
/// printed markers, recessed black dial, lacquered hands with cast shadows,
/// domed hub and a faint crystal reflection. Light comes from the top left.
struct FaceRenderer {
    let date: Date
    /// When the face appeared: the hands spring from 12 to the current time.
    let wakeStart: Date
    /// Last tap: the lacquer and markers "charge" with a soft lume glow.
    let tapStart: Date?
    let theme: Theme
    let dimmed: Bool

    func draw(in ctx: inout GraphicsContext, size: CGSize) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let R = min(size.width, size.height) / 2 - 1
        let dialR = R * 0.62  // thick ring, as on the reference

        let comps = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond, .day], from: date)
        let minute = Double(comps.minute ?? 0)
        let sec = Double(comps.second ?? 0) + Double(comps.nanosecond ?? 0) / 1e9
        let hour = Double((comps.hour ?? 0) % 12)

        // Hands set themselves with a gently under-damped spring (damping 0.8, response 0.6 s).
        let s = dimmed ? 0 : springRemaining(date.timeIntervalSince(wakeStart), response: 0.6, damping: 0.8)
        let hourA = (hour + minute / 60 + sec / 3600) * 30 * (1 - s)
        let minA = (minute + sec / 60) * 6 * (1 - s)
        let secA = sec * 6 * (1 - s)
        let lume = dimmed ? 0 : lumeLevel(minute: Int(minute), sec: sec)

        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
        drawDial(&ctx, c: c, r: dialR, R: R)
        drawDateWindow(&ctx, c: c, R: R, dialR: dialR, day: comps.day ?? 1)
        drawRing(&ctx, c: c, R: R, inner: dialR, lume: lume)

        drawHand(&ctx, c: c, angle: hourA, blade: bladePath(length: R * 0.4, width: R * 0.075, tail: R * 0.1), lift: 1.6, lume: lume)
        drawHand(&ctx, c: c, angle: minA, blade: bladePath(length: R * 0.56, width: R * 0.055, tail: R * 0.12), lift: 2.4, lume: lume)
        if !dimmed { drawSecondsHand(&ctx, c: c, angle: secA, R: R) }
        drawHub(&ctx, c: c, R: R, lume: lume)
        if !dimmed { drawCrystal(&ctx, c: c, R: R) }
    }

    // MARK: - Dial

    private func drawDial(_ ctx: inout GraphicsContext, c: CGPoint, r: CGFloat, R: CGFloat) {
        let dial = Path(ellipseIn: square(c, r))
        if dimmed {
            ctx.fill(dial, with: .color(.black))
        } else {
            ctx.fill(dial, with: .radialGradient(Gradient(colors: [Color(hex: 0x14121B), Color(hex: 0x050407)]),
                                                 center: c, startRadius: 0, endRadius: r))
            // Fine sunburst finish
            var rays = Path()
            for i in 0..<180 {
                let a = Double(i) * 2
                rays.move(to: pt(c, r * 0.14, a))
                rays.addLine(to: pt(c, r * 0.9, a))
            }
            ctx.stroke(rays, with: .color(Color.white.opacity(0.018)), lineWidth: 0.5)
            // Recess: the raised ring casts a shadow onto the top-left of the dial
            ctx.fill(dial, with: .radialGradient(
                Gradient(stops: [.init(color: .clear, location: 0.8), .init(color: .black.opacity(0.85), location: 1)]),
                center: CGPoint(x: c.x + R * 0.05, y: c.y + R * 0.07), startRadius: 0, endRadius: r * 1.06))
        }
        // Printed minute track
        var track = Path()
        for i in 0..<60 {
            let a = -90 + Double(i) * 6
            let inner = i % 5 == 0 ? r * 0.9 : r * 0.935
            track.move(to: pt(c, inner, a))
            track.addLine(to: pt(c, r * 0.965, a))
        }
        ctx.stroke(track, with: .color(Color.white.opacity(dimmed ? 0.2 : 0.38)), lineWidth: 0.6)
    }

    private func drawDateWindow(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, dialR: CGFloat, day: Int) {
        let w = R * 0.15, h = R * 0.105
        let rect = CGRect(x: c.x + dialR * 0.64 - w / 2, y: c.y - h / 2, width: w, height: h)
        let frame = Path(roundedRect: rect, cornerRadius: h * 0.18)
        ctx.fill(frame, with: .color(dimmed ? Color(hex: 0x2A2830) : Color(hex: 0xE8E6EE)))
        if !dimmed {
            // Inner shadow along the top edge: the disc sits below the dial
            ctx.fill(frame, with: .linearGradient(
                Gradient(colors: [.black.opacity(0.45), .clear]),
                startPoint: CGPoint(x: rect.midX, y: rect.minY), endPoint: CGPoint(x: rect.midX, y: rect.minY + h * 0.35)))
            ctx.stroke(frame, with: .color(theme.ringShade), lineWidth: 1.2)
        }
        ctx.draw(Text("\(day)")
                    .font(.system(size: h * 0.72, weight: .semibold, design: .default).monospacedDigit())
                    .foregroundColor(dimmed ? .white.opacity(0.5) : Color(hex: 0x16141C)),
                 at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
    }

    // MARK: - Chapter ring

    private func drawRing(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, inner: CGFloat, lume: Double) {
        var ring = Path(ellipseIn: square(c, R))
        ring.addEllipse(in: square(c, inner))
        let eo = FillStyle(eoFill: true)

        if dimmed {
            ctx.fill(ring, with: .color(theme.ringShade.opacity(0.6)), style: eo)
        } else {
            // Circular-brushed metal: two broad sheens opposite each other
            ctx.fill(ring, with: .conicGradient(
                Gradient(colors: [theme.ring, theme.ringLight, theme.ring, theme.ringShade,
                                  theme.ring, theme.ringLight, theme.ring, theme.ringShade, theme.ring]),
                center: c, angle: .degrees(-45)), style: eo)
            // Brushing grain
            for i in 0..<20 {
                let r = inner + (R - inner) * CGFloat(i) / 20
                ctx.stroke(Path(ellipseIn: square(c, r)),
                           with: .color(Color.white.opacity(0.012 + rnd(i) * 0.025)), lineWidth: 0.5)
            }
            // Bevels: outer edge lit top-left, inner step lit bottom-right
            let tl = CGPoint(x: c.x - R, y: c.y - R), br = CGPoint(x: c.x + R, y: c.y + R)
            ctx.stroke(Path(ellipseIn: square(c, R - 0.5)), with: .linearGradient(
                Gradient(colors: [.white.opacity(0.4), .black.opacity(0.5)]), startPoint: tl, endPoint: br), lineWidth: 1)
            ctx.stroke(Path(ellipseIn: square(c, inner + 0.6)), with: .linearGradient(
                Gradient(colors: [.black.opacity(0.7), .white.opacity(0.3)]), startPoint: tl, endPoint: br), lineWidth: 1.2)
        }

        // Printed markers
        let markers = markerPath(c: c, R: R, inner: inner)
        if dimmed {
            ctx.fill(markers, with: .color(Color.white.opacity(0.5)))
        } else {
            var printed = ctx
            printed.addFilter(.shadow(color: .black.opacity(0.5), radius: 0.4, x: 0.4, y: 0.6))
            printed.fill(markers, with: .color(Color(hex: 0xEEECF3)))
            if lume > 0 {
                var glow = ctx
                glow.blendMode = .plusLighter
                glow.addFilter(.blur(radius: 3))
                glow.fill(markers, with: .color(Color(hex: 0xF6F1DC).opacity(0.55 * lume)))
            }
        }
    }

    /// Sixteen evenly spaced printed blocks, each a long bar with a short
    /// companion bar (doubled at 12), with a small dot between each pair.
    private func markerPath(c: CGPoint, R: CGFloat, inner: CGFloat) -> Path {
        var p = Path()
        let mid = (R + inner) / 2
        let len = (R - inner) * 0.42
        let count = 16
        for i in 0..<(count * 2) {
            let a = -90 + Double(i) * 360 / Double(count * 2)
            var local = Path()
            if i % 2 == 0 {
                let n = i / 2
                let w = R * 0.03
                if n == 0 {
                    local.addRect(CGRect(x: -w * 1.4, y: -len / 2, width: w, height: len))
                    local.addRect(CGRect(x: w * 0.4, y: -len / 2, width: w, height: len))
                } else {
                    local.addRect(CGRect(x: -w / 2, y: -len / 2, width: w, height: len))
                    // Short companion bar on alternating sides gives a glyph-like rhythm
                    let x = n % 2 == 0 ? w * 0.8 : -w * 1.3
                    local.addRect(CGRect(x: x, y: -len / 2, width: w * 0.5, height: len * 0.5))
                }
            } else {
                let d = R * 0.022
                local.addRect(CGRect(x: -d / 2, y: -d / 2, width: d, height: d))
            }
            let o = pt(c, mid, a)
            let t = CGAffineTransform(translationX: o.x, y: o.y).rotated(by: (a + 90) * .pi / 180)
            p.addPath(local.applying(t))
        }
        return p
    }

    // MARK: - Hands

    private struct Blade {
        let left: Path
        let right: Path
        let outline: Path
        let length: CGFloat
        let tail: CGFloat
    }

    /// A sword-shaped blade pointing up (-y), widest near the tip, with a short tail.
    private func bladePath(length L: CGFloat, width w: CGFloat, tail: CGFloat) -> Blade {
        let tip = CGPoint(x: 0, y: -L)
        let shoulderY = -L * 0.8
        var left = Path()
        left.move(to: tip)
        left.addLine(to: CGPoint(x: -w / 2, y: shoulderY))
        left.addLine(to: CGPoint(x: -w * 0.32, y: tail))
        left.addLine(to: CGPoint(x: 0, y: tail))
        left.closeSubpath()
        var right = Path()
        right.move(to: tip)
        right.addLine(to: CGPoint(x: w / 2, y: shoulderY))
        right.addLine(to: CGPoint(x: w * 0.32, y: tail))
        right.addLine(to: CGPoint(x: 0, y: tail))
        right.closeSubpath()
        var outline = Path()
        outline.move(to: tip)
        outline.addLine(to: CGPoint(x: w / 2, y: shoulderY))
        outline.addLine(to: CGPoint(x: w * 0.32, y: tail))
        outline.addLine(to: CGPoint(x: -w * 0.32, y: tail))
        outline.addLine(to: CGPoint(x: -w / 2, y: shoulderY))
        outline.closeSubpath()
        return Blade(left: left, right: right, outline: outline, length: L, tail: tail)
    }

    private func drawHand(_ ctx: inout GraphicsContext, c: CGPoint, angle: Double,
                          blade: Blade, lift: CGFloat, lume: Double) {
        let t = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: angle * .pi / 180)
        let outline = blade.outline.applying(t)
        if dimmed {
            ctx.fill(outline, with: .color(theme.primaryShade.opacity(0.55)))
            return
        }
        // Cast shadow: higher hands throw longer, softer shadows
        var shadow = ctx
        shadow.addFilter(.shadow(color: .black.opacity(0.7), radius: lift, x: lift * 0.6, y: lift))
        shadow.fill(outline, with: .color(theme.primaryShade))
        // Two lacquered facets with a light ridge between them
        ctx.fill(blade.left.applying(t), with: .color(theme.primary))
        ctx.fill(blade.right.applying(t), with: .color(theme.primaryShade))
        var ridge = Path()
        ridge.move(to: CGPoint(x: 0, y: -blade.length))
        ridge.addLine(to: CGPoint(x: 0, y: blade.tail))
        ctx.stroke(ridge.applying(t), with: .color(theme.primaryEdge.opacity(0.7)), lineWidth: 0.5)
        if lume > 0 {
            var glow = ctx
            glow.blendMode = .plusLighter
            glow.addFilter(.blur(radius: 4))
            glow.fill(outline, with: .color(theme.primary.opacity(0.6 * lume)))
        }
    }

    private func drawSecondsHand(_ ctx: inout GraphicsContext, c: CGPoint, angle: Double, R: CGFloat) {
        let t = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: angle * .pi / 180)
        var needle = Path()
        needle.addRoundedRect(in: CGRect(x: -0.6, y: -R * 0.6, width: 1.2, height: R * 0.76),
                              cornerSize: CGSize(width: 0.6, height: 0.6))
        needle.addEllipse(in: CGRect(x: -R * 0.028, y: R * 0.08, width: R * 0.056, height: R * 0.056))
        var shadow = ctx
        shadow.addFilter(.shadow(color: .black.opacity(0.6), radius: 2.5, x: 2, y: 3))
        shadow.fill(needle.applying(t), with: .color(Color(hex: 0xD9D7E0)))
        var tip = Path()
        tip.addRect(CGRect(x: -0.6, y: -R * 0.6, width: 1.2, height: R * 0.08))
        ctx.fill(tip.applying(t), with: .color(theme.primary))
    }

    private func drawHub(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat, lume: Double) {
        let tl = CGPoint(x: c.x - R * 0.1, y: c.y - R * 0.1), br = CGPoint(x: c.x + R * 0.1, y: c.y + R * 0.1)
        if dimmed {
            ctx.fill(Path(ellipseIn: square(c, R * 0.06)), with: .color(theme.primaryShade.opacity(0.55)))
            ctx.fill(Path(ellipseIn: square(c, R * 0.025)), with: .color(.black))
            return
        }
        // Metal collar
        var shadow = ctx
        shadow.addFilter(.shadow(color: .black.opacity(0.7), radius: 3, x: 2, y: 3))
        shadow.fill(Path(ellipseIn: square(c, R * 0.085)), with: .linearGradient(
            Gradient(colors: [theme.ringLight, theme.ringShade]), startPoint: tl, endPoint: br))
        // Lacquer ring, black gap and a polished domed cap
        ctx.fill(Path(ellipseIn: square(c, R * 0.064)), with: .linearGradient(
            Gradient(colors: [theme.primaryEdge, theme.primary, theme.primaryShade]), startPoint: tl, endPoint: br))
        ctx.fill(Path(ellipseIn: square(c, R * 0.042)), with: .color(Color(hex: 0x0A090D)))
        ctx.fill(Path(ellipseIn: square(c, R * 0.024)), with: .radialGradient(
            Gradient(colors: [.white, Color(hex: 0x9A98A3), Color(hex: 0x3A3842)]),
            center: CGPoint(x: c.x - R * 0.008, y: c.y - R * 0.008), startRadius: 0, endRadius: R * 0.03))
        if lume > 0 {
            var glow = ctx
            glow.blendMode = .plusLighter
            glow.addFilter(.blur(radius: 5))
            glow.fill(Path(ellipseIn: square(c, R * 0.07)), with: .color(theme.primary.opacity(0.5 * lume)))
        }
    }

    // MARK: - Crystal

    private func drawCrystal(_ ctx: inout GraphicsContext, c: CGPoint, R: CGFloat) {
        var glass = ctx
        glass.clip(to: Path(ellipseIn: square(c, R)))
        glass.fill(Path(square(c, R)), with: .linearGradient(
            Gradient(stops: [.init(color: .white.opacity(0.07), location: 0),
                             .init(color: .white.opacity(0.02), location: 0.45),
                             .init(color: .clear, location: 0.5)]),
            startPoint: CGPoint(x: c.x - R, y: c.y - R), endPoint: CGPoint(x: c.x + R, y: c.y + R)))
        glass.stroke(arc(c, R * 0.96, 200, 250), with: .color(.white.opacity(0.14)),
                     style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
    }

    // MARK: - Motion

    /// Fraction of the distance still to travel for a spring released from rest
    /// (1 at t = 0, settling to 0; briefly negative while it overshoots).
    private func springRemaining(_ t: Double, response: Double, damping z: Double) -> Double {
        guard t > 0 else { return 1 }
        guard t < 4 else { return 0 }
        let w = 2 * .pi / response
        let wd = w * sqrt(1 - z * z)
        return exp(-z * w * t) * (cos(wd * t) + z / sqrt(1 - z * z) * sin(wd * t))
    }

    /// Lume "charge" after a tap or at the top of each hour: quick rise, slow fade.
    private func lumeLevel(minute: Int, sec: Double) -> Double {
        func envelope(_ t: Double) -> Double {
            guard t >= 0 && t < 2.4 else { return 0 }
            return t < 0.25 ? t / 0.25 : exp(-(t - 0.25) * 1.6)
        }
        var level = 0.0
        if let start = tapStart { level = envelope(date.timeIntervalSince(start)) }
        if minute == 0 { level = max(level, envelope(sec)) }
        return level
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
}
