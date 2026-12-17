import XCTest
@testable import HealthyKingKit

final class StressEngineTests: XCTestCase {
    private let engine = StressEngine()

    private func insight(metric: MetricType, directedZ: Double) -> MetricInsight {
        MetricInsight(
            metric: metric,
            today: 50,
            baseline: BaselineStats(metric: metric, mean: 50, standardDeviation: 10, ewma: 50,
                                    sampleCount: 30, windowDays: 30),
            zScore: DirectedZScore(raw: directedZ, higherIsBetter: true),
            changePoint: .none,
            forecast: nil
        )
    }

    private func insights(_ z: Double) -> [MetricType: MetricInsight] {
        Dictionary(uniqueKeysWithValues: StressEngine.metrics.map { ($0, insight(metric: $0, directedZ: z)) })
    }

    func testFavorableSignalsProduceLowStress() {
        let result = engine.score(from: insights(2))
        XCTAssertLessThan(result.score, 35)
        XCTAssertEqual(result.band, .calm)
        XCTAssertTrue(result.factors.allSatisfy { $0.impactPoints <= 0 })
    }

    func testUnfavorableSignalsProduceHighStress() {
        let result = engine.score(from: insights(-2))
        XCTAssertGreaterThan(result.score, 65)
        XCTAssertEqual(result.band, .overloaded)
        XCTAssertTrue(result.factors.allSatisfy { $0.impactPoints >= 0 })
    }

    func testScoreIsClampedToValidRange() {
        let result = engine.score(from: insights(-100))
        XCTAssertLessThanOrEqual(result.score, 100)
        XCTAssertGreaterThanOrEqual(result.score, 0)
    }

    func testTrainingLoadSplitsSource() {
        let result = engine.score(from: insights(0), trainingLoadZone: .high)
        XCTAssertGreaterThan(result.sources.physicalScore, result.sources.lifestyleScore * 0.8)
        XCTAssertEqual(result.sources.physicalScore + result.sources.lifestyleScore,
                       Double(result.score), accuracy: 0.001)
    }

    func testHistorySkipsDaysWithoutReliableBaseline() {
        let series = StressEngine.metrics.map { metric in
            MetricTimeSeries(metric: metric, samples: (0..<40).map {
                DailySample(date: Date().addingTimeInterval(Double(-40 + $0) * 86400), value: 50)
            })
        }
        let dictionary = Dictionary(uniqueKeysWithValues: series.map { ($0.metric, $0) })
        let samples = engine.history(from: dictionary, days: 7)
        XCTAssertLessThanOrEqual(samples.count, 7)
    }

    func testResilienceHigherForCalmHistory() {
        let now = Date()
        let calm = (0..<14).map { StressSample(date: now.addingTimeInterval(Double(-13 + $0) * 86400), score: 20) }
        let tense = (0..<14).map { StressSample(date: now.addingTimeInterval(Double(-13 + $0) * 86400), score: 90) }
        let good = engine.resilience(from: calm, insights: insights(2))
        let poor = engine.resilience(from: tense, insights: insights(-2))
        XCTAssertGreaterThan(good.score, poor.score)
        XCTAssertEqual(good.label, "恢复力强")
    }
}
