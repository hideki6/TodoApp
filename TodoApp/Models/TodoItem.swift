import Foundation

enum Priority: Int, Codable, CaseIterable, Identifiable {
    case low = 0
    case medium = 1
    case high = 2

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .low: return "低"
        case .medium: return "中"
        case .high: return "高"
        }
    }

    var systemImage: String {
        switch self {
        case .low: return "arrow.down.circle.fill"
        case .medium: return "minus.circle.fill"
        case .high: return "arrow.up.circle.fill"
        }
    }
}

struct TodoItem: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var notes: String = ""
    var categoryId: UUID?
    var parentId: UUID?      // 小項目の場合、大項目のID
    var dueDate: Date?
    var priority: Priority = .medium
    var isCompleted: Bool = false
    var notificationEnabled: Bool = false
    var notificationId: String = UUID().uuidString
    var createdAt: Date = Date()
}
