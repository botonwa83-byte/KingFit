import SwiftUI

/// Mood for the reporter duck — mirrors the day's overall state.
enum DuckMood {
    case cheerful, calm, sleepy, alert

    var blushOpacity: Double { self == .cheerful ? 0.35 : 0.2 }
}

/// An original cartoon sailor-duck drawn entirely with SwiftUI shapes. It
/// floats, blinks and changes its expression — no image assets, no copyright
/// characters, fully scalable and themeable.
struct CartoonDuck: View {
    let mood: DuckMood
    let size: CGFloat

    @State private var floating = false
    @State private var blinking = false
    @State private var talking = false

    init(mood: DuckMood = .cheerful, size: CGFloat = 150) {
        self.mood = mood
        self.size = size
    }

    private var s: CGFloat { size / 160 }
    private var bodyColor: Color { Color(hex: 0xFFD84D) }
    private var beakColor: Color { Color(hex: 0xFF9A2E) }

    var body: some View {
        ZStack {
            Circle().fill(Color(hex: 0xFFD84D).opacity(0.16))
                .frame(width: size * 1.15, height: size * 1.15)
                .blur(radius: 18 * s)

            VStack(spacing: 0) {
                hat
                head
                bodyLayer
            }
        }
        .frame(width: size, height: size * 1.15)
        .offset(y: floating ? -5 * s : 4 * s)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                floating = true
            }
            Timer.scheduledTimer(withTimeInterval: 3.6, repeats: true) { _ in
                DispatchQueue.main.async { blink() }
            }
        }
        .onReceive(Timer.publish(every: 0.55, on: .main, in: .common).autoconnect()) { _ in
            withAnimation(.easeInOut(duration: 0.18)) { talking.toggle() }
        }
    }

    // MARK: - Sailor hat

    private var hat: some View {
        ZStack {
            Ellipse().fill(Color(hex: 0x2E86DE))
                .frame(width: 74 * s, height: 30 * s)
            Rectangle().fill(Color(hex: 0x2E86DE))
                .frame(width: 62 * s, height: 18 * s)
                .offset(y: -14 * s)
            Ellipse().fill(Color(hex: 0x1B5FB8))
                .frame(width: 74 * s, height: 10 * s)
                .offset(y: -22 * s)
            Circle().fill(Color.white)
                .frame(width: 6 * s, height: 6 * s)
                .offset(x: 18 * s, y: -6 * s)
        }
        .offset(y: -8 * s)
        .zIndex(3)
    }

    // MARK: - Head

    private var head: some View {
        ZStack {
            Circle().fill(bodyColor)
                .frame(width: 92 * s, height: 92 * s)

            // cheek
            HStack(spacing: 56 * s) {
                Ellipse().fill(Color(hex: 0xFF8E8E).opacity(mood.blushOpacity))
                    .frame(width: 15 * s, height: 9 * s)
                Ellipse().fill(Color(hex: 0xFF8E8E).opacity(mood.blushOpacity))
                    .frame(width: 15 * s, height: 9 * s)
            }
            .offset(y: 12 * s)

            // eyes
            HStack(spacing: 22 * s) {
                eye
                eye
            }
            .offset(y: -4 * s)

            // beak
            beak
                .offset(y: 16 * s)
        }
        .zIndex(2)
    }

    private var eye: some View {
        ZStack {
            Ellipse().fill(.white)
                .frame(width: 19 * s, height: blinking ? 2.5 * s : 24 * s)
            if !blinking {
                Circle().fill(Color(hex: 0x2B2B33))
                    .frame(width: 10 * s, height: 12 * s)
                Circle().fill(.white)
                    .frame(width: 3.5 * s, height: 3.5 * s)
                    .offset(x: -2.5 * s, y: -3.5 * s)
            }
        }
        .animation(.easeInOut(duration: 0.09), value: blinking)
    }

    private var beak: some View {
        ZStack {
            Ellipse().fill(beakColor)
                .frame(width: 38 * s, height: talking ? 15 * s : 11 * s)
            Ellipse().fill(Color(hex: 0xE8841F))
                .frame(width: 30 * s, height: 5 * s)
                .offset(y: -2 * s)
        }
        .animation(.easeInOut(duration: 0.18), value: talking)
    }

    // MARK: - Body

    private var bodyLayer: some View {
        ZStack {
            Ellipse().fill(bodyColor)
                .frame(width: 74 * s, height: 60 * s)
            // sailor scarf
            ZStack {
                Rectangle().fill(Color(hex: 0xE0102A))
                    .frame(width: 50 * s, height: 9 * s)
                Triangle()
                    .fill(Color(hex: 0xC00E26))
                    .frame(width: 14 * s, height: 20 * s)
                    .offset(x: 10 * s, y: 14 * s)
            }
            .offset(y: -18 * s)
            // wing
            Ellipse().fill(Color(hex: 0xF5C933))
                .frame(width: 18 * s, height: 34 * s)
                .rotationEffect(.degrees(-28))
                .offset(x: -38 * s, y: 6 * s)
        }
        .offset(y: -14 * s)
        .zIndex(1)
    }

    private func blink() {
        withAnimation(.easeInOut(duration: 0.07)) { blinking = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.easeInOut(duration: 0.07)) { blinking = false }
        }
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
