# Today

A small iOS app that shows one day: the events from the calendars already on the phone, a short list of one-off tasks for that day, and what you ate.

Mockups: https://claude.ai/artifact/NfGdgfthtg9pugdXn53brr

## Scope

What it does:

- Shows the events for the selected day (today when the app opens), read from the calendars set up on the device.
- Lets you add, edit and delete events through Apple's own event screens.
- Lets you add a task to any day, tick it off, fix its title, delete it, and move an unfinished task to another day.
- Lets you note what you ate today or on a past day, one food at a time, and fix or delete an entry.
- Syncs tasks and food across your own devices through iCloud.
- Can show the number of today's open tasks as a badge on the app's icon.

What it doesn't do (YAGNI): due times, reminders or notification alerts, recurrence, priorities, tags, projects, subtasks, notes, a custom event editor, accounts, or any server. For food: calories, nutrients, portions, meal labels, times, photos, streaks, charts, search across days, export, or planning meals ahead.

## Screens

| Screen | Purpose |
| --- | --- |
| Day view | The date and week strip on a slab of the theme colour, then calendar events, then tasks with an inline "Add a task" field, then, on today and past days, Food. The date is a large rounded numeral beside the spoken day and the month; tap it to pick a day. Scrolling the day folds the header to one line ("Sat, Nov 7 morning"). Tap an event for Apple's event detail sheet; the floating calendar button in the corner adds an event on that day. Tap a task's title to edit it. |
| Food | One pill per food, in the order added, wrapping across the page. The add field reads "What did you eat?" on an empty day and "Add food" after that; Return adds exactly what you typed and keeps the keyboard up, and Return on an empty field puts it away. While it's focused, a strip of suggestions sits just above the keyboard and a tap adds one: your five most-logged foods while the field is empty, then, as you type, up to eight of your own foods and then common ones that match. Tap a pill to fix its name (clearing it deletes the entry); long-press for **Delete**. |
| Move to… | Long-press a task for **Tomorrow** (one tap) or **Move…**, which opens a sheet with Tomorrow, Next week and a month picker, and **Delete**. Done tasks only offer Delete. |
| Leftovers prompt | When yesterday still has open tasks, a banner on today offers **Bring to today** (moves them all) or **Not now** (hides the banner until tomorrow). Nothing moves without asking. |
| Settings | Turn individual calendars on or off. Shows iCloud sync status. **App icon badge** turns the badge on or off. Appearance is a one-tap System / Light / Dark toggle; each theme is shown as its own day in miniature. |
| First run | Asks for calendar access. "Just tasks for now" skips it. |

## Decisions

- **Layout A (stacked)** for the day view: an events card above a tasks card, in the iOS inset-grouped style. The tasks-first (B) and timeline (C) layouts on the canvas were considered and dropped.
- **The header is a slab of the theme colour** that runs up under the status bar, which reads light on it in both appearances. Graphite, whose accent is near-black or near-white, gets a charcoal slab and keeps its red now dot. At accessibility text sizes the numeral gives way to the date as a line of text, so nothing is cut off.
- **The icon is the day as an arc**: hours gone dim, a dot for now, hours left bright. Welcome and About show the same mark, and the launch screen shows it in grey, since it can't know the theme. The day page keeps its own bars and now line.
- **The icon follows the theme.** There's one `.icon` file per theme, with Indigo as the primary icon and the rest as alternates, in the colours of `Theme.iconColors`. iOS shows an alert whenever an app changes its icon, so it changes once, when Settings closes, and only if it doesn't already match.
- **The week strip lives on the slab.** The selected day is a tall rounded pill around its letter and number that glides from day to day; today keeps an outline while another day is selected. Under each day, two small bars show how full it is: hours of events on top (six hours fills it), tasks below (five fills it), bright while any task is open and dim once all are done.
- **Ticking a task off is a small moment**: the check springs with a ripple, the row washes in the accent, a line draws across the title, and the row drops to the done tasks a beat later, while the count ticks down. Ticking today's last open task pops a small "All done" pill in the slab's colour up between the corner buttons, its check drawing in while a few of the day's bars and dots burst out of it like confetti. With Reduce Motion on, the tick, line and reorder happen at once, nothing springs, and the pill fades in without confetti.
- **Finished tasks stay on their day**, crossed out, and drop to the bottom of the list. Unticking one puts it back with the open tasks.
- **Unfinished tasks from yesterday get a prompt to move forward** (the leftovers banner). Older unfinished tasks stay on their day; the week strip's bright task bars still show them. Nothing moves automatically.
- **Tasks can be added to any day** you're viewing, past or future.
- **Tasks can be edited and deleted**: tap the title to edit it in place, long-press for Delete. Task rows have no swipe actions, so a horizontal swipe anywhere on the day always changes the day.
- **Finished tasks are kept forever**, so browsing back shows what got done. No cleanup logic.
- **Food is a quiet third use**, at the end of the page and only on today and past days, since there's nothing to log yet on days to come. It's a list of names and nothing more: no nutrition tracking of any kind, and no Settings switch, since it touches nothing else. The same food can appear twice in a day.
- **Food suggestions come from the journal itself.** Your foods are the distinct names in your entries, counted, so there's no separate list to keep up and deleting a typo's only entry removes it from suggestions. While typing, the strip shows your foods whose name starts with the text (most-logged first), then your foods where every typed word starts one of their words ("salad" finds Chicken Caesar salad), then the same two tiers from `CommonFoods.txt`, about 1,000 everyday names, most common first. Case and accents are ignored: "cafe" finds Café au lait, and "coffee" and "Coffee" count as one food. Suggestions sit above the keyboard because Food is last on the page, where a list under the field would be covered. The food field has autocorrection off, so iOS's own predictive bar doesn't stack under the strip, and the Today corner button steps aside while it's focused.
- **Events are edited with Apple's screens.** Tapping an event opens Apple's event detail sheet, with its Edit and Delete for events you can change; the floating calendar button opens Apple's event editor, starting at the next hour today or 9:00 on other days, in the default calendar. Apple's detail sheet always shows Delete (`allowsEditing` only hides Edit), so a read-only sheet wasn't possible.
- **Declined invitations are hidden.** All-day events show as a slim row at the top of the events card.
- **The badge is off until you ask for it**, since iOS asks to allow notifications before an app can badge its icon. It counts today's open tasks only, not leftovers, like the "left" count beside Tasks. If badges aren't allowed in iOS Settings, the switch stays on, says so and links there, and the badge comes back once they are.
- **iPhone only.** iCloud sync still covers a second iPhone or a reinstall.
- **No quick add from outside the app** in v1 (no Siri, Shortcuts or Control Center).

