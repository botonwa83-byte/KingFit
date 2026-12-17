import XCTest
@testable import HealthyKingKit

final class HealthAgeEngineTests: XCTestCase {
    private let engine = HealthAgeEngine()

    private func reliableBaseline(metric: MetricType, mean: Double = 50, sd: Double = 10) -> BaselineStats {
        BaselineStats(metric: metric, mean: mean, standardDeviation: sd, ewma: mean,
                      sampleCount: 30, windowDays: 90)
    }

    private func insight(metric: MetricType, directedZ: Double) -> MetricInsight {
        MetricInsight(
            metric: metric,
            today: 50,
            baseline: reliableBaseline(metric: metric),
            zScore: DirectedZScore(raw: directedZ, higherIsBetter: true),
            changePoint: .none,
            forecast: nil
        )
    }

    func testBetterThanBaselineLowersHealthAge() {
        let insights = Dictionary(uniqueKeysWithValues: HealthAgeEngine.orderedMetrics.map {
            ($0, insight(metric: $0, directedZ: 1.5))
        })
        let result = engine.calculate(chronologicalAge: 40, insights: insights)
        XCTAssertLessThan(result.healthAge, 40)
        XCTAssertTrue(result.deltaYears < 0)
        XCTAssertTrue(result.factors.allSatisfy { $0.impactYears < 0 })
    }

    func testWorseThanBaselineRaisesHealthAge() {
        let insights = Dictionary(uniqueKeysWithValues: HealthAgeEngine.orderedMetrics.map {
            ($0, insight(metric: $0, directedZ: -1.5))
        })
        let result = engine.calculate(chronologicalAge: 40, insights: insights)
        XCTAssertGreaterThan(result.healthAge, 40)
        XCTAssertTrue(result.factors.allSatisfy { $0.impactYears > 0 })
    }

    func testInsufficientDataIsNotReliableAndDoesNotShiftAge() {
        let result = engine.calculate(chronologicalAge: 35, insights: [:])
        XCTAssertEqual(result.healthAge, 35)
        XCTAssertFalse(result.isReliable)
        XCTAssertEqual(result.factors.count, 4)
    }

    func testAgeIsClampedToRealisticRange() {
        let insights = Dictionary(uniqueKeysWithValues: HealthAgeEngine.orderedMetrics.map {
            ($0, insight(metric: $0, directedZ: 3))
        })
        let result = engine.calculate(chronologicalAge: 19, insights: insights)
        XCTAssertGreaterThanOrEqual(result.healthAge, 18)
    }
}
