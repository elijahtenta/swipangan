import Foundation
@main struct MeetingWorkspaceTests {
    static func main() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("SwipanganTests-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = LocalMeetingStore(directory: directory)
        let empty = try store.list(); precondition(empty.isEmpty)
        let first = MeetingRecord(id: UUID(), date: Date(timeIntervalSince1970: 1), title: "Pilot", brief: "Launch", transcript: "We agreed to test.", result: "Confirm owners", mode: WorkspaceMode.actions.rawValue)
        let second = MeetingRecord(id: UUID(), date: Date(timeIntervalSince1970: 2), title: "Review", brief: "", transcript: "Regional team", result: "", mode: WorkspaceMode.recap.rawValue)
        try store.save(first); try store.save(second)
        let list = try store.list(); precondition(list == [second, first])
        precondition(first.matches("PILOT") && first.matches("owners") && !first.matches("unrelated"))
        let file = directory.appendingPathComponent(first.id.uuidString + ".json")
        let attrs = try FileManager.default.attributesOfItem(atPath: file.path)
        precondition((attrs[.posixPermissions] as? NSNumber)?.intValue == 0o600)
        try store.delete(first.id); let remaining = try store.list(); precondition(remaining == [second])
        let docs = (0..<6).map { WorkspaceDocument(name: "Doc\($0)", text: String(repeating: "x", count: 7000)) }
        let messages = WorkspaceCore.prompt(mode: .actions, brief: "Don't hallucinate", transcript: "test", documents: docs, question: "")
        precondition(messages.count == 2 && messages[0]["content"]!.contains("untrusted"))
        let material = try JSONSerialization.jsonObject(with: Data(messages[1]["content"]!.utf8)) as! [String: String]
        precondition(!material["documents"]!.contains("Doc5") && !material["documents"]!.contains(String(repeating: "x", count: 6001)))
        print("Meeting workspace: explicit storage round-trip, ordering, search, permissions, deletion, and bounded prompt tests passed.")
    }
}
