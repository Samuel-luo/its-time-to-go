import SwiftUI

struct ContentView: View {
    @ObservedObject var store: EventStore
    let panelManager: FloatingPanelManager

    @State private var selection: SidebarDestination? = .events

    var body: some View {
        NavigationSplitView {
            List(SidebarDestination.allCases, selection: $selection) { destination in
                Label(destination.title, systemImage: destination.systemImage)
                    .tag(destination)
            }
            .navigationTitle("Its Time To Go")
            .navigationSplitViewColumnWidth(min: 180, ideal: 210)
        } detail: {
            switch selection ?? .events {
            case .events:
                EventListView(store: store)
            case .floatingWidgets:
                FloatingWidgetsView(store: store, manager: panelManager)
            case .desktopWidgets:
                DesktopWidgetsView(store: store)
            }
        }
        .alert(
            "无法保存数据",
            isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )
        ) {
            Button("好") {
                store.errorMessage = nil
            }
        } message: {
            Text(store.errorMessage ?? "未知错误")
        }
    }
}

private enum SidebarDestination: String, CaseIterable, Identifiable {
    case events
    case floatingWidgets
    case desktopWidgets

    var id: Self { self }

    var title: String {
        switch self {
        case .events:
            "事件"
        case .floatingWidgets:
            "悬浮小组件"
        case .desktopWidgets:
            "桌面小组件"
        }
    }

    var systemImage: String {
        switch self {
        case .events:
            "clock"
        case .floatingWidgets:
            "rectangle.on.rectangle"
        case .desktopWidgets:
            "macwindow"
        }
    }
}
