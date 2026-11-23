import Foundation

/// The foods offered above the keyboard while adding food: your own foods first, most-logged first,
/// then the bundled common foods in their order. Your foods are the distinct names in your entries.
struct FoodSuggestions {
    /// Your foods, most-logged first; a tie goes to the one logged most recently.
    let yours: [String]
    private let common: [String]

    /// `logged` is every entry's name, oldest first.
    init(logged: [String], common: [String] = FoodSuggestions.common) {
        var foods: [String: (name: String, count: Int, last: Int)] = [:]
        for (i, name) in logged.enumerated() {
            let key = Self.key(name)
            guard !key.isEmpty else { continue }
            // The latest spelling stands for the food, so fixing a name fixes its suggestion.
            foods[key] = (name, (foods[key]?.count ?? 0) + 1, i)
        }
        yours = foods.values.sorted { ($0.count, $0.last) > ($1.count, $1.last) }.map(\.name)
        self.common = common
    }

    /// With nothing typed, your five most-logged foods. Otherwise, from your foods and then the common
    /// ones: names that start with what's typed, then names where every typed word starts one of theirs.
    func suggestions(for query: String, limit: Int = 8) -> [String] {
        let typed = Self.key(query)
        guard !typed.isEmpty else { return Array(yours.prefix(5)) }
        let typedWords = Self.words(typed)
        var seen = Set<String>()
        var found: [String] = []
        for list in [yours, common] {
            var starts: [String] = [], wordStarts: [String] = []
            for name in list {
                let key = Self.key(name)
                if key.hasPrefix(typed) {
                    starts.append(name)
                } else if !typedWords.isEmpty, typedWords.allSatisfy({ word in
                    Self.words(key).contains { $0.hasPrefix(word) }
                }) {
                    wordStarts.append(name)
                }
            }
            for name in starts + wordStarts where seen.insert(Self.key(name)).inserted {
                found.append(name)
                if found.count == limit { return found }
            }
        }
        return found
    }

    /// Case, accents, apostrophes and extra spaces don't make a different food: "cafe" finds "Café au lait".
    static func key(_ name: String) -> String {
        name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .filter { $0 != "'" && $0 != "’" }
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    private static func words(_ key: String) -> [Substring] {
        key.split { !$0.isLetter && !$0.isNumber }
    }

    /// About a thousand everyday foods, most common first, read once from `CommonFoods.txt`.
    static let common: [String] = {
        guard let url = Bundle.main.url(forResource: "CommonFoods", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }()
}
