import SwiftUI
import HealthyKingKit

/// Mood drives the mascot's expression and color palette.
enum MascotMood: Sendable {
    case happy
    case calm
    case sleepy
    case alert
    case curious

    var palette: [Color] {
        switch self {
        case .happy:   return [Color(hex: 0xFF9A7B), Color(hex: 0xE0102A)]
        case .calm:    return [Color(hex: 0x6FE3D2), Color(hex: 0x2563EB)]
        case .sleepy:  return [Color(hex: 0xBCA6F5), Color(hex: 0x5B3CC4)]
        case .alert:   return [Color(hex: 0xFFD66B), Color(hex: 0xFF8008)]
        case .curious: return [Color(hex: 0x9CE8B8), Color(hex: 0x16A34A)]
        }
    }

    var cheekColor: Color {
        self == .sleepy ? Color(hex: 0xD9C8FF).opacity(0.85) : Color.white.opacity(0.38)
    }

    init(recovery band: RecoveryBand) {
        switch band {
        case .primed: self = .happy
        case .moderate: self = .calm
        case .needsRest: self = .sleepy
        }
    }

    init(stress band: StressBand) {
        switch band {
        case .calm: self = .happy
        case .balanced: self = .calm
        case .tense: self = .curious
        case .overloaded: self = .alert
        }
    }
}

/// A cute, fully vector health sprite drawn in SwiftUI — no image assets, no
/// network. It breathes, floats and blinks, and its face reflects the current
/// state (recovery band, stress band, empty state, ...).
struct MascotView: View {
    let mood: MascotMood
    let size: CGFloat
    var showsLeaf: Bool = true

    @State private var floating = false
    @State private var breathing = false
    @State private var eyesClosed = false

    init(mood: MascotMood = .happy, size: CGFloat = 72, showsLeaf: Bool = true) {
        self.mood = mood
        self.size = size
        self.showsLeaf = showsLeaf
    }

    private var s: CGFloat { size / 100 }

    var body: some View {
        ZStack {
            Circle()
                .fill(mood.palette.first?.opacity(0.22) ?? Color.clear)
                .frame(width: size * 1.3, height: size * 1.3)
                .blur(radius: 14 * s)

            Circle()
                .fill(LinearGradient(colors: mood.palette, startPoint: .topLeading, endPoint: .bottomTrailing))

            Ellipse()
                .fill(Color.white.opacity(0.22))
                .frame(width: 44 * s, height: 26 * s)
                .rotationEffect(.degrees(-22))
                .offset(x: -16 * s, y: -24 * s)

            if showsLeaf {
                leaf
            }

            face
        }
        .frame(width: size, height: size)
        .scaleEffect(breathing ? 1.035 : 1.0)
        .offset(y: floating ? -3 * s : 3 * s)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                floating = true
            }
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                breathing = true
            }
        }
        .onReceive(Timer.publish(every: 4.2, on: .main, in: .common).autoconnect()) { _ in
            blink()
        }
        .accessibilityLabel("状态小助手")
    }

    private var leaf: some View {
        ZStack {
            Ellipse()
                .fill(LinearGradient(colors: [Color(hex: 0x8BE59B), Color(hex: 0x16A34A)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 13 * s, height: 24 * s)
                .offset(x: 5 * s, y: -12 * s)
            Ellipse()
                .fill(Color(hex: 0x6FD98A))
                .frame(width: 11 * s, height: 19 * s)
                .rotationEffect(.degrees(48))
                .offset(x: -7 * s, y: -9 * s)
        }
        .offset(y: -46 * s)
    }

    private var face: some View {
        VStack(spacing: 0) {
            HStack(spacing: 24 * s) {
                eye
                eye
            }
            .offset(y: -2 * s)

            HStack(spacing: 52 * s) {
                cheek
                cheek
            }
            .offset(y: 9 * s)

            mouth
                .offset(y: 14 * s)
        }
    }

    private var eye: some View {
        ZStack {
            Ellipse()
                .fill(Color.white)
                .frame(width: 18 * s, height: eyesClosed ? 3 * s : 22 * s)
            if !eyesClosed {
                Circle()
                    .fill(Color(hex: 0x3A1C33))
                    .frame(width: 10 * s, height: 12 * s)
                    .offset(y: 1 * s)
                Circle()
                    .fill(Color.white)
                    .frame(width: 3.4 * s, height: 3.4 * s)
                    .offset(x: -2.2 * s, y: -3 * s)
            }
        }
        .animation(.easeInOut(duration: 0.09), value: eyesClosed)
    }

    private var cheek: some View {
        Ellipse()
            .fill(mood.cheekColor)
            .frame(width: 16 * s, height: 9 * s)
    }

    @ViewBuilder
    private var mouth: some View {
        switch mood {
        case .happy:
            smile(width: 24 * s, depth: 12 * s)
        case .calm:
            smile(width: 16 * s, depth: 6 * s)
        case .curious:
            Ellipse().fill(Color.white).frame(width: 11 * s, height: 7 * s)
        case .sleepy:
            Capsule().fill(Color.white).frame(width: 9 * s, height: 4 * s)
        case .alert:
            Circle().fill(Color.white).frame(width: 9 * s, height: 9 * s)
        }
    }

    private func smile(width: CGFloat, depth: CGFloat) -> some View {
        Path { path in
            path.move(to: CGPoint(x: 0, y: 0))
            path.addQuadCurve(to: CGPoint(x: width, y: 0),
                              control: CGPoint(x: width / 2, y: depth))
        }
        .stroke(Color.white, style: StrokeStyle(lineWidth: 3 * s, lineCap: .round))
        .frame(width: width, height: depth + 4 * s)
    }

    private func blink() {
        withAnimation(.easeInOut(duration: 0.08)) { eyesClosed = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation(.easeInOut(duration: 0.08)) { eyesClosed = false }
        }
    }
}
