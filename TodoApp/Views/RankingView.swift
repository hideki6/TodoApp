import SwiftUI

struct RankingView: View {
    @ObservedObject var viewModel: TodoViewModel
    @State private var editingItem: TodoItem? = nil

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.rankedTodos.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(Array(viewModel.rankedTodos.enumerated()), id: \.element.id) { index, item in
                            rankRow(rank: index + 1, item: item)
                        }
                        .onMove(perform: viewModel.moveRanking)
                    }
                    .listStyle(.plain)
                    .environment(\.editMode, .constant(.active))
                }
            }
            .navigationTitle("ランキング")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation { viewModel.showCompleted.toggle() }
                    } label: {
                        Image(systemName: viewModel.showCompleted ? "eye.slash" : "eye")
                    }
                }
            }
            .sheet(item: $editingItem) { item in
                AddEditTodoView(viewModel: viewModel, existingItem: item)
            }
        }
    }

    // MARK: - Row

    private func rankRow(rank: Int, item: TodoItem) -> some View {
        HStack(spacing: 12) {
            // Rank badge
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(rankColor(rank).opacity(0.12))
                    .frame(width: 44, height: 44)
                VStack(spacing: 0) {
                    if rank <= 3 {
                        Image(systemName: "trophy.fill")
                            .font(.caption2)
                            .foregroundStyle(rankColor(rank))
                    }
                    Text("\(rank)")
                        .font(rank <= 3 ? .callout.weight(.black) : .callout.weight(.bold))
                        .foregroundStyle(rankColor(rank))
                    Text("位")
                        .font(.system(size: 9).weight(.medium))
                        .foregroundStyle(rankColor(rank).opacity(0.8))
                }
            }

            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.body)
                    .strikethrough(item.isCompleted)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)

                HStack(spacing: 6) {
                    if let cat = viewModel.category(for: item.categoryId) {
                        Label(cat.name, systemImage: cat.icon)
                            .font(.caption)
                            .foregroundStyle(Color(hex: cat.colorHex))
                    }

                    if let parentId = item.parentId,
                       let parent = viewModel.todos.first(where: { $0.id == parentId }) {
                        Label(parent.title, systemImage: "arrow.turn.down.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let due = item.dueDate {
                        Label(due.shortDateString, systemImage: "calendar")
                            .font(.caption)
                            .foregroundStyle(due < Date() && !item.isCompleted ? .red : .secondary)
                    }
                }
            }

            Spacer()

            // Priority
            Image(systemName: item.priority.systemImage)
                .foregroundStyle(priorityColor(item.priority))
                .font(.callout)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture { editingItem = item }
        .deleteDisabled(true)
    }

    // MARK: - Helpers

    private func rankColor(_ rank: Int) -> Color {
        switch rank {
        case 1: return Color(hex: "#FFD700") // gold
        case 2: return Color(hex: "#C0C0C0") // silver
        case 3: return Color(hex: "#CD7F32") // bronze
        default: return .secondary
        }
    }

    private func priorityColor(_ p: Priority) -> Color {
        switch p {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "list.number")
                .font(.system(size: 60))
                .foregroundStyle(.orange.opacity(0.6))
            Text("ランキングするTodoがありません")
                .font(.title3)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
}
