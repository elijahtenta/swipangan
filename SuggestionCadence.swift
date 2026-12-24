import Foundation

/// One request on a stable transcript, or after continued speech for three seconds.
struct SuggestionCadence {
    private var previous = ""
    private var stableTicks = 0
    private var changedTicks = 0
    mutating func shouldRequest(_ transcript: String, lastRequest: String, thinking: Bool) -> Bool {
        let current = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard current.split(whereSeparator: \.isWhitespace).count >= 3,
              current != lastRequest.trimmingCharacters(in: .whitespacesAndNewlines) else {
            previous = current; stableTicks = 0; changedTicks = 0; return false
        }
        if current == previous { stableTicks += 1 }
        else { previous = current; stableTicks = 0 }
        changedTicks += 1
        guard !thinking, stableTicks >= 2 || changedTicks >= 6 else { return false }
        changedTicks = 0; stableTicks = 0
        return true
    }
}
