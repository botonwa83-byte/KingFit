import SwiftUI
import UIKit

struct BreathingPhase {
    let label: String
    let seconds: Int
    let scale: CGFloat
    let instruction: String
}

enum BreathingPattern: String, CaseIterable, Identifiable {
    case longExhale = "长呼气减压"
    case box = "箱式专注"
    case sleep = "4-7-8 助眠"
    case gentle = "平缓呼吸"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .longExhale: return "呼气比吸气长，快速降低生理激发"
        case .box: return "稳定注意力，适合高压间隙"
        case .sleep: return "延长呼气，帮助入睡"
        case .gentle: return "轻量放松，任何时间都可练习"
        }
    }

    var minutes: Int {
        switch self {
        case .longExhale: return 3
        case .box: return 4
        case .sleep: return 4
        case .gentle: return 3
        }
    }

    var colors: [Color] {
        switch self {
        case .longExhale: return [Color(hex: 0x4FACFE), Color(hex: 0x5B3CC4)]
        case .box: return [Color(hex: 0x34E0A1), Color(hex: 0x11998E)]
        case .sleep: return [Color(hex: 0x9D7BFF), Color(hex: 0x4B2FA8)]
        case .gentle: return [Color(hex: 0xFFB347), Color(hex: 0xFF8008)]
        }
    }

    var phases: [BreathingPhase] {
        switch self {
        case .longExhale:
            return [
                BreathingPhase(label: "吸气", seconds: 4, scale: 1.30, instruction: "用鼻子缓慢吸气"),
                BreathingPhase(label: "呼气", seconds: 6, scale: 0.72, instruction: "用嘴慢慢呼气，再长一点")
            ]
        case .box:
            return [
                BreathingPhase(label: "吸气", seconds: 4, scale: 1.30, instruction: "吸气，数到四"),
                BreathingPhase(label: "屏息", seconds: 4, scale: 1.30, instruction: "轻轻屏住"),
                BreathingPhase(label: "呼气", seconds: 4, scale: 0.72, instruction: "缓慢呼气"),
                BreathingPhase(label: "停顿", seconds: 4, scale: 0.72, instruction: "自然停顿")
            ]
        case .sleep:
            return [
                BreathingPhase(label: "吸气", seconds: 4, scale: 1.30, instruction: "安静吸气"),
                BreathingPhase(label: "屏息", seconds: 7, scale: 1.30, instruction: "放松肩膀，轻轻屏住"),
                BreathingPhase(label: "呼气", seconds: 8, scale: 0.72, instruction: "发出轻微的呼气声")
            ]
        case .gentle:
            return [
                BreathingPhase(label: "吸气", seconds: 5, scale: 1.22, instruction: "自然地吸气"),
                BreathingPhase(label: "呼气", seconds: 5, scale: 0.78, instruction: "自然地呼气")
            ]
        }
    }
}

/// Immersive, full-screen breathing guide with a breathing orb, gentle haptics
/// on every phase change and a real session duration tracked on completion.
struct BreathingSessionView: View {
    let pattern: BreathingPattern
    let onComplete: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var phaseIndex = 0
    @State private var remaining = 4
    @State private var elapsedSeconds = 0
    @State private var finished = false
    @State private var isRunning = true
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var phase: BreathingPhase { pattern.phases[phaseIndex] }

    var body: some View {
        ZStack {
            LinearGradient(colors: pattern.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            AmbientGlow(colors: pattern.colors)

            if finished {
                completion
            } else {
                session
            }
        }
        .onAppear { remaining = pattern.phases[0].seconds }
        .onReceive(timer) { _ in tick() }
    }

    private var session: some View {
        VStack(spacing: 28) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.title3.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 38, height: 38)
                        .background(.white.opacity(0.16), in: Circle())
                }
                Spacer()
                Text(pattern.rawValue)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(.horizontal, 8)

            Spacer(minLength: 10)

            ZStack {
                Circle().fill(.white.opacity(0.08))
                Circle().fill(
                    RadialGradient(colors: [.white.opacity(0.55), .white.opacity(0.06)],
                                   center: .center, startRadius: 10, endRadius: 130)
                )
                Text("\(remaining)")
                    .font(.system(size: 46, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            .frame(width: 230, height: 230)
            .scaleEffect(phase.scale)
            .animation(.easeInOut(duration: Double(max(phase.seconds, 1))), value: phaseIndex)

            VStack(spacing: 8) {
                Text(phase.label)
                    .font(.title.bold())
                    .foregroundStyle(.white)
                Text(phase.instruction)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }

            Text("已练习 \(elapsedSeconds / 60) 分 \(elapsedSeconds % 60) 秒")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))

            Spacer(minLength: 20)
        }
        .padding()
    }

    private var completion: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark")
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 96, height: 96)
                .background(.white.opacity(0.18), in: Circle())

            Text("练习完成")
                .font(.title.bold())
                .foregroundStyle(.white)
            Text("坚持 \(max(1, elapsedSeconds / 60)) 分钟，身体已经有时间慢下来。")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)

            Button {
                onComplete(max(1, elapsedSeconds / 60))
                dismiss()
            } label: {
                Text("完成")
                    .font(.headline)
                    .foregroundStyle(pattern.colors.last ?? .accentColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.white, in: Capsule())
            }
            .padding(.horizontal, 40)
        }
    }

    private func tick() {
        guard isRunning, !finished else { return }
        elapsedSeconds += 1
        if remaining <= 1 {
            if phaseIndex + 1 < pattern.phases.count {
                phaseIndex += 1
                remaining = pattern.phases[phaseIndex].seconds
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            } else {
                isRunning = false
                finished = true
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        } else {
            remaining -= 1
        }
    }
}
