import SwiftUI
import UserNotifications

struct AddEditTodoView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: TodoViewModel

    var existingItem: TodoItem?

    @State private var title = ""
    @State private var notes = ""
    @State private var selectedCategoryId: UUID? = nil
    @State private var selectedParentId: UUID? = nil
    @State private var hasDueDate = false
    @State private var dueDate = Date()
    @State private var priority: Priority = .medium
    @State private var notificationEnabled = false
    @State private var notificationDenied = false

    private var isEditing: Bool { existingItem != nil }

    // 大項目が存在する（＝子項目を持つ）場合は親設定不可
    private var hasChildren: Bool {
        guard let id = existingItem?.id else { return false }
        return viewModel.todos.contains { $0.parentId == id }
    }

    private var availableParents: [TodoItem] {
        viewModel.availableParents(excluding: existingItem?.id)
    }

    var body: some View {
        NavigationStack {
            Form {
                // MARK: タイトル
                Section("タイトル") {
                    TextField("Todoを入力", text: $title)
                }

                // MARK: メモ
                Section("メモ") {
                    TextField("メモ（任意）", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                // MARK: 階層（親項目）
                Section {
                    if hasChildren {
                        Label("子項目があるため親項目に設定できません", systemImage: "info.circle")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("親項目", selection: $selectedParentId) {
                            Text("なし（大項目）").tag(Optional<UUID>.none)
                            ForEach(availableParents) { parent in
                                HStack {
                                    if let cat = viewModel.category(for: parent.categoryId) {
                                        Image(systemName: cat.icon)
                                            .foregroundStyle(Color(hex: cat.colorHex))
                                    }
                                    Text(parent.title)
                                }
                                .tag(Optional(parent.id))
                            }
                        }
                        .onChange(of: selectedParentId) { _, newParentId in
                            // 親のカテゴリを継承
                            if let pid = newParentId,
                               let parent = viewModel.todos.first(where: { $0.id == pid }),
                               let catId = parent.categoryId {
                                selectedCategoryId = catId
                            }
                        }
                    }
                } header: {
                    Text("階層")
                } footer: {
                    Text("親項目を選ぶと小項目になります")
                        .font(.caption)
                }

                // MARK: カテゴリ
                Section("カテゴリ") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            categoryChip(id: nil, name: "なし", icon: "tag.slash", colorHex: "#8E8E93")
                            ForEach(viewModel.categories) { cat in
                                categoryChip(id: cat.id, name: cat.name, icon: cat.icon, colorHex: cat.colorHex)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    // 親が選ばれているときはカテゴリは親に従う
                    .disabled(selectedParentId != nil)
                    .opacity(selectedParentId != nil ? 0.5 : 1)

                    if selectedParentId != nil {
                        Text("カテゴリは親項目に従います")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                // MARK: 優先度
                Section("優先度") {
                    Picker("優先度", selection: $priority) {
                        ForEach(Priority.allCases) { p in
                            Label(p.label, systemImage: p.systemImage).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                // MARK: 期限
                Section("期限") {
                    Toggle("期限を設定", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("日時", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
                            .environment(\.locale, Locale(identifier: "ja_JP"))
                    }
                }

                // MARK: 通知
                if hasDueDate {
                    Section("通知") {
                        if notificationDenied {
                            Label("通知が許可されていません。設定アプリから許可してください。", systemImage: "bell.slash")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Toggle("リマインダー通知", isOn: $notificationEnabled)
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "編集" : "新しいTodo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                        .fontWeight(.semibold)
                }
            }
            .onAppear(perform: populate)
            .onChange(of: notificationEnabled) { _, enabled in
                if enabled { checkNotificationPermission() }
            }
        }
    }

    // MARK: - Category chip

    private func categoryChip(id: UUID?, name: String, icon: String, colorHex: String) -> some View {
        let selected = selectedCategoryId == id
        return Button {
            selectedCategoryId = id
        } label: {
            Label(name, systemImage: icon)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selected ? Color(hex: colorHex).opacity(0.2) : Color(.secondarySystemFill))
                .foregroundStyle(selected ? Color(hex: colorHex) : .secondary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(selected ? Color(hex: colorHex) : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Logic

    private func populate() {
        guard let item = existingItem else { return }
        title = item.title
        notes = item.notes
        selectedCategoryId = item.categoryId
        selectedParentId = item.parentId
        hasDueDate = item.dueDate != nil
        dueDate = item.dueDate ?? Date()
        priority = item.priority
        notificationEnabled = item.notificationEnabled
        checkNotificationPermission()
    }

    private func checkNotificationPermission() {
        NotificationService.shared.checkAuthorizationStatus { status in
            if status == .denied {
                notificationDenied = true
                notificationEnabled = false
            } else if status == .notDetermined {
                NotificationService.shared.requestAuthorization { granted in
                    if !granted { notificationDenied = true; notificationEnabled = false }
                }
            }
        }
    }

    private func save() {
        var item = existingItem ?? TodoItem(title: "")
        item.title = title.trimmingCharacters(in: .whitespaces)
        item.notes = notes
        item.categoryId = selectedCategoryId
        item.parentId = selectedParentId
        item.dueDate = hasDueDate ? dueDate : nil
        item.priority = priority
        item.notificationEnabled = hasDueDate && notificationEnabled

        if isEditing { viewModel.update(item) } else { viewModel.add(item) }
        dismiss()
    }
}
