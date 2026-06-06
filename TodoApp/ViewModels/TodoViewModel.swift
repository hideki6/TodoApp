import Foundation
import Combine

// MARK: - Nested display types

struct TodoNode: Identifiable {
    var id: UUID { item.id }
    var item: TodoItem
    var children: [TodoNode]?

    var childrenIfAny: [TodoNode]? {
        guard let c = children, !c.isEmpty else { return nil }
        return c
    }
}

struct CategoryGroup: Identifiable {
    var id: String          // category UUID string, or "uncategorized"
    var category: Category?
    var nodes: [TodoNode]
}

// MARK: - ViewModel

final class TodoViewModel: ObservableObject {
    @Published var todos: [TodoItem] = []
    @Published var categories: [Category] = []
    @Published var rankingOrder: [UUID] = []
    @Published var selectedCategoryId: UUID? = nil
    @Published var showCompleted: Bool = false

    private let todosKey = "todos_v1"
    private let categoriesKey = "categories_v1"
    private let rankingKey = "ranking_order_v1"

    init() {
        loadCategories()
        loadTodos()
        loadRankingOrder()
    }

    // MARK: - Nested structure

    func buildCategoryGroups() -> [CategoryGroup] {
        let parents = todos.filter { item in
            item.parentId == nil &&
            (showCompleted || !item.isCompleted) &&
            (selectedCategoryId == nil || item.categoryId == selectedCategoryId)
        }.sorted(by: sortItems)

        let grouped = Dictionary(grouping: parents) { $0.categoryId?.uuidString ?? "uncategorized" }

        return grouped.map { key, items in
            let cat = categories.first { $0.id.uuidString == key }
            let nodes: [TodoNode] = items.map { parent in
                let children = todos
                    .filter { $0.parentId == parent.id && (showCompleted || !$0.isCompleted) }
                    .sorted(by: sortItems)
                    .map { TodoNode(item: $0, children: nil) }
                return TodoNode(item: parent, children: children.isEmpty ? nil : children)
            }
            return CategoryGroup(id: key, category: cat, nodes: nodes)
        }
        .sorted {
            if $0.category == nil { return false }
            if $1.category == nil { return true }
            return $0.category!.name < $1.category!.name
        }
    }

    private func sortItems(_ a: TodoItem, _ b: TodoItem) -> Bool {
        if a.priority.rawValue != b.priority.rawValue {
            return a.priority.rawValue > b.priority.rawValue
        }
        switch (a.dueDate, b.dueDate) {
        case (.some(let da), .some(let db)): return da < db
        case (.some, .none): return true
        case (.none, .some): return false
        default: return a.createdAt < b.createdAt
        }
    }

    // MARK: - Ranking

    var rankedTodos: [TodoItem] {
        let incomplete = todos.filter { !$0.isCompleted }
        let ordered = rankingOrder.compactMap { id in incomplete.first { $0.id == id } }
        let newItems = incomplete.filter { !rankingOrder.contains($0.id) }
        return ordered + newItems
    }

    func moveRanking(from source: IndexSet, to destination: Int) {
        var ids = rankedTodos.map { $0.id }
        ids.move(fromOffsets: source, toOffset: destination)
        rankingOrder = ids
        saveRankingOrder()
    }

    // MARK: - Calendar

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

    // Top-level items that can be selected as parent (excluding self)
    func availableParents(excluding id: UUID? = nil) -> [TodoItem] {
        todos.filter { $0.parentId == nil && $0.id != id }
    }

    // MARK: - CRUD Todos

    func add(_ item: TodoItem) {
        todos.append(item)
        rankingOrder.append(item.id)
        saveTodos()
        saveRankingOrder()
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
        // Cascade: delete children first
        todos.filter { $0.parentId == item.id }.forEach { child in
            NotificationService.shared.cancel(notificationId: child.notificationId)
            rankingOrder.removeAll { $0 == child.id }
        }
        todos.removeAll { $0.parentId == item.id }

        NotificationService.shared.cancel(notificationId: item.notificationId)
        todos.removeAll { $0.id == item.id }
        rankingOrder.removeAll { $0 == item.id }

        saveTodos()
        saveRankingOrder()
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

    private func saveRankingOrder() {
        if let data = try? JSONEncoder().encode(rankingOrder) {
            UserDefaults.standard.set(data, forKey: rankingKey)
        }
    }

    private func loadRankingOrder() {
        if let data = UserDefaults.standard.data(forKey: rankingKey),
           let decoded = try? JSONDecoder().decode([UUID].self, from: data) {
            rankingOrder = decoded
        }
    }
}
