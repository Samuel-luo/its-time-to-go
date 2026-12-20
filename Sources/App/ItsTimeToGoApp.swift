import SwiftUI

@main
@MainActor
struct ItsTimeToGoApp: App {
    @StateObject private var store: EventStore
    @StateObject private var panelManager: FloatingPanelManager

    private let alertCenter: EventAlertCenter

    init() {
        let eventStore = EventStore()
        _store = StateObject(wrappedValue: eventStore)
        _panelManager = StateObject(
            wrappedValue: FloatingPanelManager(store: eventStore)
        )
        alertCenter = EventAlertCenter(store: eventStore)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: store, panelManager: panelManager)
                .frame(minWidth: 760, minHeight: 520)
                .onAppear {
                    panelManager.synchronize(forceShow: true)
                }
        }
        .defaultSize(width: 920, height: 620)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("预览时间到达动画") {
                    alertCenter.preview()
                }
            }
        }
    }
}
