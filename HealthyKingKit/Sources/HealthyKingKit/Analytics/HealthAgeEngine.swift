import Foundation

/// One transparent contributor to Health Age. `impactYears` is signed:
/// negative means the factor makes the user look younger, positive older.
public struct HealthAgeFactor: Sendable, Identifiable {
    public let metric: MetricType
    public let impactYears: Double
    public let summary: String

    public var id: MetricType { metric }

    public init(metric: MetricType, impactYears: Double, summary: String) {
        self.metric = metric
        self.impactYears = impactYears
        self.summary = summary
    }
}

/// Health Age is a long-horizon, explainable companion to the daily recovery
/// score. It compares four endurance/longevity signals to the user's *own*
/// rolling baseline and translates the weighted deviation into years, so every
/// year of difference can be traced to a specific habit or metric.
public struct HealthAgeResult: Sendable {
    public let chronologicalAge: Int
    public let healthAge: Int
    public let deltaYears: Int
    public let factors: [HealthAgeFactor]
    public let reliableFactorCount: Int

    public var isReliable: Bool { reliableFactorCount >= 2 }

    public var headline: String {
        guard isReliable else { return "数据积累中" }
        if deltaYears <= -2 { return "优于同龄水平" }
        if deltaYears >= 2 { return "有改善空间" }
        return "与同龄水平接近"
    }

    public var explanation: String {
        guard isReliable else { return "继续记录睡眠与运动数据，至少两项指标形成可靠基线后即可显示。" }
        if deltaYears <= -2 {
            return "你的心肺与恢复指标整体高于个人基线，这些习惯正在为长期健康加分。"
        }
        if deltaYears >= 2 {
            return "部分指标持续低于你的个人基线。先从睡眠规律与低强度有氧开始，逐步调整。"
        }
        return "各项指标整体稳定在个人基线附近，保持当前节奏即可。"
    }

    public init(chronologicalAge: Int, healthAge: Int, deltaYears: Int, factors: [HealthAgeFactor], reliableFactorCount: Int) {
        self.chronologicalAge = chronologicalAge
        self.healthAge = healthAge
        self.deltaYears = deltaYears
        self.factors = factors
        self.reliableFactorCount = reliableFactorCount
    }
}

/// Computes an explainable Health Age from personal baselines. Never uses
/// population averages and never claims medical prediction — the output is a
/// trend reference derived from the user's own history.
public struct HealthAgeEngine: Sendable {
    /// Weights follow the same signals Apple cites for Health Age: VO2 max,
    /// resting heart rate, HRV and sleep, adapted to data this app can read.
    public static let weights: [MetricType: Double] = [
        .vo2Max: 0.30,
        .restingHeartRate: 0.25,
        .heartRateVariability: 0.25,
        .sleepEfficiency: 0.20
    ]

    public static let orderedMetrics: [MetricType] = [
        .vo2Max, .restingHeartRate, .heartRateVariability, .sleepEfficiency
    ]

    /// Maximum number of years a single clamped 3-SD deviation can contribute.
    private let perMetricMaxShift: Double = 12
    private let zClamp: Double = 3

    public init() {}

    public func calculate(chronologicalAge: Int, insights: [MetricType: MetricInsight]) -> HealthAgeResult {
        var factors: [HealthAgeFactor] = []
        var totalYears = 0.0
        var reliableCount = 0

        for metric in Self.orderedMetrics {
            let weight = Self.weights[metric] ?? 0
            guard let insight = insights[metric],
                  insight.baseline.isReliable,
                  let z = insight.zScore else {
                factors.append(HealthAgeFactor(metric: metric, impactYears: 0, summary: "数据积累中"))
                continue
            }

            reliableCount += 1
            let clamped = max(-zClamp, min(zClamp, z.directed))
            // Directed z > 0 means "better than my baseline" → younger.
            let impact = -(clamped / zClamp) * weight * perMetricMaxShift
            totalYears += impact
            factors.append(HealthAgeFactor(
                metric: metric,
                impactYears: impact,
                summary: Self.summary(for: metric, impact: impact)
            ))
        }

        let rawAge = Double(chronologicalAge) + totalYears
        let healthAge = Int(max(18, min(100, rawAge)).rounded())
        return HealthAgeResult(
            chronologicalAge: chronologicalAge,
            healthAge: healthAge,
            deltaYears: healthAge - chronologicalAge,
            factors: factors,
            reliableFactorCount: reliableCount
        )
    }

    private static func summary(for metric: MetricType, impact: Double) -> String {
        guard impact.magnitude >= 0.4 else { return "\(metric.displayName)处于个人基线附近" }
        return impact < 0
            ? "\(metric.displayName)高于你的个人基线"
            : "\(metric.displayName)低于你的个人基线"
    }
}
