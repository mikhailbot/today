import Foundation
import SwiftData

/// One thing eaten on a day: just its name. Entries keep the order they were added.
@Model
final class FoodEntry {
    var id: UUID = UUID()
    var name: String = ""
    var day: String = ""        // the same date key as tasks
    var createdAt: Date = Date()

    init(name: String, day: String, createdAt: Date = Date()) {
        self.name = name
        self.day = day
        self.createdAt = createdAt
    }
}
