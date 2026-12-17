import SwiftUI
import HealthyKingKit

/// Explainable long-horizon view modeled on Apple Health's Longevity tab:
/// one easy-to-read number, followed by exactly which signals move it and why.
struct HealthAgeView: View {
    @EnvironmentObject private var dataStore: HealthDataStore

    private var result: HealthAgeResult {
        HealthAgeEngine().calculate(chronologicalAge: dataStore.age, insights: dataStore.insights)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                hero

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "影响因素", systemImage: "list.bullet")
                    ForEach(result.factors) { factor in
                        factorRow(factor)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.quaternary, lineWidth: 0.5)
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "如何理解这个数字", systemImage: "info.circle")
                    Text(result.explanation)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("健康年龄基于你的个人基线趋势，是长期生活习惯的参考视图，不是医学评估或疾病风险预测。")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.quaternary, lineWidth: 0.5)
                }
            }
            .padding()
            .responsiveContentWidth()
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("健康年龄")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var hero: some View {
        VStack(spacing: 12) {
            Image(systemName: "figure.walk.motion")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Color(hex: 0x5B3CC4), in: Circle())

            Text(result.isReliable ? "\(result.healthAge)" : "—")
                .font(.system(size: 68, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()

            Text(result.isReliable ? "健康年龄 · 岁" : "数据积累中")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))

            if result.isReliable {
                Text(result.headline)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.18), in: Capsule())
            }

            Text("实际年龄 \(result.chronologicalAge) 岁 · 差异 \(result.deltaYears >= 0 ? "+" : "")\(result.deltaYears) 岁")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.75))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(
            LinearGradient(colors: [Color(hex: 0x7B61E8), Color(hex: 0x4B2FA8)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
    }

    private func factorRow(_ factor: HealthAgeFactor) -> some View {
        let normalized = min(abs(factor.impactYears) / 12, 1)
        return HStack(spacing: 12) {
            GradientIconChip(systemName: factor.metric.symbolName,
                             colors: factor.metric.gradientColors, size: 34)
            VStack(alignment: .leading, spacing: 3) {
                Text(factor.metric.displayName)
                    .font(.subheadline.weight(.semibold))
                Text(factor.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(factor.impactYears >= 0 ? "+" : "")\(String(format: "%.1f", factor.impactYears)) 岁")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(factor.impactYears <= 0 ? .green : .orange)
                GeometryReader { geo in
                    Capsule().fill(.quaternary)
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(factor.impactYears <= 0 ? Color.green : Color.orange)
                                .frame(width: geo.size.width * normalized)
                        }
                }
                .frame(width: 70, height: 5)
            }
        }
        .padding(.vertical, 6)
    }
}
