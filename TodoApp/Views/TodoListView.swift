import SwiftUI

struct TodoListView: View {
    @ObservedObject var viewModel: TodoViewModel
    @State private var showAddTodo = false
    @State private var editingItem: TodoItem? = nil
    @State private var showCategoryManager = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                categoryFilterBar
                    .padding(.vertical, 8)
                    .background(Color(.systemBackground))

                if viewModel.filteredTodos.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(viewModel.filteredTodos) { item in
                            TodoRowView(
                                item: item,
                                category: viewModel.category(for: item.categoryId),
                                onToggle: { viewModel.toggle(item) }
                            )
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) { viewModel.delete(item) } label: {
                                    Label("削除", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button { editingItem = item } label: {
                                    Label("編集", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                            .onTapGesture { editingItem = item }
                        }
                        .onDelete { offsets in
                            viewModel.delete(at: offsets, in: viewModel.filteredTodos)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Todo")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showCategoryManager = true } label: {
                        Image(systemName: "tag")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack {
                        Button {
                            withAnimation { viewModel.showCompleted.toggle() }
                        } label: {
                            Image(systemName: viewModel.showCompleted ? "eye.slash" : "eye")
                        }
                        Button { showAddTodo = true } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddTodo) {
                AddEditTodoView(viewModel: viewModel)
            }
            .sheet(item: $editingItem) { item in
                AddEditTodoView(viewModel: viewModel, existingItem: item)
            }
            .sheet(isPresented: $showCategoryManager) {
                CategoryManageView(viewModel: viewModel)
            }
        }
    }

    // MARK: - Category filter bar

    private var categoryFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(id: nil, name: "すべて", icon: "list.bullet", colorHex: "#3478F6")
                ForEach(viewModel.categories) { cat in
                    filterChip(id: cat.id, name: cat.name, icon: cat.icon, colorHex: cat.colorHex)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func filterChip(id: UUID?, name: String, icon: String, colorHex: String) -> some View {
        let selected = viewModel.selectedCategoryId == id
        return Button {
            withAnimation { viewModel.selectedCategoryId = id }
        } label: {
            Label(name, systemImage: icon)
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selected ? Color(hex: colorHex) : Color(.secondarySystemFill))
                .foregroundStyle(selected ? .white : .primary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.green.opacity(0.6))
            Text("Todoがありません")
                .font(.title3)
                .foregroundStyle(.secondary)
            Button("追加する") { showAddTodo = true }
                .buttonStyle(.borderedProminent)
            Spacer()
        }
    }
}
