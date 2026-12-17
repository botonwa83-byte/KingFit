import Foundation

struct StressLogEntry: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let date: Date
    let triggers: [String]
    let note: String
    let stressScore: Int

    init(id: UUID = UUID(), date: Date = Date(), triggers: [String], note: String, stressScore: Int) {
        self.id = id
        self.date = date
        self.triggers = triggers
        self.note = note
        self.stressScore = stressScore
    }
}

enum StressTrigger: String, CaseIterable, Sendable {
    case work = "工作学习"
    case sleep = "睡眠不足"
    case caffeine = "咖啡因"
    case alcohol = "饮酒"
    case exercise = "运动"
    case commute = "通勤"
    case heat = "天气炎热"
    case illness = "身体不适"
    case mood = "情绪波动"
    case other = "其他"

    var symbol: String {
        switch self {
        case .work: return "briefcase.fill"
        case .sleep: return "moon.zzz.fill"
        case .caffeine: return "cup.and.saucer.fill"
        case .alcohol: return "wineglass.fill"
        case .exercise: return "figure.run"
        case .commute: return "car.fill"
        case .heat: return "thermometer.sun.fill"
        case .illness: return "cross.fill"
        case .mood: return "face.smiling.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
}
