import Foundation

struct Category: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var icon: String
    var colorHex: String

    static let defaults: [Category] = [
        Category(name: "買い物", icon: "cart.fill", colorHex: "#3478F6"),
        Category(name: "勉強", icon: "book.fill", colorHex: "#34C759"),
        Category(name: "仕事", icon: "briefcase.fill", colorHex: "#FF9500"),
        Category(name: "プライベート", icon: "person.fill", colorHex: "#AF52DE"),
        Category(name: "健康", icon: "heart.fill", colorHex: "#FF2D55"),
    ]
}
