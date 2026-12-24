import SwiftData
import SwiftUI
import UserNotifications

/// Keeps the app icon's badge at the number of today's open tasks, while the Settings switch is on.
struct TaskBadge: ViewModifier {
    static let storageKey = "showsTaskBadge"

    let today: String
    @AppStorage(storageKey) private var isOn = false
    @Query(filter: #Predicate<TaskItem> { $0.isDone == false }) private var open: [TaskItem]
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        let days = open.map(\.day).sorted()
        // The phase too, for coming back from allowing badges in iOS Settings.
        content.task(id: "\(isOn)|\(today)|\(scenePhase)|\(days)") {
            let shows = isOn ? await Self.isAllowed() : false
            guard !Task.isCancelled else { return }
            Self.show(shows ? Self.counts(openDays: days, today: today) : [:], today: today)
        }
    }

    /// Whether iOS lets the app badge its icon.
    static func isAllowed() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().badgeSetting == .enabled
    }

    /// The badge on each day from today that has open tasks, and 0 on the day after a run of them.
    static func counts(openDays: [String], today: String) -> [String: Int] {
        var counts: [String: Int] = [:]
        for day in openDays where day >= today {
            counts[day, default: 0] += 1
            counts[DayKey.adding(1, to: day), default: 0] += 0
        }
        return counts
    }

    /// Badges the icon now, and at each coming midnight through a notification that has only a badge, so
    /// the count is right in the morning before the app is opened. iOS keeps the 64 soonest.
    private static func show(_ counts: [String: Int], today: String) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.setBadgeCount(counts[today] ?? 0)
        for (day, count) in counts where day > today {
            let content = UNMutableNotificationContent()
            content.badge = count as NSNumber
            let midnight = Calendar.current.dateComponents([.era, .year, .month, .day, .hour, .minute],
                                                           from: DayKey.date(for: day))
            center.add(UNNotificationRequest(identifier: day, content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: midnight, repeats: false)))
        }
    }
}
