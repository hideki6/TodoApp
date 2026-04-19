import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = TodoViewModel()

    var body: some View {
        TabView {
            TodoListView(viewModel: viewModel)
                .tabItem {
                    Label("Todo", systemImage: "checklist")
                }

            CalendarView(viewModel: viewModel)
                .tabItem {
                    Label("カレンダー", systemImage: "calendar")
                }
        }
        .onAppear {
            NotificationService.shared.requestAuthorization { _ in }
        }
    }
}
