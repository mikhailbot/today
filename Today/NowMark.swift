import SwiftUI

// How the app draws time. On the day page the past is grey bars, the present a dot on a line and the
// future light bars, each in its theme colour (`.past`, `.now`, `.future`). The icon draws the same
// day as an arc.

/// The dot that marks now, with its soft halo. A pulsing dot sends a slow ripple out from the
/// halo, like a clock ticking; it holds still when Reduce Motion is on.
struct NowDot: View {
    var size: CGFloat = 10
    var pulses = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Circle()
            .fill(.now)
            .frame(width: size, height: size)
            .background(Circle().fill(.now.opacity(0.25)).padding(-size * 0.3))
            .background {
                if pulses && !reduceMotion {
                    PhaseAnimator([false, true]) { spread in
                        Circle()
                            .fill(.now.opacity(0.4))
                            .scaleEffect(spread ? 2.4 : 1)
                            .opacity(spread ? 0 : 1)
                    } animation: { spread in
                        spread ? .easeOut(duration: 2.4) : nil
                    }
                }
            }
    }
}

/// The dot at the start of a line running to the trailing edge.
struct NowLine: View {
    var dot: CGFloat = 10
    var thickness: CGFloat = 2.5

    var body: some View {
        HStack(spacing: 0) {
            NowDot(size: dot, pulses: true)
            Capsule()
                .fill(.now)
                .frame(height: thickness)
                .padding(.leading, -2)
        }
        .frame(height: dot * 1.6)
    }
}

/// The day page in miniature, for the Settings theme previews. `reveal` draws it in from 0 to 1:
/// the past bars first, then the dot and its line, then the future.
struct DayBars: View, Animatable {
    var reveal: Double = 1

    var animatableData: Double {
        get { reveal }
        set { reveal = newValue }
    }

    /// How far through its own stretch of the reveal one piece is, 0...1.
    private func stage(_ from: Double, _ to: Double) -> CGFloat {
        CGFloat(min(max((reveal - from) / (to - from), 0), 1))
    }

    var body: some View {
        let past = stage(0, 0.4), now = stage(0.3, 0.75), future = stage(0.55, 1)
        Canvas { context, size in
            let s = min(size.width / 76, size.height / 72)
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: (x - 12) * s, y: (y - 14) * s) }
            func bar(_ y: CGFloat, from x1: CGFloat, to x2: CGFloat, width: CGFloat, grown t: CGFloat,
                     _ shading: GraphicsContext.Shading) {
                guard t > 0 else { return }
                var path = Path()
                path.move(to: p(x1, y))
                path.addLine(to: p(x1 + (x2 - x1) * t, y))
                context.stroke(path, with: shading, style: StrokeStyle(lineWidth: width * s, lineCap: .round))
            }
            bar(22, from: 24, to: 64, width: 7, grown: past, .style(.past))
            bar(34, from: 24, to: 50, width: 7, grown: past, .style(.past))
            bar(66, from: 24, to: 78, width: 7, grown: future, .style(.future))
            bar(78, from: 24, to: 58, width: 7, grown: future, .style(.future))
            bar(50, from: 22, to: 84, width: 5, grown: now, .style(.now))
            let c = p(22, 50), r = 8 * s * min(now * 2, 1)
            context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .style(.now))
        }
        .aspectRatio(76 / 72, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// The icon's mark, the day as the sun's path: hours gone dim, now as a dot with a gap cut around it,
/// hours left bright. Geometry matches the AppIcon files and `LaunchMark.svg`, in a 100-unit square.
/// `reveal` draws it in from 0 to 1 in the same order.
private struct DayArc: View, Animatable {
    let colors: Theme.IconColors
    var reveal: Double

    var animatableData: Double {
        get { reveal }
        set { reveal = newValue }
    }

    var body: some View {
        let past = stage(0, 0.35), now = stage(0.3, 0.5), left = stage(0.4, 1)
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            func dot(_ radius: CGFloat) -> Path {
                let r = radius * now
                return Path(ellipseIn: CGRect(x: 34 - r, y: 39.3 - r, width: 2 * r, height: 2 * r))
            }
            context.fill(dot(12), with: .color(colors.now))
            context.clip(to: dot(17), options: .inverse)
            func arc(from start: Double, sweep: Double, grown t: Double, _ color: Color) {
                guard t > 0 else { return }
                var path = Path()
                path.addArc(center: CGPoint(x: 50, y: 67), radius: 32, startAngle: .degrees(start),
                            endAngle: .degrees(start + sweep * t), clockwise: false)
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 12, lineCap: .round))
            }
            arc(from: 180, sweep: 60, grown: past, colors.past)
            arc(from: 240, sweep: 120, grown: left, colors.left)
        }
    }

    /// How far through its own stretch of the reveal one piece is, 0...1.
    private func stage(_ from: Double, _ to: Double) -> Double {
        min(max((reveal - from) / (to - from), 0), 1)
    }
}

/// The app's icon in the theme's colours. An animated one draws its mark in when it appears,
/// or shows complete when Reduce Motion is on.
struct AppMark: View {
    let size: CGFloat
    var animated = false
    @State private var reveal = 0.0
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
        let colors = theme.iconColors(scheme)
        DayArc(colors: colors, reveal: animated && !reduceMotion ? reveal : 1)
            .frame(width: size, height: size)
            .background(LinearGradient(colors: [colors.top, colors.bottom], startPoint: .top, endPoint: .bottom), in: tile)
            .overlay(tile.stroke(Color(.separator), lineWidth: 0.5))
            .accessibilityHidden(true)
            .onAppear {
                guard animated, !reduceMotion else { return }
                withAnimation(.easeOut(duration: 1.4).delay(0.25)) { reveal = 1 }
            }
    }
}
