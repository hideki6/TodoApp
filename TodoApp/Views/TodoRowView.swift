import SwiftUI

struct TodoRowView: View {
    let item: TodoItem
    let category: Category?
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(item.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.body)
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
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private var priorityColor: Color {
        switch item.priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }
}
