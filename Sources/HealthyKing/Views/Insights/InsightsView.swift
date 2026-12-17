import SwiftUI
import HealthyKingKit

enum InsightsRoute: Hashable {
    case trainingLoad
    case healthAge
}

/// The redesigned landing screen, modeled on the system Health app's
/// *Insights* tab: a time-aware summary first, then at-a-glance highlights,
/// then the day's actionable details.
struct InsightsView: View {
    @EnvironmentObject private var dataStore: HealthDataStore
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var highlights: [InsightHighlight] { AppInsightBuilder.highlights(from: dataStore) }
    private var ageResult: HealthAgeResult {
        HealthAgeEngine().calculate(chronologicalAge: dataStore.age, insights: dataStore.insights)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    summaryCard

                    highlightSection

                    todaySection

                    healthAgeTeaser

                    if let error = dataStore.lastError {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
                .responsiveContentWidth()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .refreshable { await dataStore.refresh() }
            .navigationTitle("洞察")
            .navigationDestination(for: MetricType.self) { metric in
                MetricDestinationView(metric: metric)
            }
            .navigationDestination(for: InsightsRoute.self) { route in
                switch route {
                case .trainingLoad: TrainingLoadView()
                case .healthAge: HealthAgeView()
                }
            }
            .overlay {
                if dataStore.isLoading && !dataStore.hasLoadedOnce {
                    ProgressView("加载健康数据…")
                }
            }
        }
        .task {
            if !dataStore.hasLoadedOnce { await dataStore.refresh() }
        }
    }

    // MARK: Time-aware summary

    private var summaryCard: some View {
        ZStack(alignment: .topTrailing) {
            AmbientGlow(colors: Brand.gradient)

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Brand.linear, in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(AppInsightBuilder.greeting())
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    Text("今天的身体状态")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }
                Spacer(minLength: 0)
            }

            Text(AppInsightBuilder.summary(for: dataStore))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.95))
                .fixedSize(horizontal: false, vertical: true)

            if let date = dataStore.insights[.heartRateVariability]?.latestSampleDate {
                Text("数据更新于 \(RelativeDay.label(for: date))")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.7))
            }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Brand.linear, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: Highlights

    private var highlightSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "本期高亮", systemImage: "square.grid.2x2.fill")
            LazyVGrid(columns: AdaptiveColumns(compact: 2, regular: 3).resolve(sizeClass), spacing: 12) {
                ForEach(highlights) { highlight in
                    if let metric = highlight.metric {
                        NavigationLink(value: metric) { HighlightCard(highlight: highlight) }
                            .buttonStyle(.plain)
                    } else {
                        HighlightCard(highlight: highlight)
                    }
                }
            }
        }
    }

    // MARK: Today

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "今日概览", systemImage: "calendar")

            RecoveryRingView(result: dataStore.recovery)

            if let activity = dataStore.todayActivity, activity.hasData {
                HStack(spacing: 10) {
                    ActivityTile(icon: "figure.walk", value: "\(Int(activity.steps))", unit: "步",
                                 colors: [Color(hex: 0x34E0A1), Color(hex: 0x11998E)])
                    ActivityTile(icon: "flame.fill", value: "\(Int(activity.activeEnergyKilocalories))", unit: "千卡",
                                 colors: [Color(hex: 0xFF6B6B), Color(hex: 0xE0102A)])
                    ActivityTile(icon: "stopwatch.fill", value: "\(Int(activity.exerciseMinutes))", unit: "锻炼分",
                                 colors: [Color(hex: 0x4FACFE), Color(hex: 0x2563EB)])
                }
            }

            NavigationLink(value: InsightsRoute.trainingLoad) {
                TrainingLoadCard(result: dataStore.trainingLoad)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Health Age teaser

    private var healthAgeTeaser: some View {
        NavigationLink(value: InsightsRoute.healthAge) {
            HStack(spacing: 16) {
                ZStack {
                    Circle().fill(Color(hex: 0x5B3CC4).opacity(0.12))
                    Image(systemName: "figure.walk.motion")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(Color(hex: 0x5B3CC4))
                }
                .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 4) {
                    Text("健康年龄")
                        .font(.subheadline.weight(.semibold))
                    Text(ageResult.isReliable
                         ? "\(ageResult.healthAge) 岁 · \(ageResult.headline)"
                         : "数据积累中，了解长期健康趋势")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.quaternary, lineWidth: 0.5)
            }
        }
        .buttonStyle(.plain)
    }
}
