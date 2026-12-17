import SwiftUI

/// Soft, layered surface used across the redesigned screens. A subtle tint
/// gradient plus a hairline border creates depth without the flat "gray box"
/// look of plain grouped lists.
struct SoftSurface: ViewModifier {
    var tint: Color = .accentColor
    var cornerRadius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .background(
                LinearGradient(
                    colors: [Color(uiColor: .secondarySystemBackground), Color(uiColor: .systemBackground)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(tint.opacity(0.14), lineWidth: 0.8)
            }
            .shadow(color: tint.opacity(0.06), radius: 14, x: 0, y: 6)
    }
}

extension View {
    func softSurface(tint: Color = .accentColor, cornerRadius: CGFloat = 22) -> some View {
        modifier(SoftSurface(tint: tint, cornerRadius: cornerRadius))
    }
}

/// Animated gradient progress ring, used for stress and breathing sessions.
struct GradientRing: View {
    let progress: Double
    let colors: [Color]
    var lineWidth: CGFloat = 14
    var backgroundOpacity: Double = 0.12

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                Circle()
                    .stroke(colors.first?.opacity(backgroundOpacity) ?? Color.gray.opacity(0.2), lineWidth: lineWidth)
                Circle()
                    .trim(from: 0, to: min(max(progress, 0), 1))
                    .stroke(
                        AngularGradient(gradient: Gradient(colors: colors), center: .center, startAngle: .degrees(-90), endAngle: .degrees(270)),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.8, dampingFraction: 0.8), value: progress)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Ambient glow used behind hero cards to make the screen feel crafted rather
/// than a stack of system cells.
struct AmbientGlow: View {
    let colors: [Color]
    var body: some View {
        ZStack {
            if let first = colors.first {
                Circle().fill(first.opacity(0.22)).frame(width: 260, height: 260)
                    .blur(radius: 60).offset(x: 110, y: -120)
            }
            if let last = colors.last {
                Circle().fill(last.opacity(0.18)).frame(width: 220, height: 220)
                    .blur(radius: 50).offset(x: -120, y: 130)
            }
        }
        .allowsHitTesting(false)
    }
}
