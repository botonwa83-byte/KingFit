import Foundation
import SwiftUI
import UserNotifications
import HealthyKingKit

// MARK: - CSV export (private, on-device only)

@MainActor
enum CSVExporter {
    static func generateCSV(from store: HealthDataStore) -> String {
        var lines = ["日期,指标,数值,单位"]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let ordered = MetricType.allCases

        let allDates = Set(ordered.flatMap { metric in
            (store.metricSeries[metric]?.samples ?? []).map { formatter.string(from: $0.date) }
        }).sorted()

        for dateString in allDates {
            for metric in ordered {
                guard let sample = store.metricSeries[metric]?.samples.first(where: {
                    formatter.string(from: $0.date) == dateString
                }) else { continue }
                lines.append("\(dateString),\(metric.displayName),\(String(format: "%.2f", sample.value)),\(metric.unit)")
            }
        }
        return lines.joined(separator: "\n")
    }

    static func writeTemporaryFile(csv: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("KingFit-\(Date().timeIntervalSince1970).csv")
        try csv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}

struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ActivityViewController: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Daily insight reminder

enum InsightNotificationManager {
    static let identifier = "com.healthyking.dailyInsight"

    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional:
            return true
        case .denied:
            return false
        default:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        }
    }

    static func scheduleDaily(summary: String) async {
        guard await requestAuthorization() else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "KingFit 今日洞察"
        content.body = String(summary.prefix(110))
        content.sound = .default

        var date = DateComponents()
        date.hour = 8
        date.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        try? await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
