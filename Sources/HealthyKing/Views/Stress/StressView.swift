import SwiftUI
import Charts
import HealthyKingKit

private extension StressBand {
    var colors: [Color] {
        switch self {
        case .calm: return [Color(hex: 0x34E0A1), Color(hex: 0x11998E)]
        case .balanced: return [Color(hex: 0x4FACFE), Color(hex: 0x2563EB)]
        case .tense: return [Color(hex: 0xFFB347), Color(hex: 0xFF8008)]
        case .overloaded: return [Color(hex: 0xFF5E62), Color(hex: 0xDD2476)]
        }
    }
}

/// The stress tab: a crafted hero gauge, explainable contributors, a source
/// split that commercial competitors hide, 30-day history, 14-day resilience,
/// guided breathing and a private trigger journal.
struct StressView: View {
    @EnvironmentObject private var dataStore: HealthDataStore
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var history: [StressSample] = []
    @State private var activePattern: BreathingPattern?
    @State private var showingLog = false
    @AppStorage("stressLogData") private var logData = ""
    @AppStorage("breathingMinutes") private var breathingMinutes = 0
    @AppStorage("breathingSessions") private var breathingSessions = 0

    private var stress: StressResult {
        StressEngine().score(from: dataStore.insights, trainingLoadZone: dataStore.trainingLoad?.zone)
    }

    private var resilience: StressResilience {
        StressEngine().resilience(from: history, insights: dataStore.insights)
    }

