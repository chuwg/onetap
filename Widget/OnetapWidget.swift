import SwiftData
import SwiftUI
import WidgetKit

struct RemainingEntry: TimelineEntry {
    let date: Date
    let remaining: Int?
}

struct RemainingProvider: TimelineProvider {
    func placeholder(in context: Context) -> RemainingEntry {
        RemainingEntry(date: .now, remaining: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (RemainingEntry) -> Void) {
        completion(load())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RemainingEntry>) -> Void) {
        completion(Timeline(entries: [load()], policy: .never))
    }

    private func load() -> RemainingEntry {
        let descriptor = FetchDescriptor<TaskItem>(predicate: #Predicate { $0.completedAt == nil })
        let count = try? ModelContext(Store.makeContainer()).fetchCount(descriptor)
        return RemainingEntry(date: .now, remaining: count)
    }
}

@main
struct OnetapWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "remaining", provider: RemainingProvider()) { entry in
            VStack {
                Text(entry.remaining.map(String.init) ?? "–").font(.largeTitle.bold())
                Text("남은 할 일").font(.caption)
            }
            .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("남은 할 일")
        .description("남은 할 일 개수를 보여 줍니다.")
        .supportedFamilies([.systemSmall])
    }
}
