import SwiftUI

@main
@MainActor
struct ItsTimeToGoApp: App {
    @StateObject private var store: EventStore
    @StateObject private var panelManager: FloatingPanelManager

    init() {
        let eventStore = EventStore()
        _store = StateObject(wrappedValue: eventStore)
        _panelManager = StateObject(
            wrappedValue: FloatingPanelManager(store: eventStore)
        )
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: store, panelManager: panelManager)
                .frame(minWidth: 760, minHeight: 520)
                .onAppear {
                    panelManager.synchronize()
                }
                .onReceive(store.$snapshot) { _ in
                    panelManager.synchronize()
                }
        }
        .defaultSize(width: 920, height: 620)
    }
}