    private var entries: [StressLogEntry] {
        get {
            guard let data = logData.data(using: .utf8) else { return [] }
            return (try? JSONDecoder().decode([StressLogEntry].self, from: data)) ?? []
        }
        nonmutating set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            logData = String(data: data, encoding: .utf8) ?? ""
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    hero

                    whyCard

                    sourceCard

                    trendCard

                    resilienceCard

                    breathingSection

                    journalSection

                    disclaimer
                }
                .padding()
                .responsiveContentWidth()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("压力")
            .sheet(item: $activePattern) { pattern in
                BreathingSessionView(pattern: pattern) { minutes in
                    breathingMinutes += minutes
                    breathingSessions += 1
                }
            }
            .sheet(isPresented: $showingLog) {
                StressLogView(currentScore: stress.score) { entry in
                    entries = [entry] + entries
                }
            }
            .onAppear { refreshHistory() }
            .onChange(of: dataStore.hasLoadedOnce) { _, _ in refreshHistory() }
            .refreshable {
                await dataStore.refresh()
                refreshHistory()
            }
        }
    }

    // MARK: - Hero

    private var hero: some View {
        ZStack {
            LinearGradient(colors: stress.band.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            AmbientGlow(colors: stress.band.colors)

            HStack(spacing: 18) {
                ZStack {
                    GradientRing(progress: Double(stress.score) / 100, colors: [.white, .white.opacity(0.55)], lineWidth: 13)
                    VStack(spacing: 0) {
                        Text("\(stress.score)")
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text("指数")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }
                .frame(width: 124, height: 124)

                MascotView(mood: MascotMood(stress: stress.band), size: 58, showsLeaf: false)

                VStack(alignment: .leading, spacing: 8) {
                    Text("生理压力")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.8))
                    Text(stress.headline)
                        .font(.title.bold())
                        .foregroundStyle(.white)
                    Text(stress.band.explanation)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: stress.band.colors.last?.opacity(0.28) ?? .clear, radius: 20, x: 0, y: 10)
    }

    // MARK: - Why

    private var whyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "为什么是这个数", systemImage: "list.bullet.clipboard")
            ForEach(stress.factors) { factor in
                HStack(spacing: 12) {
                    GradientIconChip(systemName: factor.metric.symbolName,
                                     colors: factor.metric.gradientColors, size: 34)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(factor.metric.displayName)
                            .font(.subheadline.weight(.semibold))
                        Text(factor.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    Text("\(factor.impactPoints >= 0 ? "+" : "")\(String(format: "%.0f", factor.impactPoints))")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(factor.impactPoints > 0 ? .orange : .green)
                }
            }
            Text("每个数值都是与你自己过去 30 天的基线比较，不是人群平均值。")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .softSurface(tint: Color(hex: 0x4FACFE))
    }

    // MARK: - Source split

    private var sourceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "压力来源拆解", systemImage: "chart.pie.fill")
            sourceRow(title: "运动性激发", value: stress.sources.physicalScore,
                      color: Color(hex: 0x34E0A1), symbol: "figure.run")
            sourceRow(title: "生活性因素", value: stress.sources.lifestyleScore,
                      color: Color(hex: 0xFF8008), symbol: "sun.max.fill")
            Text(stress.sources.summary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("拆解依据近期训练负荷，属于趋势参考，并不代表心理压力来源的医学判断。")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .softSurface(tint: Color(hex: 0x11998E))
    }

    private func sourceRow(title: String, value: Double, color: Color, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: symbol).foregroundStyle(color)
                Text(title).font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(Int(value))").font(.subheadline.bold().monospacedDigit())
            }
            GeometryReader { geo in
                Capsule().fill(color.opacity(0.16))
                    .overlay(alignment: .leading) {
                        Capsule().fill(color)
                            .frame(width: geo.size.width * min(max(value / 100, 0), 1))
                    }
            }
            .frame(height: 9)
        }
    }

    // MARK: - Trend

    private var trendCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "近 30 天压力趋势", systemImage: "chart.xyaxis.line")
            if history.isEmpty {
                MascotEmptyView(title: "数据积累中", message: "连续记录两周后即可看到压力曲线", mood: .sleepy)
                    .frame(height: 180)
            } else {
                Chart {
                    RectangleMark(yStart: .value("放松", 0), yEnd: .value("放松上界", 25))
                        .foregroundStyle(Color.green.opacity(0.08))
                    RectangleMark(yStart: .value("高压", 76), yEnd: .value("高压上界", 100))
                        .foregroundStyle(Color.red.opacity(0.07))
                    ForEach(history) { sample in
                        AreaMark(x: .value("日期", sample.date), y: .value("压力", sample.score))
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(LinearGradient(colors: [Color(hex: 0x4FACFE).opacity(0.28), .clear],
                                                            startPoint: .top, endPoint: .bottom))
                        LineMark(x: .value("日期", sample.date), y: .value("压力", sample.score))
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(Color(hex: 0x4FACFE))
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }
                    RuleMark(y: .value("紧绷线", 51))
                        .foregroundStyle(.orange.opacity(0.5))
                        .lineStyle(StrokeStyle(dash: [4, 4]))
                }
                .chartYScale(domain: 0...100)
                .frame(height: 200)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .softSurface(tint: Color(hex: 0x9D7BFF))
    }

    // MARK: - Resilience

    private var resilienceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "压力恢复力 · 近 14 天", systemImage: "shield.lefthalf.filled")
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(resilience.score)")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                Text(resilience.label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(resilience.detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if breathingSessions > 0 {
                Text("已完成 \(breathingSessions) 次呼吸练习，累计约 \(breathingMinutes) 分钟。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .softSurface(tint: Color(hex: 0x5B3CC4))
    }

    // MARK: - Breathing

    private var breathingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "呼吸练习", systemImage: "wind")
            LazyVGrid(columns: AdaptiveColumns(compact: 2, regular: 4).resolve(sizeClass), spacing: 12) {
                ForEach(BreathingPattern.allCases) { pattern in
                    Button { activePattern = pattern } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: "circle.and.line.horizontal")
                                .font(.title2)
                                .foregroundStyle(.white)
                            Text(pattern.rawValue)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text("约 \(pattern.minutes) 分钟")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(
                            LinearGradient(colors: pattern.colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Journal

    private var journalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeader(title: "压力记录", systemImage: "note.text")
                Spacer()
                Button { showingLog = true } label: {
                    Label("记一笔", systemImage: "plus.circle.fill")
                        .font(.caption.weight(.semibold))
                }
            }
            if entries.isEmpty {
                Text("记录压力峰值时的情境，慢慢就能看到哪些因素与你的高压日最相关。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(entries.prefix(4)) { entry in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(entry.stressScore)")
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundStyle(StressBand.band(for: entry.stressScore).colors.last ?? .accentColor)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entry.triggers.joined(separator: " · "))
                                .font(.subheadline.weight(.semibold))
                            if !entry.note.isEmpty {
                                Text(entry.note).font(.caption).foregroundStyle(.secondary)
                            }
                            Text(RelativeDay.label(for: entry.date))
                                .font(.caption2).foregroundStyle(.tertiary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .softSurface(tint: Color(hex: 0xFF8008))
    }

    private var disclaimer: some View {
        Text("压力指数是根据 HRV、静息心率、呼吸率与睡眠的个人基线估算的生理激发程度，不是心理压力或任何疾病的诊断。持续不适请咨询专业医生。")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    @MainActor
    private func refreshHistory() {
        history = StressEngine().history(from: dataStore.metricSeries, days: 30)
    }
}
