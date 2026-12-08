import WidgetKit

struct SimpleEntry: TimelineEntry {
    let date: Date
    let snapshot: AIUsageSnapshot
}

struct AIUsageSnapshot {
    let entries: [AIUsage]
    let updatedAt: Date
}

struct Provider: TimelineProvider {
    typealias Entry = SimpleEntry

    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(
            date: Date(),
            snapshot: AIUsageSnapshot(entries: [], updatedAt: Date())
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        let entry = SimpleEntry(
            date: Date(),
            snapshot: AIUsageSnapshot(entries: [], updatedAt: Date())
        )
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        let entry = SimpleEntry(
            date: Date(),
            snapshot: AIUsageSnapshot(entries: [], updatedAt: Date())
        )
        let timeline = Timeline(
            entries: [entry],
            policy: .after(.now.addingTimeInterval(60 * 15))
        )
        completion(timeline)
    }
}