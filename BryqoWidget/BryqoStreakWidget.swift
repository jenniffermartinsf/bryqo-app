import SwiftUI
import WidgetKit

struct BryqoEntry: TimelineEntry {
    let date: Date
    let state: WidgetState

    init(date: Date, snapshot: BryqoWidgetSnapshot?) {
        self.date = date
        state = WidgetState(snapshot, at: date)
    }

    init(date: Date, state: WidgetState) {
        self.date = date
        self.state = state
    }

    var moment: ValleyMoment {
        let time = Calendar.current.dateComponents([.hour, .minute], from: date)
        return ValleyMoment(state, hour: Double(time.hour ?? 0) + Double(time.minute ?? 0) / 60)
    }

    /// For the widget gallery, before there is any progress to show.
    static let sample = BryqoEntry(
        date: Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: .now) ?? .now,
        state: .progress(WidgetProgress(streakDays: 5, isStreakAtRisk: false, dailyXp: 20, goalXp: 30, dueReviews: 0))
    )
}

struct BryqoProvider: TimelineProvider {
    func placeholder(in context: Context) -> BryqoEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (BryqoEntry) -> Void) {
        let snapshot = BryqoSharedStore.read()
        completion(context.isPreview && snapshot == nil ? .sample : BryqoEntry(date: .now, snapshot: snapshot))
    }

    /// One entry an hour: the sky moves, 18h brings the last call and midnight turns the day, all
    /// without opening the app. The app itself asks for a redraw when the progress changes.
    func getTimeline(in context: Context, completion: @escaping (Timeline<BryqoEntry>) -> Void) {
        let now = Date.now
        let snapshot = BryqoSharedStore.read()
        let nextHour = Calendar.current.nextDate(
            after: now, matching: DateComponents(minute: 0), matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(3600)
        let dates = [now] + (0..<24).map { nextHour.addingTimeInterval(Double($0) * 3600) }
        completion(Timeline(entries: dates.map { BryqoEntry(date: $0, snapshot: snapshot) }, policy: .atEnd))
    }
}

struct BryqoStreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "BryqoStreakWidget", provider: BryqoProvider()) { entry in
            BryqoWidgetView(entry: entry)
        }
        .configurationDisplayName("Bryqo")
        .description("Uma janela para o seu vale: estude e veja o Brix subir na barragem.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
        .contentMarginsDisabled()
    }
}

#Preview("Pequeno", as: .systemSmall) {
    BryqoStreakWidget()
} timeline: {
    BryqoEntry.sample
    BryqoEntry.preview(hour: 20, days: 12, atRisk: true, xp: 0)
    BryqoEntry.preview(hour: 22, days: 365, atRisk: false, xp: 30)
}

#Preview("Médio", as: .systemMedium) {
    BryqoStreakWidget()
} timeline: {
    BryqoEntry.sample
    BryqoEntry.preview(hour: 20, days: 12, atRisk: true, xp: 0)
    BryqoEntry.preview(hour: 22, days: 365, atRisk: false, xp: 30)
}

private extension BryqoEntry {
    static func preview(hour: Int, days: Int, atRisk: Bool, xp: Int) -> BryqoEntry {
        BryqoEntry(
            date: Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: .now)!,
            state: .progress(WidgetProgress(
                streakDays: days, isStreakAtRisk: atRisk, dailyXp: xp, goalXp: 30, dueReviews: 0
            ))
        )
    }
}
