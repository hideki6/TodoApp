import Foundation
import Combine

final class TodoViewModel: ObservableObject {
    @Published var todos: [TodoItem] = []
    @Published var categories: [Category] = []
    @Published var selectedCategoryId: UUID? = nil
    @Published var showCompleted: Bool = false

    private let todosKey = "todos_v1"
    private let categoriesKey = "categories_v1"

    init() {
        loadCategories()
        loadTodos()
    }

    // MARK: - Filtered

    var filteredTodos: [TodoItem] {
        todos
            .filter { showCompleted || !$0.isCompleted }
            .filter { selectedCategoryId == nil || $0.categoryId == selectedCategoryId }
            .sorted {
                if $0.priority.rawValue != $1.priority.rawValue {
                    return $0.priority.rawValue > $1.priority.rawValue
                }
                switch ($0.dueDate, $1.dueDate) {
                case (.some(let a), .some(let b)): return a < b
                case (.some, .none): return true
                case (.none, .some): return false
                default: return $0.createdAt < $1.createdAt
                }
            }
    }

    func todos(for date: Date) -> [TodoItem] {
        let cal = Calendar.current
        return todos.filter { item in
            guard let d = item.dueDate else { return false }
            return cal.isDate(d, inSameDayAs: date)
        }
    }

    func category(for id: UUID?) -> Category? {
        guard let id else { return nil }
        return categories.first { $0.id == id }
    }

    // MARK: - CRUD Todos

    func add(_ item: TodoItem) {
        todos.append(item)
        saveTodos()
        NotificationService.shared.schedule(for: item)
    }

    func update(_ item: TodoItem) {
        guard let index = todos.firstIndex(where: { $0.id == item.id }) else { return }
        NotificationService.shared.cancel(notificationId: todos[index].notificationId)
        todos[index] = item
        saveTodos()
        NotificationService.shared.schedule(for: item)
    }

    func toggle(_ item: TodoItem) {
        guard let index = todos.firstIndex(where: { $0.id == item.id }) else { return }
        todos[index].isCompleted.toggle()
        saveTodos()
        if todos[index].isCompleted {
            NotificationService.shared.cancel(notificationId: item.notificationId)
        } else {
            NotificationService.shared.schedule(for: todos[index])
        }
    }

    func delete(_ item: TodoItem) {
        NotificationService.shared.cancel(notificationId: item.notificationId)
        todos.removeAll { $0.id == item.id }
        saveTodos()
    }

    func delete(at offsets: IndexSet, in list: [TodoItem]) {
        let ids = offsets.map { list[$0].id }
        ids.forEach { id in
            if let item = todos.first(where: { $0.id == id }) {
                NotificationService.shared.cancel(notificationId: item.notificationId)
            }
        }
        todos.removeAll { ids.contains($0.id) }
        saveTodos()
    }

    // MARK: - CRUD Categories

    func addCategory(_ cat: Category) {
        categories.append(cat)
        saveCategories()
    }

    func updateCategory(_ cat: Category) {
        guard let i = categories.firstIndex(where: { $0.id == cat.id }) else { return }
        categories[i] = cat
        saveCategories()
    }

    func deleteCategory(_ cat: Category) {
        todos.indices.forEach { if todos[$0].categoryId == cat.id { todos[$0].categoryId = nil } }
        categories.removeAll { $0.id == cat.id }
        saveTodos()
        saveCategories()
        if selectedCategoryId == cat.id { selectedCategoryId = nil }
    }

    // MARK: - Persistence

    private func saveTodos() {
        if let data = try? JSONEncoder().encode(todos) {
            UserDefaults.standard.set(data, forKey: todosKey)
        }
    }

    private func loadTodos() {
        if let data = UserDefaults.standard.data(forKey: todosKey),
           let decoded = try? JSONDecoder().decode([TodoItem].self, from: data) {
            todos = decoded
        }
    }

    private func saveCategories() {
        if let data = try? JSONEncoder().encode(categories) {
            UserDefaults.standard.set(data, forKey: categoriesKey)
        }
    }

    private func loadCategories() {
        if let data = UserDefaults.standard.data(forKey: categoriesKey),
           let decoded = try? JSONDecoder().decode([Category].self, from: data) {
            categories = decoded
        } else {
            categories = Category.defaults
            saveCategories()
        }
    }
}
