import SwiftUI
import WidgetKit

struct CountdownWidgetEntry: TimelineEntry {
    let date: Date
    let event: CountdownEvent?
}

struct CountdownWidgetProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CountdownWidgetEntry {
        CountdownWidgetEntry(
            date: .now,
            event: CountdownEvent(
                name: "下班",
                targetDate: Date.now.addingTimeInterval(7_200),
                recurrence: .daily
            )
        )
    }

    func snapshot(
        for configuration: SelectCountdownEventIntent,
        in context: Context
    ) async -> CountdownWidgetEntry {
        entry(for: configuration, date: .now)
    }

    func timeline(
        for configuration: SelectCountdownEventIntent,
        in context: Context
    ) async -> Timeline<CountdownWidgetEntry> {
        let now = Date.now
        let currentEntry = entry(for: configuration, date: now)
        guard
            let event = currentEntry.event,
            let target = event.nextOccurrence(after: now)
        else {
            return Timeline(entries: [currentEntry], policy: .never)
        }

        let transitionDate = target.addingTimeInterval(1)
        let transitionEntry = CountdownWidgetEntry(date: transitionDate, event: event)
        let nextRefresh = event.nextOccurrence(after: transitionDate)
            .map { $0.addingTimeInterval(1) }

        return Timeline(
            entries: [currentEntry, transitionEntry],
            policy: nextRefresh.map(TimelineReloadPolicy.after) ?? .never
        )
    }

    private func entry(
        for configuration: SelectCountdownEventIntent,
        date: Date
    ) -> CountdownWidgetEntry {
        let eventID = configuration.event?.id
        let event = SharedStore.load().events.first { $0.id == eventID }
        return CountdownWidgetEntry(date: date, event: event)
    }
}

struct CountdownWidgetEntryView: View {
    let entry: CountdownWidgetEntry

    var body: some View {
        CountdownCardView(event: entry.event, now: entry.date, drawsChrome: false)
            .containerBackground(for: .widget) {
                WidgetPlate(shape: ContainerRelativeShape())
            }
    }
}

struct CountdownWidget: Widget {
    let kind = "CountdownWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: SelectCountdownEventIntent.self,
            provider: CountdownWidgetProvider()
        ) { entry in
            CountdownWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("倒计时")
        .description("显示一个在 Its Time To Go 中创建的事件。")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
