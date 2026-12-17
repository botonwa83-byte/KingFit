import Foundation
import SwiftUI
import HealthyKingKit

// MARK: - Highlights (Insights tab)

enum InsightCategory: String, Sendable {
    case heart, sleep, fitness, vitals

    var title: String {
        switch self {
        case .heart: return "心脏健康"
        case .sleep: return "睡眠"
        case .fitness: return "体能与恢复"
        case .vitals: return "生命体征"
        }
    }

    var symbol: String {
        switch self {
        case .heart: return "heart.fill"
        case .sleep: return "moon.zzz.fill"
        case .fitness: return "figure.run"
        case .vitals: return "waveform.path.ecg"
        }
    }

    var color: Color {
        switch self {
        case .heart: return Color(hex: 0xE0102A)
        case .sleep: return Color(hex: 0x5B3CC4)
        case .fitness: return Color(hex: 0x11998E)
        case .vitals: return Color(hex: 0x2563EB)
        }
    }
}

struct InsightHighlight: Identifiable, Sendable {
    let id: String
    let category: InsightCategory
    let value: String
    let title: String
    let detail: String
    let trend: TrendDirection
    let metric: MetricType?

    init(id: String, category: InsightCategory, value: String, title: String, detail: String,
         trend: TrendDirection = .stable, metric: MetricType? = nil) {
        self.id = id
        self.category = category
        self.value = value
        self.title = title
        self.detail = detail
        self.trend = trend
        self.metric = metric
    }
}

// MARK: - Weekly report

struct WeeklyMetricChange: Identifiable, Sendable {
    let metric: MetricType
    let current: Double
    let previous: Double

    var id: MetricType { metric }

    var percentChange: Double? {
        guard previous != 0 else { return nil }
        return (current - previous) / abs(previous) * 100
    }

    var isImprovement: Bool {
        guard let percentChange else { return false }
        return metric.higherIsBetter ? percentChange > 0 : percentChange < 0
    }

    var changeText: String {
        guard let percentChange else { return "新增数据" }
        let rounded = percentChange.rounded()
        return rounded == 0 ? "基本持平" : "\(rounded > 0 ? "+" : "")\(Int(rounded))%"
    }
}

struct WeeklyReport: Sendable {
    let changes: [WeeklyMetricChange]
    let periodTitle: String

    var improvedCount: Int { changes.filter(\.isImprovement).count }

    var summary: String {
        guard !changes.isEmpty else { return "本周还没有足够的趋势数据，继续记录几天后再来看看。" }
        if improvedCount == changes.count { return "本周各项指标整体向好，保持了稳定的生活节奏。" }
        if improvedCount == 0 { return "本周多数指标偏离常态，可以把恢复和作息放在优先位置。" }
        return "本周有 \(improvedCount) 项指标向好，其余指标仍在你的个人基线附近波动。"
    }
}

// MARK: - For You content library

struct WellnessArticle: Identifiable, Hashable, Sendable {
    let id: String
    let category: String
    let title: String
    let minutes: Int
    let body: String
    let symbol: String
}

// MARK: - Builders

