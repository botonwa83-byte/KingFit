import SwiftUI
import HealthyKingKit

/// The "For You" tab: today's actionable guidance, a private weekly review,
/// and a small on-device reading library. No network, no account, no tracking.
struct ForYouView: View {
    @EnvironmentObject private var dataStore: HealthDataStore

    private var recommendation: DailyRecommendation? {
        DailyRecommendation.make(recovery: dataStore.recovery, load: dataStore.trainingLoad)
    }

    private var weekly: WeeklyReport {
        AppInsightBuilder.weeklyReport(from: dataStore)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let recommendation {
                        guidanceCard(recommendation)
                    }

                    weeklySection

                    librarySection
                }
                .padding()
                .responsiveContentWidth()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("为你推荐")
            .navigationDestination(for: WellnessArticle.self) { article in
                ArticleDetailView(article: article)
            }
        }
    }

    private func guidanceCard(_ recommendation: DailyRecommendation) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: recommendation.icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(Brand.linear, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("今日建议")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    Text(recommendation.headline)
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }
                Spacer(minLength: 0)
            }
            Text(recommendation.detail)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.95))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.linear, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var weeklySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: weekly.periodTitle, systemImage: "calendar.badge.clock")
            Text(weekly.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(weekly.changes) { change in
                HStack(spacing: 12) {
                    Image(systemName: change.metric.symbolName)
                        .foregroundStyle(change.metric.gradientColors.last ?? .accentColor)
                        .frame(width: 24)
                    Text(change.metric.displayName)
                        .font(.subheadline)
                    Spacer()
                    Text(change.changeText)
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(change.isImprovement ? .green : .secondary)
                }
                .padding(.vertical, 4)
            }

            Text("所有对比都基于你自己的历史数据，仅供参考。")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.quaternary, lineWidth: 0.5)
        }
    }

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "健康知识库", systemImage: "book.closed.fill")
            ForEach(AppInsightBuilder.articles) { article in
                NavigationLink(value: article) {
                    HStack(spacing: 12) {
                        Image(systemName: article.symbol)
                            .font(.title3)
                            .foregroundStyle(.tint)
                            .frame(width: 30)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(article.title)
                                .font(.subheadline.weight(.semibold))
                            Text("\(article.category) · 约 \(article.minutes) 分钟")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.quaternary, lineWidth: 0.5)
        }
    }
}

private struct ArticleDetailView: View {
    let article: WellnessArticle

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: article.symbol)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 64, height: 64)
                    .background(Brand.linear, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                Text(article.title)
                    .font(.title2.bold())
                Text("\(article.category) · 约 \(article.minutes) 分钟阅读")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(article.body)
                    .font(.body)
                    .lineSpacing(6)

                Text("本文为一般健康与运动参考信息，不构成医疗建议。如有持续不适，请咨询专业医生。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .responsiveContentWidth()
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(article.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