## Tech

All built-in frameworks, iOS 17+, iPhone only (`TARGETED_DEVICE_FAMILY = 1`).

- **SwiftUI**, one `NavigationStack`, no tab bar.
- **EventKit** for reading events. Only Apple's EventKitUI screens write them.
  - `EKEventStore.requestFullAccessToEvents()` with `NSCalendarsFullAccessUsageDescription` in Info.plist. Write-only access can't read events.
  - `events(matching: predicateForEvents(withStart:end:calendars:))` for the visible day, filtered to the calendars the user has turned on.
  - Skip events where the current user's attendee entry (`isCurrentUser`) has `participantStatus == .declined`.
  - Event detail: `EKEventViewController` with `allowsEditing = true`, wrapped in a `UIViewControllerRepresentable` and shown as a sheet.
  - New event: `EKEventEditViewController` with an unsaved `EKEvent` on the viewed day, also wrapped and shown as a sheet. It saves to the store itself.
  - Listen for `.EKEventStoreChanged` and refetch.
  - Store the IDs of hidden calendars (`calendarIdentifier`) in `@AppStorage`. Events themselves are never stored.
- **UserNotifications** for the badge, asking for `.badge` only. The count for each coming day is scheduled as a local notification at midnight with a badge and no title, body or sound, so it changes overnight without an alert or the app being opened. They're all scheduled again whenever the open tasks change.
- **SwiftData + CloudKit** (private database) for tasks and food.
  - Turn on the iCloud capability with a CloudKit container, plus Background Modes → Remote notifications.
  - CloudKit-backed models need every property optional or defaulted, and no `@Attribute(.unique)`.
  - **Turning on iCloud sync.** v1 builds store tasks on the device only, so the app signs with a free Personal Team. Sync needs a paid Apple Developer Program membership. Then, in Signing & Capabilities, add iCloud (CloudKit, with your container) and Background Modes → Remote notifications (`Today/Today-iCloud.entitlements.disabled` has the matching entitlements), and add `ICLOUD_SYNC` to Active Compilation Conditions. Tasks created before sync is turned on are not lost: the sync build opens the same on-device store and uploads the tasks already in it. That only holds while the bundle ID stays the same; a new bundle ID is a new app with an empty store.

### Data model

```swift
@Model
final class TaskItem {
    var id: UUID = UUID()
    var title: String = ""
    var day: String = ""        // "2026-10-29", in the user's calendar
    var isDone: Bool = false
    var createdAt: Date = Date()
}

@Model
final class FoodEntry {
    var id: UUID = UUID()
    var name: String = ""
    var day: String = ""        // the same date key as tasks
    var createdAt: Date = Date()
}
```

- `day` is a plain date key, not a `Date`, so a task doesn't drift to another day when the device changes time zone.
- Moving a task just sets `day`.
- Sort order: open tasks first, then done tasks (crossed out), each by `createdAt`. No manual reordering in v1.
- Food entries are shown in `createdAt` order. The time is kept only for ordering and isn't shown.
- Adding `FoodEntry` to the container is an additive change: SwiftData migrates the existing store and keeps the tasks in it.
- Leftovers are `day == yesterday && !isDone`. **Bring to today** sets their `day` to today. **Not now** saves today's date in `@AppStorage` so the banner stays hidden until tomorrow.

## Later, maybe

- A small WidgetKit widget showing the next event and the number of open tasks.
- An "Add to Today" App Intent for Siri, Shortcuts and the Action button.
