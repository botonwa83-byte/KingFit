import SwiftUI
import HealthyKingKit

/// Native-Health-style recovery card: white surface, thin tinted progress ring,
/// one large number and a plain-language interpretation. The status color is
/// the only accent; no decorative gradient competes with the data.
struct RecoveryRingView: View {
    let result: RecoveryScoreResult?
    @ScaledMetric private var ringSize: CGFloat = 104

    private var fraction: Double {
        guard let result else { return 0 }
        return Double(result.score) / 100.0
    }

    private var tint: Color {
        result?.band.soloColor ?? Color(hex: 0x9AA0A6)
    }

    var body: some View {
        HStack(spacing: 16) {
            ZStack(alignment: .bottomTrailing) {
                ring
                MascotView(mood: MascotMood(recovery: result?.band ?? .moderate), size: 40, showsLeaf: false)
                    .offset(x: 6, y: 4)
            }
            .frame(width: ringSize, height: ringSize)

            VStack(alignment: .leading, spacing: 5) {
                Text("恢复评分")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(result?.band.rawValue ?? "—")
                    .font(.title3.bold())
                detailText
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.quaternary, lineWidth: 0.5)
        }
    }

    @ViewBuilder
    private var detailText: some View {
        if let result, !result.isReliable {
            Label("基线校准中", systemImage: "hourglass")
                .font(.caption2)
                .foregroundStyle(.secondary)
        } else if let result {
            Text(result.band.gentleMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            Text("基于你的个人基线")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(.quaternary, lineWidth: 11)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(tint, style: StrokeStyle(lineWidth: 11, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.7), value: fraction)

            if let result {
                Text("\(result.score)")
                    .font(.system(size: ringSize * 0.33, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            } else {
                ProgressView().tint(tint)
            }
        }
        .frame(width: ringSize, height: ringSize)
    }
}

private extension RecoveryBand {
    var gentleMessage: String {
        switch self {
        case .needsRest: return "今天对自己温柔些，优先安排恢复。"
        case .moderate: return "状态平稳，按计划正常活动即可。"
        case .primed: return "身体已准备好，可以放心发力。"
        }
    }
}
