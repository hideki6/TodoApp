import SwiftUI
import UserNotifications

struct AddEditTodoView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: TodoViewModel

    var existingItem: TodoItem?

    @State private var title = ""
    @State private var notes = ""
    @State private var selectedCategoryId: UUID? = nil
    @State private var hasDueDate = false
    @State private var dueDate = Date()
    @State private var priority: Priority = .medium
    @State private var notificationEnabled = false
    @State private var notificationDenied = false

    private var isEditing: Bool { existingItem != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("タイトル") {
                    TextField("Todoを入力", text: $title)
                }

                Section("メモ") {
                    TextField("メモ（任意）", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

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
                }

                Section("優先度") {
                    Picker("優先度", selection: $priority) {
                        ForEach(Priority.allCases) { p in
                            Label(p.label, systemImage: p.systemImage).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("期限") {
                    Toggle("期限を設定", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("日時", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])
                            .environment(\.locale, Locale(identifier: "ja_JP"))
                    }
                }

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
        hasDueDate = item.dueDate != nil
        dueDate = item.dueDate ?? Date()
        priority = item.priority
        notificationEnabled = item.notificationEnabled

        checkNotificationPermission()
    }

    private func checkNotificationPermission() {
        NotificationService.shared.checkAuthorizationStatus { status in
            if status == .denied { notificationDenied = true; notificationEnabled = false }
            else if status == .notDetermined {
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
        item.dueDate = hasDueDate ? dueDate : nil
        item.priority = priority
        item.notificationEnabled = hasDueDate && notificationEnabled

        if isEditing { viewModel.update(item) } else { viewModel.add(item) }
        dismiss()
    }
}
