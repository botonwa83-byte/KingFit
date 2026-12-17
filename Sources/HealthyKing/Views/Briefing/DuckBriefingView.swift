import SwiftUI
import HealthyKingKit

/// A one-screen, plain-language health briefing shown once a day on launch.
/// The duck "reports" four key numbers plus a single actionable line — no
/// charts, no jargon, readable in a few seconds.
struct DuckBriefingView: View {
    @EnvironmentObject private var dataStore: HealthDataStore
    let onDismiss: () -> Void

    private var duckMood: DuckMood {
        guard let band = dataStore.recovery?.band else { return .cheerful }
        switch band {
        case .primed: return .cheerful
        case .moderate: return .calm
        case .needsRest: return .sleepy
        }
    }

    private var greeting: String { AppInsightBuilder.greeting() }

    private var headline: String {
        guard dataStore.recovery != nil else { return "正在整理你的健康数据…" }
        switch dataStore.recovery?.band {
        case .primed?: return "今天状态很棒，适合加点强度。"
        case .moderate?: return "身体状态平稳，按计划来就好。"
        case .needsRest?: return "身体想休息，今天温柔一点。"
        default: return "让我看看你的数据…"
        }
    }

    private var advice: String {
        DailyRecommendation.make(recovery: dataStore.recovery, load: dataStore.trainingLoad)?.headline
            ?? "先从记录睡眠和日常活动开始。"
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xFFF4D6), Color(hex: 0xFFE9EC), Color(hex: 0xE8F3FF)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                Spacer(minLength: 10)

                CartoonDuck(mood: duckMood, size: 158)

                VStack(spacing: 6) {
                    Text("\(greeting)，我是你的健康小鸭").font(.title2.bold())
                    Text(headline)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 10) {
                    briefRow(icon: "heart.fill", color: Color(hex: 0xE0102A),
                             title: "恢复", value: recoveryText)
                    briefRow(icon: "waveform.path.ecg", color: Color(hex: 0x4FACFE),
                             title: "压力", value: stressText)
                    briefRow(icon: "moon.zzz.fill", color: Color(hex: 0x5B3CC4),
                             title: "睡眠", value: sleepText)
                    briefRow(icon: "figure.run", color: Color(hex: 0x11998E),
                             title: "训练负荷", value: loadText)
                }
                .padding(16)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                HStack(spacing: 6) {
                    Image(systemName: "lightbulb.fill").foregroundStyle(.orange)
                    Text("今日建议：\(advice)")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(14)
                .background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                Spacer(minLength: 10)

                Button(action: onDismiss) {
                    Text("开始新的一天").font(.headline).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .padding()
        }
        .task {
            if !dataStore.hasLoadedOnce { await dataStore.refresh() }
        }
    }

    private func briefRow(icon: String, color: Color, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.subheadline).foregroundStyle(.white)
                .frame(width: 28, height: 28).background(color, in: Circle())
            Text(title).font(.subheadline.weight(.semibold))
            Spacer()
            Text(value).font(.subheadline).foregroundStyle(.secondary)
        }
    }

    private var recoveryText: String {
        guard let recovery = dataStore.recovery else { return "整理中…" }
        return "\(recovery.score) 分 · \(recovery.band.rawValue)"
    }

    private var stressText: String {
        let result = StressEngine().score(from: dataStore.insights, trainingLoadZone: dataStore.trainingLoad?.zone)
        return "\(result.score) · \(result.band.rawValue)" + (result.isReliable ? "" : "（校准中）")
    }

    private var sleepText: String {
        guard let sleep = dataStore.insights[.sleepDuration]?.today else { return "暂无数据" }
        return String(format: "%.1f 小时", sleep)
    }

    private var loadText: String {
        guard let zone = dataStore.trainingLoad?.zone else { return "暂无数据" }
        return zone.rawValue
    }
}
