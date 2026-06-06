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

                let groups = viewModel.buildCategoryGroups()
                if groups.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(groups) { group in
                            Section {
                                ForEach(group.nodes) { node in
                                    parentRow(node)
                                }
                            } header: {
                                categoryHeader(group)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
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

    // MARK: - Category header

    @ViewBuilder
    private func categoryHeader(_ group: CategoryGroup) -> some View {
        if let cat = group.category {
            Label(cat.name, systemImage: cat.icon)
                .foregroundStyle(Color(hex: cat.colorHex))
                .font(.subheadline.weight(.semibold))
        } else {
            Label("未分類", systemImage: "tray")
                .foregroundStyle(.secondary)
                .font(.subheadline.weight(.semibold))
        }
    }

    // MARK: - Row builders

    @ViewBuilder
    private func parentRow(_ node: TodoNode) -> some View {
        if let children = node.childrenIfAny {
            DisclosureGroup {
                ForEach(children) { child in
                    childRow(child)
                }
            } label: {
                TodoRowView(
                    item: node.item,
                    category: nil,          // category shown in section header
                    depth: 0,
                    onToggle: { viewModel.toggle(node.item) }
                )
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) { viewModel.delete(node.item) } label: {
                    Label("削除", systemImage: "trash")
                }
            }
            .swipeActions(edge: .leading) {
                Button { editingItem = node.item } label: {
                    Label("編集", systemImage: "pencil")
                }
                .tint(.blue)
            }
        } else {
            TodoRowView(
                item: node.item,
                category: nil,
                depth: 0,
                onToggle: { viewModel.toggle(node.item) }
            )
            .contentShape(Rectangle())
            .onTapGesture { editingItem = node.item }
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) { viewModel.delete(node.item) } label: {
                    Label("削除", systemImage: "trash")
                }
            }
            .swipeActions(edge: .leading) {
                Button { editingItem = node.item } label: {
                    Label("編集", systemImage: "pencil")
                }
                .tint(.blue)
            }
        }
    }

    private func childRow(_ node: TodoNode) -> some View {
        TodoRowView(
            item: node.item,
            category: nil,
            depth: 1,
            onToggle: { viewModel.toggle(node.item) }
        )
        .contentShape(Rectangle())
        .onTapGesture { editingItem = node.item }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) { viewModel.delete(node.item) } label: {
                Label("削除", systemImage: "trash")
            }
        }
        .swipeActions(edge: .leading) {
            Button { editingItem = node.item } label: {
                Label("編集", systemImage: "pencil")
            }
            .tint(.blue)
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
