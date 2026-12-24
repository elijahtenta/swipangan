import SwiftUI
import AppKit
import UniformTypeIdentifiers
import PDFKit

// Reject all redirects: meeting material must never leave the loopback endpoint.
final class NoWorkspaceRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

struct MeetingWorkspaceView: View {
    @ObservedObject var vm: Copilot
    @Environment(\.dismiss) var dismiss
    @State private var tab = 0
    @State private var title = ""
    @State private var brief = ""
    @State private var transcript = ""
    @State private var documents: [WorkspaceDocument] = []
    @State private var question = ""
    @State private var mode: WorkspaceMode = .prepare
    @State private var result = ""
    @State private var status = ""
    @State private var importFiles = false
    @State private var history: [MeetingRecord] = []
    @State private var search = ""
    @State private var pendingDelete: MeetingRecord?
    @State private var working = false
    @State private var requestID = UUID()
    @State private var task: Task<Void, Never>?
    @State private var approved = false
    @State private var resultIsCurrent = false
    private let store = LocalMeetingStore()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Meeting workspace").font(.title2.bold())
                    Text("Prepare, review and organize meetings on this Mac.").foregroundStyle(.secondary)
                }
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            Picker("Workspace", selection: $tab) {
                Text("Prepare & review").tag(0)
                Text("Saved meetings").tag(1)
            }.pickerStyle(.segmented)
            if tab == 0 { editor } else { archive }
            if !status.isEmpty { Text(status).font(.caption).foregroundStyle(.secondary).textSelection(.enabled) }
            Text("No automatic recording or saving. Documents are session-only; saved records contain the title, brief, transcript and result. Use only information you are allowed to process.").font(.caption).foregroundStyle(.secondary)
        }
        .padding(20)
        .background { GlassBackdrop() }
        .tint(SwipanganTheme.amber)
        .frame(minWidth: 820, idealWidth: 900, minHeight: 600, idealHeight: 700)
        .onAppear { transcript = vm.transcript; if !transcript.isEmpty { mode = .recap }; reload() }
        .onDisappear { cancelRequest() }
        .fileImporter(isPresented: $importFiles, allowedContentTypes: [.plainText, .pdf], allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls): addDocuments(urls)
            case .failure(let error): status = error.localizedDescription
            }
        }
        .confirmationDialog("Delete this saved meeting?", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }), titleVisibility: .visible) {
            Button("Delete meeting", role: .destructive) {
                guard let pendingDelete else { return }
                do { try store.delete(pendingDelete.id); status = "Saved meeting deleted."; reload() }
                catch { status = "Delete failed: " + error.localizedDescription }
                self.pendingDelete = nil
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        }
    }

    private var editor: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                TextField("Meeting title", text: $title).font(.headline)
                Text("Meeting brief").font(.headline)
                TextEditor(text: $brief).frame(minHeight: 64).border(.gray.opacity(0.25))
                HStack {
                    Text("Reference documents (\(documents.count)/5)").font(.headline)
                    Spacer()
                    Button("Attach") { importFiles = true }.disabled(documents.count >= 5)
                }
                ForEach(documents) { doc in
                    HStack {
                        Image(systemName: "doc.text")
                        Text(doc.name).lineLimit(1)
                        Spacer()
                        Button { documents.removeAll { $0.id == doc.id }; invalidateResult(); approved = false } label: { Image(systemName: "xmark.circle") }.buttonStyle(.plain).help("Remove document")
                    }.font(.caption)
                }
                Text("TXT and text-based PDF; up to 6,000 characters per file.").font(.caption2).foregroundStyle(.secondary)
                HStack {
                    Text("Transcript / notes").font(.headline)
                    Spacer()
                    Button("Use current transcript") { transcript = vm.transcript; invalidateResult(); approved = false }.disabled(vm.listening || vm.busy)
                }
                TextEditor(text: $transcript).frame(minHeight: 120).border(.gray.opacity(0.25))
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Picker("Task", selection: $mode) { ForEach(WorkspaceMode.allCases) { Text($0.rawValue).tag($0) } }
                if mode == .question { TextField("Question about these materials", text: $question) }
                Toggle("I may process these selected materials locally.", isOn: $approved).font(.callout)
                HStack {
                    Button(working ? "Cancel" : "Generate") {
                        if working { cancelRequest() } else { generate() }
                    }.buttonStyle(.borderedProminent)
                        .disabled(!working && (!approved || !hasMaterials || vm.listening || vm.busy || vm.transcriptionOnly || (mode == .question && question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)))
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(result, forType: .string)
                        status = "Copied result."
                    }.disabled(result.isEmpty || !resultIsCurrent)
                    Spacer()
                    Button("Save meeting") { save() }.disabled(!approved || !hasMaterials || working || (!result.isEmpty && !resultIsCurrent))
                }
                HStack {
                    Text("Workspace model: Qwen3 8B (local)").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Start local AI") { Task { await vm.startOllama() } }.disabled(working || vm.transcriptionOnly || vm.listening)
                    Button("Check AI") { Task { await vm.checkOllama() } }.disabled(working)
                }
                Text(vm.ollamaStatus).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                Text("For long meetings, AI uses the last 18,000 transcript characters and up to 6,000 from each selected document.").font(.caption2).foregroundStyle(.secondary)
                Text(result.isEmpty || resultIsCurrent ? "Result" : "Previous draft — regenerate for these materials").font(.headline)
                TextEditor(text: $result).font(.body).border(.gray.opacity(0.25))
                Text("Review AI-generated notes before sharing. Follow-up drafts are never sent automatically.").font(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .onChange(of: brief) { _, _ in invalidateResult(); approved = false }
        .onChange(of: transcript) { _, _ in invalidateResult(); approved = false }
        .onChange(of: mode) { _, _ in invalidateResult() }
        .onChange(of: question) { _, _ in invalidateResult() }
    }

    private var archive: some View {
        VStack(alignment: .leading) {
            TextField("Search saved meetings", text: $search).textFieldStyle(.roundedBorder)
            if history.isEmpty { ContentUnavailableView("No saved meetings", systemImage: "archivebox", description: Text("Save a meeting explicitly from Prepare & review.")) }
            else {
                List(history.filter { $0.matches(search) }) { record in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(record.title).font(.headline)
                            Text(record.date.formatted(date: .abbreviated, time: .shortened) + " · " + record.mode).font(.caption).foregroundStyle(.secondary)
                            Text(record.result.isEmpty ? record.brief : String(record.result.prefix(160))).lineLimit(2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Open") { load(record) }
                        Button(role: .destructive) { pendingDelete = record } label: { Image(systemName: "trash") }.buttonStyle(.borderless)
                    }
                }
            }
        }
    }

    private var hasMaterials: Bool {
        !brief.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !documents.isEmpty
    }
    private func reload() {
        do { history = try store.list() }
        catch { status = "Could not read local history: " + error.localizedDescription }
    }
    private func load(_ record: MeetingRecord) {
        cancelRequest(); title = record.title; brief = record.brief; transcript = record.transcript
        result = record.result; resultIsCurrent = true; mode = WorkspaceMode(rawValue: record.mode) ?? .recap
        documents = []; question = ""; approved = false; tab = 0
        status = "Saved meeting opened. Reference documents are not retained."
    }
    private func save() {
        guard approved, hasMaterials, !working, result.isEmpty || resultIsCurrent else { return }
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let record = MeetingRecord(id: UUID(), date: Date(), title: name.isEmpty ? "Untitled meeting" : name, brief: brief, transcript: transcript, result: result, mode: mode.rawValue)
        do { try store.save(record); status = "Saved privately on this Mac."; reload() }
        catch { status = "Save failed: " + error.localizedDescription }
    }
    private func addDocuments(_ urls: [URL]) {
        var skipped: [String] = []
        for url in urls {
            guard documents.count < WorkspaceCore.maximumDocuments else { skipped.append(url.lastPathComponent); continue }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= 5_000_000 else { skipped.append(url.lastPathComponent); continue }
                let text: String
                if url.pathExtension.lowercased() == "pdf" {
                    guard let pdf = PDFDocument(url: url) else { skipped.append(url.lastPathComponent); continue }
                    var parts = ""
                    for i in 0..<min(pdf.pageCount, 50) {
                        if let page = pdf.page(at: i)?.string { parts += String(page.prefix(WorkspaceCore.documentLimit)) + "\n" }
                        if parts.count >= WorkspaceCore.documentLimit { break }
                    }
                    text = parts
                } else { text = try String(contentsOf: url, encoding: .utf8) }
                guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { skipped.append(url.lastPathComponent); continue }
                documents.append(WorkspaceDocument(name: url.lastPathComponent, text: String(text.prefix(WorkspaceCore.documentLimit))))
            } catch { skipped.append(url.lastPathComponent) }
        }
        invalidateResult(); approved = false
        status = skipped.isEmpty ? "Documents added locally." : "Some files could not be read or exceeded the limits: " + skipped.joined(separator: ", ")
    }
    private func invalidateResult() {
        cancelRequest(); resultIsCurrent = false
    }
    private func cancelRequest() {
        requestID = UUID(); task?.cancel(); task = nil; working = false
    }
    private func generate() {
        guard approved, hasMaterials, !working, !vm.listening, !vm.busy, !vm.transcriptionOnly else { return }
        let id = UUID(); requestID = id; working = true
        status = "Generating on your local Ollama model…"
        let messages = WorkspaceCore.prompt(mode: mode, brief: brief, transcript: transcript, documents: documents, question: question)
        let model = "qwen3:8b"
        task = Task { @MainActor in
            let configuration = URLSessionConfiguration.ephemeral
            configuration.connectionProxyDictionary = [:]
            let session = URLSession(configuration: configuration, delegate: NoWorkspaceRedirects(), delegateQueue: nil)
            defer { session.finishTasksAndInvalidate(); if requestID == id { working = false; task = nil } }
            do {
                var request = URLRequest(url: URL(string: "http://127.0.0.1:11434/api/chat")!)
                request.httpMethod = "POST"; request.timeoutInterval = 90
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try JSONSerialization.data(withJSONObject: ["model": model, "messages": messages, "stream": false, "think": false, "keep_alive": 0, "options": ["num_predict": 700, "num_ctx": 16384]])
                let (data, response) = try await session.data(for: request)
                guard requestID == id, !Task.isCancelled else { return }
                guard (response as? HTTPURLResponse)?.statusCode == 200,
                      let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let message = object["message"] as? [String: Any],
                      let body = message["content"] as? String,
                      !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    status = "Local model returned no response. Check the installed Ollama model."; return
                }
                result = body; resultIsCurrent = true; status = "Draft ready. Review before sharing."
            } catch {
                guard requestID == id, !Task.isCancelled else { return }
                status = "Local AI unavailable. Start local AI and ensure qwen3:8b is installed. No external AI request was made."
            }
        }
    }
}
