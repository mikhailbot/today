import Testing
@testable import Today

struct FoodSuggestionsTests {
    @Test func emptyFieldOffersYourFiveMostLoggedFoods() {
        let logged = ["Apple", "Coffee", "Toast", "Coffee", "Tea", "Rice", "Toast", "Coffee", "Soup", "Salad"]
        let foods = FoodSuggestions(logged: logged, common: ["Bagel"])
        // Most-logged first; a tie goes to the one logged last, and nothing from the common list.
        #expect(foods.suggestions(for: "") == ["Coffee", "Toast", "Salad", "Soup", "Rice"])
        #expect(foods.suggestions(for: "   ") == ["Coffee", "Toast", "Salad", "Soup", "Rice"])
    }

    @Test func yourFoodsComeBeforeCommonOnesEvenWhenOnlyAWordMatches() {
        let logged = ["Chicken Caesar salad", "Salmon", "Salmon"]
        let foods = FoodSuggestions(logged: logged, common: ["Salad", "Salsa", "Greek salad", "Salmon"])
        // Your name starts, then your word starts, then the common list's two tiers in its order.
        #expect(foods.suggestions(for: "sal") == ["Salmon", "Chicken Caesar salad", "Salad", "Salsa", "Greek salad"])
    }

    @Test func aFoodThatStartsWithTheTextOutranksAMoreLoggedWordMatch() {
        let logged = ["Iced tea", "Iced tea", "Iced tea", "Tea"]
        let foods = FoodSuggestions(logged: logged, common: [])
        #expect(foods.suggestions(for: "tea") == ["Tea", "Iced tea"])
    }

    @Test func everyTypedWordHasToStartAWordOfTheName() {
        let foods = FoodSuggestions(logged: [], common: ["Chicken Caesar salad", "Chicken pizza", "Spinach"])
        #expect(foods.suggestions(for: "sal ch") == ["Chicken Caesar salad"])
        #expect(foods.suggestions(for: "chicken pizza") == ["Chicken pizza"])
        // A word in the middle of a word doesn't count.
        #expect(foods.suggestions(for: "inach").isEmpty)
    }

    @Test func caseAndAccentsDontMakeADifferentFood() {
        let logged = ["coffee", "Café au lait", "Coffee", "Tea", "Tea", "Tea"]
        let foods = FoodSuggestions(logged: logged, common: ["Coffee", "Cafe au lait", "Crêpes"])
        // "coffee" and "Coffee" count as one food logged twice, under the spelling used last.
        #expect(foods.yours == ["Tea", "Coffee", "Café au lait"])
        #expect(foods.suggestions(for: "CAFE") == ["Café au lait"])
        #expect(foods.suggestions(for: "crepe") == ["Crêpes"])
        #expect(foods.suggestions(for: "c") == ["Coffee", "Café au lait", "Crêpes"])
    }

    @Test func showsUpToEightSuggestions() {
        let common = (1...12).map { "Cake \($0)" }
        #expect(FoodSuggestions(logged: [], common: common).suggestions(for: "cake") == Array(common.prefix(8)))
    }

    @Test func theBundledListLoads() {
        let common = FoodSuggestions(logged: []).suggestions(for: "pad")
        #expect(common.starts(with: ["Pad thai", "Pad see ew"]))
    }
}