@MainActor
enum AppInsightBuilder {
    /// Official Health adapts its top card to the time of day: sleep and
    /// readiness in the morning, activity progress in the afternoon.
    static func greeting(for date: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<11: return "早上好"
        case 11..<14: return "中午好"
        case 14..<18: return "下午好"
        case 18..<22: return "晚上好"
        default: return "夜深了"
        }
    }

    static func summary(for store: HealthDataStore, date: Date = Date()) -> String {
        let recovery = store.recovery?.band
        let load = store.trainingLoad?.zone
        let hour = Calendar.current.component(.hour, from: date)

        if hour < 11 {
            let sleep = store.insights[.sleepEfficiency]?.today
            if let sleep, sleep >= 85 {
                return "昨晚睡眠效率不错，身体已经为今天做好准备。看看恢复评分和今日建议，再决定运动强度。"
            }
            return "先从昨晚的睡眠和恢复评分开始，了解身体今天的状态，再安排活动强度。"
        }

        if let load, load == .high {
            return "近期训练负荷偏高。今天适合把节奏放慢一点，用轻松活动帮助身体回到稳定区间。"
        }
        if recovery == .primed {
            return "各项恢复指标处于良好状态，是安排中高强度训练的合适时机。"
        }
        return "今天的指标整体平稳。保持规律活动，留意睡眠与 HRV 的变化即可。"
    }

    static func highlights(from store: HealthDataStore) -> [InsightHighlight] {
        var result: [InsightHighlight] = []

        if let recovery = store.recovery {
            result.append(InsightHighlight(
                id: "recovery", category: .fitness,
                value: "\(recovery.score)", title: "恢复评分",
                detail: recovery.band.gentleInsight, trend: .stable
            ))
        }

        if let hrv = store.insights[.heartRateVariability], let value = hrv.today {
            result.append(InsightHighlight(
                id: "hrv", category: .heart,
                value: String(format: "%.0f", value), title: "HRV",
                detail: hrv.zScore.map { $0.directed >= 0 ? "高于你的个人基线" : "低于你的个人基线" }
                    ?? "正在建立个人基线",
                trend: hrv.forecast?.direction ?? .stable, metric: .heartRateVariability
            ))
        }

        if let sleep = store.insights[.sleepDuration], let value = sleep.today {
            result.append(InsightHighlight(
                id: "sleep", category: .sleep,
                value: String(format: "%.1f", value), title: "睡眠时长（小时）",
                detail: sleep.zScore.map { $0.directed >= 0 ? "接近你的理想范围" : "略低于你的常见水平" }
                    ?? "正在建立个人基线",
                trend: sleep.forecast?.direction ?? .stable, metric: .sleepDuration
            ))
        }

        if let respiratory = store.insights[.respiratoryRate], let value = respiratory.today {
            result.append(InsightHighlight(
                id: "respiratory", category: .vitals,
                value: String(format: "%.1f", value), title: "呼吸率（次/分）",
                detail: "夜间平均值，与个人基线对比",
                trend: respiratory.forecast?.direction ?? .stable, metric: .respiratoryRate
            ))
        }

        return result
    }

    static func weeklyReport(from store: HealthDataStore, referenceDate: Date = Date()) -> WeeklyReport {
        let calendar = Calendar.current
        guard let currentStart = calendar.date(byAdding: .day, value: -7, to: referenceDate),
              let previousStart = calendar.date(byAdding: .day, value: -14, to: referenceDate) else {
            return WeeklyReport(changes: [], periodTitle: "近一周与上周对比")
        }

        let metrics: [MetricType] = [.heartRateVariability, .restingHeartRate, .sleepDuration, .sleepEfficiency, .vo2Max]
        let changes = metrics.compactMap { metric -> WeeklyMetricChange? in
            guard let samples = store.metricSeries[metric]?.samples else { return nil }
            let current = samples.filter { $0.date > currentStart && $0.date <= referenceDate }
            let previous = samples.filter { $0.date > previousStart && $0.date <= currentStart }
            guard !current.isEmpty, !previous.isEmpty else { return nil }
            let currentAvg = current.map(\.value).reduce(0, +) / Double(current.count)
            let previousAvg = previous.map(\.value).reduce(0, +) / Double(previous.count)
            return WeeklyMetricChange(metric: metric, current: currentAvg, previous: previousAvg)
        }

        return WeeklyReport(changes: changes, periodTitle: "近一周与上周对比")
    }

    static let articles: [WellnessArticle] = [
        WellnessArticle(
            id: "sleep-routine", category: "睡眠", title: "怎样建立稳定的睡眠节律", minutes: 3,
            body: "固定起床时间比固定入睡时间更容易坚持。起床后尽快接触自然光，晚上降低室内亮度，并避免在睡前进行高强度运动。连续一周记录睡眠效率，你就能看到哪些习惯真正有效。",
            symbol: "moon.zzz.fill"
        ),
        WellnessArticle(
            id: "hrv-baseline", category: "心脏健康", title: "读懂 HRV 的个人基线", minutes: 4,
            body: "HRV 个体差异很大，和别人比较意义有限。更有价值的是观察它相对你自己过去几周的变化：持续低于基线通常意味着恢复不足或压力增加；短期波动属于正常现象。",
            symbol: "heart.fill"
        ),
        WellnessArticle(
            id: "acwr", category: "训练负荷", title: "急性与慢性负荷比意味着什么", minutes: 5,
            body: "ACWR 比较近一周负荷与近四周平均负荷。突然大幅增加运动量时，这个比值会上升。把它当作节奏参考，而不是成绩评分：保持稳定、循序渐进，比任何单日高强度更重要。",
            symbol: "figure.run"
        ),
        WellnessArticle(
            id: "rest-day", category: "恢复", title: "如何安排一个真正有效的休息日", minutes: 3,
            body: "休息不等于完全躺着。散步、拉伸、低强度活动能维持血流并帮助恢复。如果恢复评分偏低或训练负荷偏高，把高强度训练推迟一天，通常比硬撑更有收益。",
            symbol: "leaf.fill"
        )
    ]
}

private extension RecoveryBand {
    var gentleInsight: String {
        switch self {
        case .needsRest: return "今天更适合恢复与轻松活动"
        case .moderate: return "按计划正常活动即可"
        case .primed: return "状态良好，适合适度加量"
        }
    }
}
