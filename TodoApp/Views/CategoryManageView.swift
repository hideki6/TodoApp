import SwiftUI

struct CategoryManageView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: TodoViewModel
    @State private var showAdd = false
    @State private var editingCategory: Category? = nil

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.categories) { cat in
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: cat.colorHex).opacity(0.15))
                                .frame(width: 36, height: 36)
                            Image(systemName: cat.icon)
                                .foregroundStyle(Color(hex: cat.colorHex))
                        }
                        Text(cat.name)
                        Spacer()
                        Text("\(viewModel.todos.filter { $0.categoryId == cat.id }.count)件")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { editingCategory = cat }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) { viewModel.deleteCategory(cat) } label: {
                            Label("削除", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("カテゴリ管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showAdd) {
                CategoryEditView(viewModel: viewModel, category: nil)
            }
            .sheet(item: $editingCategory) { cat in
                CategoryEditView(viewModel: viewModel, category: cat)
            }
        }
    }
}

// MARK: - CategoryEditView

struct CategoryEditView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: TodoViewModel
    var category: Category?

    @State private var name = ""
    @State private var icon = "tag.fill"
    @State private var colorHex = "#3478F6"

    private let icons = [
        "cart.fill", "book.fill", "briefcase.fill", "person.fill",
        "heart.fill", "star.fill", "house.fill", "car.fill",
        "fork.knife", "dumbbell.fill", "music.note", "gamecontroller.fill",
        "airplane", "camera.fill", "pills.fill", "bag.fill",
        "tag.fill", "flag.fill", "leaf.fill", "globe"
    ]

    private let colors = [
        "#3478F6", "#34C759", "#FF9500", "#AF52DE",
        "#FF2D55", "#5AC8FA", "#FF3B30", "#FFCC00",
        "#8E8E93", "#00C7BE"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("名前") {
                    TextField("カテゴリ名", text: $name)
                }

                Section("アイコン") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(icons, id: \.self) { ic in
                            Button {
                                icon = ic
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(icon == ic ? Color(hex: colorHex).opacity(0.2) : Color(.secondarySystemFill))
                                    Image(systemName: ic)
                                        .foregroundStyle(icon == ic ? Color(hex: colorHex) : .secondary)
                                }
                                .frame(height: 44)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(icon == ic ? Color(hex: colorHex) : .clear, lineWidth: 2)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("カラー") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(colors, id: \.self) { hex in
                            Button { colorHex = hex } label: {
                                ZStack {
                                    Circle().fill(Color(hex: hex)).frame(width: 36, height: 36)
                                    if colorHex == hex {
                                        Image(systemName: "checkmark")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("プレビュー") {
                    Label(name.isEmpty ? "カテゴリ名" : name, systemImage: icon)
                        .foregroundStyle(Color(hex: colorHex))
                }
            }
            .navigationTitle(category == nil ? "カテゴリを追加" : "カテゴリを編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let cat = category {
                    name = cat.name; icon = cat.icon; colorHex = cat.colorHex
                }
            }
        }
    }

    private func save() {
        var cat = category ?? Category(name: "", icon: "", colorHex: "")
        cat.name = name.trimmingCharacters(in: .whitespaces)
        cat.icon = icon
        cat.colorHex = colorHex
        if category == nil { viewModel.addCategory(cat) } else { viewModel.updateCategory(cat) }
        dismiss()
    }
}
