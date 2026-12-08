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
            snapshot: loadSnapshot()
        )
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        let entry = SimpleEntry(
            date: Date(),
            snapshot: loadSnapshot()
        )
        let timeline = Timeline(
            entries: [entry],
            policy: .after(.now.addingTimeInterval(60 * 15))
        )
        completion(timeline)
    }

    /// Lê o snapshot salvo pelo app principal via App Group.
    private func loadSnapshot() -> AIUsageSnapshot {
        // Usar UserDefaults com o App Group diretamente (a extensão não pode importar o target do app)
        let defaults = UserDefaults(suiteName: "group.com.zainlet.aiusagewidget")
        guard let defaults,
              let data = defaults.data(forKey: "ai_usage_snapshot"),
              let snapshot = try? JSONDecoder().decode(AIUsageSnapshot.self, from: data) else {
            return AIUsageSnapshot(entries: [], updatedAt: Date())
        }
        return snapshot
    }
}