import SwiftUI

struct CalendarView: View {
    @ObservedObject var viewModel: TodoViewModel
    @State private var displayMonth: Date = Date().startOfDay
    @State private var selectedDate: Date = Date().startOfDay
    @State private var showAddTodo = false
    @State private var editingItem: TodoItem? = nil

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    private let weekdays = ["日", "月", "火", "水", "木", "金", "土"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                monthHeader
                weekdayHeader
                monthGrid
                    .padding(.horizontal, 8)

                Divider().padding(.top, 8)

                selectedDayList
            }
            .navigationTitle("カレンダー")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddTodo = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddTodo) {
                AddEditTodoView(viewModel: viewModel)
            }
            .sheet(item: $editingItem) { item in
                AddEditTodoView(viewModel: viewModel, existingItem: item)
            }
        }
    }

    // MARK: - Month header

    private var monthHeader: some View {
        HStack {
            Button { changeMonth(-1) } label: {
                Image(systemName: "chevron.left").font(.title3)
            }
            Spacer()
            Text(monthTitle)
                .font(.title3.weight(.semibold))
            Spacer()
            Button { changeMonth(1) } label: {
                Image(systemName: "chevron.right").font(.title3)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var monthTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yyyy年M月"
        return f.string(from: displayMonth)
    }

    // MARK: - Weekday header

    private var weekdayHeader: some View {
        HStack {
            ForEach(weekdays, id: \.self) { day in
                Text(day)
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(day == "日" ? .red : day == "土" ? .blue : .secondary)
            }
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 4)
    }

    // MARK: - Month grid

    private var monthGrid: some View {
        let days = makeDays()
        return LazyVGrid(columns: columns, spacing: 4) {
            ForEach(days, id: \.self) { date in
                if let date {
                    dayCell(date)
                } else {
                    Color.clear.frame(height: 44)
                }
            }
        }
    }

    private func dayCell(_ date: Date) -> some View {
        let isSelected = date.isSameDay(as: selectedDate)
        let isToday = date.isSameDay(as: Date())
        let items = viewModel.todos(for: date)
        let weekday = calendar.component(.weekday, from: date)

        return Button { selectedDate = date } label: {
            VStack(spacing: 2) {
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 32, height: 32)
                    } else if isToday {
                        Circle()
                            .stroke(Color.accentColor, lineWidth: 1.5)
                            .frame(width: 32, height: 32)
                    }
                    Text("\(calendar.component(.day, from: date))")
                        .font(.callout.weight(isToday || isSelected ? .bold : .regular))
                        .foregroundStyle(
                            isSelected ? .white :
                            weekday == 1 ? .red :
                            weekday == 7 ? .blue : .primary
                        )
                }

                if !items.isEmpty {
                    HStack(spacing: 2) {
                        ForEach(items.prefix(3)) { item in
                            Circle()
                                .fill(dotColor(for: item))
                                .frame(width: 5, height: 5)
                        }
                    }
                } else {
                    Color.clear.frame(height: 5)
                }
            }
            .frame(height: 44)
        }
        .buttonStyle(.plain)
    }

    private func dotColor(for item: TodoItem) -> Color {
        if let catId = item.categoryId, let cat = viewModel.category(for: catId) {
            return Color(hex: cat.colorHex)
        }
        switch item.priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }

    // MARK: - Selected day list

    private var selectedDayList: some View {
        let items = viewModel.todos(for: selectedDate)
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(selectedDate.shortDateString)
                    .font(.headline)
                Spacer()
                Text("\(items.count)件")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            if items.isEmpty {
                VStack {
                    Spacer()
                    Text("この日のTodoはありません")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                    Spacer()
                }
            } else {
                List {
                    ForEach(items) { item in
                        TodoRowView(
                            item: item,
                            category: viewModel.category(for: item.categoryId),
                            onToggle: { viewModel.toggle(item) }
                        )
                        .onTapGesture { editingItem = item }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) { viewModel.delete(item) } label: {
                                Label("削除", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: - Helpers

    private func changeMonth(_ delta: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: delta, to: displayMonth) {
            displayMonth = newMonth
        }
    }

    private func makeDays() -> [Date?] {
        guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: displayMonth)),
              let range = calendar.range(of: .day, in: .month, for: monthStart) else { return [] }

        let firstWeekday = calendar.component(.weekday, from: monthStart) - 1
        let blanks: [Date?] = Array(repeating: nil, count: firstWeekday)
        let days: [Date?] = range.map { day -> Date? in
            calendar.date(byAdding: .day, value: day - 1, to: monthStart)
        }
        return blanks + days
    }
}
