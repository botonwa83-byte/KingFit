import Foundation

/// Physiological stress band, following the four-level convention used by
/// leading wearables (rest / low / elevated / high), expressed as a single
/// 0-100 index where **higher means more physiological stress**.
public enum StressBand: String, Sendable, CaseIterable {
    case calm = "放松"
    case balanced = "平稳"
    case tense = "紧绷"
    case overloaded = "高压"

    public static func band(for score: Int) -> StressBand {
        switch score {
        case ..<26: return .calm
        case ..<51: return .balanced
        case ..<76: return .tense
        default: return .overloaded
        }
    }

    public var explanation: String {
        switch self {
        case .calm: return "生理激发处于低位，身体正在恢复与储备能量。"
        case .balanced: return "压力与恢复大致平衡，适合正常安排日常活动。"
        case .tense: return "生理激发升高，建议安排缓慢呼吸或轻量活动。"
        case .overloaded: return "压力持续偏高，今天优先恢复，避免继续加量。"
        }
    }

    public var suggestion: String {
        switch self {
        case .calm: return "保持当前节奏即可，不需要额外干预。"
        case .balanced: return "做一次 3 分钟长呼气练习，能维持当前状态。"
        case .tense: return "试试 4-7-8 呼吸或箱式呼吸，帮助身体切换到恢复模式。"
        case .overloaded: return "先做 5 分钟长呼气练习，今晚提前 30 分钟入睡。"
        }
    }
}

/// One explainable contributor to the stress index. `impactPoints` is signed:
/// positive values push stress up, negative values pull it down.
public struct StressFactor: Sendable, Identifiable {
    public let metric: MetricType
    public let impactPoints: Double
    public let directedZ: Double?
    public let detail: String

    public var id: MetricType { metric }

    public init(metric: MetricType, impactPoints: Double, directedZ: Double?, detail: String) {
        self.metric = metric
        self.impactPoints = impactPoints
        self.directedZ = directedZ
        self.detail = detail
    }
}

/// Separates training-induced physiological stress from the rest of the day.
/// The split is an estimate derived from the training-load zone — it is shown
/// as a reference, never as a diagnosis of the *cause* of stress.
public struct StressSourceBreakdown: Sendable {
    public let physicalScore: Double
    public let lifestyleScore: Double
    public let physicalShare: Double

    public init(physicalScore: Double, lifestyleScore: Double, physicalShare: Double) {
        self.physicalScore = physicalScore
        self.lifestyleScore = lifestyleScore
        self.physicalShare = physicalShare
    }

    public var summary: String {
        if physicalScore > lifestyleScore + 10 {
            return "近期训练负荷是主要来源，属于可预期的运动性激发。"
        }
        if lifestyleScore > physicalScore + 10 {
            return "压力主要来自训练之外的因素，睡眠与日常节奏值得关注。"
        }
        return "运动性激发与生活性因素大致相当。"
    }
}

public struct StressResult: Sendable {
    public let score: Int
    public let band: StressBand
    public let factors: [StressFactor]
    public let sources: StressSourceBreakdown
    public let isReliable: Bool

    public init(score: Int, band: StressBand, factors: [StressFactor], sources: StressSourceBreakdown, isReliable: Bool) {
        self.score = score
        self.band = band
        self.factors = factors
        self.sources = sources
        self.isReliable = isReliable
    }

    public var headline: String {
        guard isReliable else { return "数据积累中" }
        return band.rawValue
    }
}

public struct StressSample: Sendable, Identifiable {
    public let date: Date
    public let score: Int
    public var band: StressBand { StressBand.band(for: score) }
    public var id: Date { date }

    public init(date: Date, score: Int) {
        self.date = date
        self.score = score
    }
}

public struct StressResilience: Sendable {
    public let score: Int
    public let label: String
    public let averageStress: Double
    public let averageRecovery: Double
    public let detail: String

    public init(score: Int, label: String, averageStress: Double, averageRecovery: Double, detail: String) {
        self.score = score
        self.label = label
        self.averageStress = averageStress
        self.averageRecovery = averageRecovery
        self.detail = detail
    }
}

/// Estimates physiological stress (autonomic arousal) from the same signals
/// the leading wearables use — HRV, resting heart rate, respiratory rate and
/// sleep — always relative to the user's own rolling baseline. Because the
/// app already computes training load, it can additionally split the result
/// into exercise-related and non-exercise stress, which commercial products
/// either hide behind a subscription or omit entirely.
public struct StressEngine: Sendable {
    public static let metrics: [MetricType] = [
        .heartRateVariability, .restingHeartRate, .respiratoryRate, .sleepEfficiency
    ]

    public static let weights: [MetricType: Double] = [
        .heartRateVariability: 0.35,
        .restingHeartRate: 0.25,
        .respiratoryRate: 0.20,
        .sleepEfficiency: 0.20
    ]

    private let maxSwing: Double = 40
    private let zClamp: Double = 3
    private let baselineCalculator = RollingBaselineCalculator()

    public init() {}

    // MARK: - Today

