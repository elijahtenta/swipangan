import Foundation
@main struct SuggestionCadenceTests {
    static func main() {
        let phrase = "What is our top release priority for next week?"
        var c = SuggestionCadence()
        precondition(!c.shouldRequest("hi", lastRequest: "", thinking: false))
        precondition(!c.shouldRequest(phrase, lastRequest: "", thinking: false))
        precondition(!c.shouldRequest(phrase, lastRequest: "", thinking: false))
        precondition(c.shouldRequest(phrase, lastRequest: "", thinking: false))
        precondition(!c.shouldRequest(phrase, lastRequest: phrase, thinking: false))
        for i in 1...9 {
            precondition(!c.shouldRequest(phrase + String(i), lastRequest: phrase, thinking: false))
        }
        precondition(c.shouldRequest(phrase + "10", lastRequest: phrase, thinking: false))
        var blocked = SuggestionCadence()
        for _ in 1...15 { precondition(!blocked.shouldRequest(phrase, lastRequest: "", thinking: true)) }
        precondition(blocked.shouldRequest(phrase, lastRequest: "", thinking: false))
        print("Suggestion cadence: 5 scenarios passed (short, stable, duplicate, continuous, busy).")
    }
}
