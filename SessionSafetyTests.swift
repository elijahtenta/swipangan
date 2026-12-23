import Foundation
@main struct SessionSafetyTests {
    @MainActor static func main() async {
        let vm = Copilot()
        precondition(!vm.listening && !vm.recording && !vm.consent && !vm.busy)
        await vm.start()
        await vm.startMicrophone()
        vm.chooseNativeWindow()
        precondition(!vm.listening && !vm.recording && !vm.busy)
        vm.transcriptionOnly = true
        vm.transcript = "What is our top release priority for next week?"
        await vm.suggest()
        await vm.startOllama()
        await vm.screenshot()
        vm.startClip()
        precondition(vm.suggestion.isEmpty && !vm.thinking && !vm.recording && vm.clipStatus.isEmpty)
        vm.consent = true
        await vm.stop()
        precondition(!vm.consent && !vm.busy && !vm.listening && !vm.recording)
        precondition(vm.status.hasPrefix("Stopped"))
        print("Session safety: launch idle, no-consent guard, transcription-only guard, and stop reset passed.")
    }
}