    public func score(
        from insights: [MetricType: MetricInsight],
        trainingLoadZone: TrainingLoadZone? = nil
    ) -> StressResult {
        var factors: [StressFactor] = []
        var total = 0.0
        var reliable = 0

        for metric in Self.metrics {
            guard let insight = insights[metric] else {
                factors.append(StressFactor(metric: metric, impactPoints: 0, directedZ: nil, detail: "数据积累中"))
                continue
            }
            guard insight.baseline.isReliable, let z = insight.zScore else {
                factors.append(StressFactor(metric: metric, impactPoints: 0, directedZ: nil, detail: "基线校准中"))
                continue
            }
            reliable += 1
            let clamped = max(-zClamp, min(zClamp, z.directed))
            let impact = -(clamped / zClamp) * (Self.weights[metric] ?? 0) * maxSwing
            total += impact
            factors.append(StressFactor(
                metric: metric,
                impactPoints: impact,
                directedZ: z.directed,
                detail: Self.detail(for: metric, impact: impact)
            ))
        }

        let raw = 50 + total
        let score = Int(max(0, min(100, raw)).rounded())
        let sources = sourceBreakdown(score: score, zone: trainingLoadZone)
        return StressResult(
            score: score,
            band: .band(for: score),
            factors: factors,
            sources: sources,
            isReliable: reliable >= 2
        )
    }

    // MARK: - History

    /// Reconstructs a daily stress index from historical readings using each
    /// day's trailing baseline. Deliberately excludes the day being scored
    /// from its own baseline to avoid circular evaluation.
    public func history(
        from series: [MetricType: MetricTimeSeries],
        days: Int = 30,
        asOf referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> [StressSample] {
        guard days > 0 else { return [] }
        var samples: [StressSample] = []

        for offset in stride(from: days - 1, through: 0, by: -1) {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: referenceDate),
                  let baselineDate = calendar.date(byAdding: .day, value: -1, to: day) else { continue }

            var total = 0.0
            var reliable = 0
            for metric in Self.metrics {
                guard let timeSeries = series[metric] else { continue }
                let baseline = baselineCalculator.baseline(for: timeSeries, asOf: baselineDate, calendar: calendar)
                guard baseline.isReliable, baseline.standardDeviation > 0 else { continue }
                let value = timeSeries.value(on: day, calendar: calendar)
                    ?? timeSeries.mostRecentSample(asOf: day, maxAgeDays: metric.freshnessWindowDays, calendar: calendar)?.value
                guard let value, let z = baselineCalculator.zScore(today: value, baseline: baseline) else { continue }
                reliable += 1
                let clamped = max(-zClamp, min(zClamp, z.directed))
                total += -(clamped / zClamp) * (Self.weights[metric] ?? 0) * maxSwing
            }
            guard reliable >= 2 else { continue }
            let score = Int(max(0, min(100, 50 + total)).rounded())
            samples.append(StressSample(date: day, score: score))
        }
        return samples
    }

    // MARK: - Resilience (14-day balance)

    public func resilience(from samples: [StressSample], insights: [MetricType: MetricInsight]) -> StressResilience {
        let window = Array(samples.suffix(14))
        guard !window.isEmpty else {
            return StressResilience(score: 0, label: "数据积累中", averageStress: 0, averageRecovery: 0,
                                    detail: "继续记录两周数据，即可看到压力与恢复的长期平衡。")
        }
        let averageStress = window.map { Double($0.score) }.reduce(0, +) / Double(window.count)
        let recoverySignals = [MetricType.heartRateVariability, .sleepEfficiency]
            .compactMap { insights[$0]?.zScore?.directed }
        let averageRecovery = recoverySignals.isEmpty
            ? 0
            : recoverySignals.reduce(0, +) / Double(recoverySignals.count)
        let recoveryBoost = max(-20, min(20, averageRecovery)) * 2
        let score = Int(max(0, min(100, 100 - averageStress * 0.6 + recoveryBoost)).rounded())

        let label: String
        let detail: String
        switch score {
        case 75...:
            label = "恢复力强"
            detail = "近两周你在压力与恢复之间保持了良好平衡，身体有足够的弹性应对日常负荷。"
        case 50..<75:
            label = "基本稳定"
            detail = "近两周压力与恢复大体平衡，个别高压日之后能够回到常态。"
        default:
            label = "需要关注"
            detail = "近两周压力持续偏高或恢复不足，建议优先稳定睡眠与训练节奏。"
        }
        return StressResilience(score: score, label: label, averageStress: averageStress,
                                averageRecovery: averageRecovery, detail: detail)
    }

    // MARK: - Internals

    private func sourceBreakdown(score: Int, zone: TrainingLoadZone?) -> StressSourceBreakdown {
        let share: Double
        switch zone {
        case .high: share = 0.55
        case .elevated: share = 0.40
        case .optimal: share = 0.20
        case .detraining: share = 0.10
        case nil: share = 0.20
        }
        let physical = Double(score) * share
        return StressSourceBreakdown(physicalScore: physical, lifestyleScore: Double(score) - physical,
                                     physicalShare: share)
    }

    private static func detail(for metric: MetricType, impact: Double) -> String {
        let elevated = impact > 0
        switch metric {
        case .heartRateVariability:
            return elevated ? "HRV 低于个人基线，自主神经处于更警觉的状态" : "HRV 高于个人基线，副交感活动占优"
        case .restingHeartRate:
            return elevated ? "静息心率高于个人基线" : "静息心率处于个人低位"
        case .respiratoryRate:
            return elevated ? "夜间呼吸率高于个人基线" : "夜间呼吸率平稳"
        case .sleepEfficiency:
            return elevated ? "睡眠效率下降，夜间恢复不足" : "睡眠效率良好"
        default:
            return elevated ? "高于压力基线" : "低于压力基线"
        }
    }
}
