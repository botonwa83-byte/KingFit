import SwiftUI
import HealthyKingKit

struct SettingsView: View {
    @EnvironmentObject private var dataStore: HealthDataStore
    @State private var shareItem: ShareItem?
    @AppStorage("dailyInsightReminder") private var reminderEnabled = false

    private static let developerAppsURL = URL(string: "https://apps.apple.com/us/developer/%E5%B3%B0-%E7%8E%8B/id1896489503")!
    private static let privacyURL = URL(string: "https://botonwa83-byte.github.io/KingFit/privacy.html")!
    private static let termsURL = URL(string: "https://botonwa83-byte.github.io/KingFit/terms.html")!
    private static let supportURL = URL(string: "https://botonwa83-byte.github.io/KingFit/support.html")!

    private static var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.1"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "2"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        MascotView(mood: .happy, size: 56, showsLeaf: true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("KingFit").font(.headline)
                            Text("你的私人健康趋势伙伴").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 4)

                    Label {
                        Text(ComplianceCopy.onboardingDisclaimer)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } icon: {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.tint)
                    }
                } header: {
                    Text("关于本应用")
                }

                Section {
                    Label {
                        Text(ComplianceCopy.privacyPolicySummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } icon: {
                        Image(systemName: "lock.shield.fill")
                            .foregroundStyle(.tint)
                    }
                    Button {
                        if let url = URL(string: "x-apple-health://") {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("打开系统健康App隐私设置", systemImage: "heart.text.square")
                    }
                    Button {
                        Task { await dataStore.requestAuthorizationAndLoad() }
                    } label: {
                        Label("重新授权并刷新健康数据", systemImage: "arrow.triangle.2.circlepath")
                    }
                    if let error = dataStore.lastError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                } header: {
                    Text("隐私")
                }

                Section {
                    Toggle("每日洞察提醒", isOn: $reminderEnabled)

                    Button {
                        let csv = CSVExporter.generateCSV(from: dataStore)
                        if let url = try? CSVExporter.writeTemporaryFile(csv: csv) {
                            shareItem = ShareItem(url: url)
                        }
                    } label: {
                        Label("导出健康数据 (CSV)", systemImage: "square.and.arrow.up")
                    }
                } header: {
                    Text("数据与提醒")
                } footer: {
                    Text("导出在本机完成，文件仅通过系统分享面板发送给你选择的应用。提醒同样是本机通知，不需要账号或网络服务。")
                }

                Section {
                    Link("隐私政策", destination: Self.privacyURL)
                    Link("用户协议", destination: Self.termsURL)
                    Link("帮助与支持", destination: Self.supportURL)
                } header: {
                    Text("条款与支持")
                }

                Section {
                    HStack {
                        Label("版本", systemImage: "number.circle")
                        Spacer()
                        Text(Self.versionText)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button {
                        UIApplication.shared.open(Self.developerAppsURL)
                    } label: {
                        Label("发现我的其他应用", systemImage: "square.grid.2x2.fill")
                    }
                } header: {
                    Text("更多")
                } footer: {
                    Text("在 App Store 查看同一开发者发布的其他工具。")
                }
            }
            .listStyle(.insetGrouped)
            .responsiveContentWidth()
            .navigationTitle("设置")
            .sheet(item: $shareItem) { item in
                ActivityViewController(activityItems: [item.url])
                    .ignoresSafeArea()
            }
            .onChange(of: reminderEnabled) { _, enabled in
                Task {
                    if enabled {
                        await InsightNotificationManager.scheduleDaily(
                            summary: AppInsightBuilder.summary(for: dataStore)
                        )
                    } else {
                        InsightNotificationManager.cancel()
                    }
                }
            }
        }
    }
}
