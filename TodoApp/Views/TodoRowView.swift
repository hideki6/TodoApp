import SwiftUI

struct TodoRowView: View {
    let item: TodoItem
    let category: Category?
    var depth: Int = 0          // 0 = 大項目, 1 = 小項目
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            if depth > 0 {
                Image(systemName: "arrow.turn.down.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Button(action: onToggle) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(item.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(depth == 0 ? .body : .subheadline)
                    .fontWeight(depth == 0 ? .medium : .regular)
                    .strikethrough(item.isCompleted)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)

                HStack(spacing: 6) {
                    if let cat = category {
                        Label(cat.name, systemImage: cat.icon)
                            .font(.caption)
                            .foregroundStyle(Color(hex: cat.colorHex))
                    }
                    if let due = item.dueDate {
                        Label(due.shortDateString, systemImage: "calendar")
                            .font(.caption)
                            .foregroundStyle(due < Date() && !item.isCompleted ? .red : .secondary)
                    }
                    if item.notificationEnabled {
                        Image(systemName: "bell.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
            }

            Spacer()

            Image(systemName: item.priority.systemImage)
                .foregroundStyle(priorityColor)
                .font(.callout)
        }
        .padding(.vertical, depth == 0 ? 4 : 2)
    }

    private var priorityColor: Color {
        switch item.priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }
}
