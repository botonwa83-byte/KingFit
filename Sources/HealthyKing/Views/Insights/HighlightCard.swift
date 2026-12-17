import SwiftUI
import HealthyKingKit

/// Apple-Health-style highlight tile: a colored icon, one large number, a
/// short label and a plain-language interpretation. No gradients — the
/// hierarchy comes from typography and tint, matching the system Health app.
struct HighlightCard: View {
    let highlight: InsightHighlight

    private var trendSymbol: String {
        switch highlight.trend {
        case .rising: return "arrow.up.right"
        case .falling: return "arrow.down.right"
        case .stable: return "arrow.right"
        }
    }

    private var trendColor: Color {
        guard let metric = highlight.metric else { return .secondary }
        let favorable = metric.higherIsBetter
            ? highlight.trend == .rising
            : highlight.trend == .falling
        switch highlight.trend {
        case .stable: return .secondary
        default: return favorable ? .green : .orange
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: highlight.category.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(highlight.category.color, in: Circle())
                Spacer()
                Image(systemName: trendSymbol)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(trendColor)
            }

            Text(highlight.value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(highlight.title)
                .font(.subheadline.weight(.semibold))

            Text(highlight.detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.quaternary, lineWidth: 0.5)
        }
    }
}
