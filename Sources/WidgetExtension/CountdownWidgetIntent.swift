import AppIntents

struct CountdownEventEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "事件")
    static let defaultQuery = CountdownEventEntityQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct CountdownEventEntityQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [CountdownEventEntity] {
        let eventsByID = Dictionary(
            uniqueKeysWithValues: SharedStore.load().events.map { ($0.id, $0) }
        )

        return identifiers.compactMap { id in
            guard let event = eventsByID[id] else { return nil }
            return CountdownEventEntity(
                id: event.id,
                name: event.isDeleted ? "事件已删除" : event.name
            )
        }
    }

    func suggestedEntities() async throws -> [CountdownEventEntity] {
        SharedStore.load().events
            .filter { !$0.isDeleted }
            .map { CountdownEventEntity(id: $0.id, name: $0.name) }
    }

    func defaultResult() async -> CountdownEventEntity? {
        (try? await suggestedEntities())?.first
    }
}

struct SelectCountdownEventIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "选择倒计时事件"
    static let description = IntentDescription("选择一个已在 App 中创建的事件。")

    @Parameter(title: "事件")
    var event: CountdownEventEntity?
}
