import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers
@main struct SessionSafetyTests {
    @MainActor static func main() async {
        let vm = Copilot()
        precondition(!vm.listening && !vm.recording && !vm.consent && !vm.busy)
        precondition(!vm.canScreenshot && !vm.canRecordClip)
        vm.consent = true
        precondition(vm.canScreenshot && vm.canRecordClip)
        vm.transcriptionOnly = true
        precondition(!vm.canScreenshot && !vm.canRecordClip)
        vm.transcriptionOnly = false
        vm.consent = false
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
        // Synthetic text image: no screen, microphone or user content is captured.
        guard let context = CGContext(data: nil, width: 1000, height: 220, bitsPerComponent: 8, bytesPerRow: 4000, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { fatalError("Could not create synthetic OCR fixture") }
        context.setFillColor(CGColor(gray: 1, alpha: 1)); context.fill(CGRect(x: 0, y: 0, width: 1000, height: 220))
        let attributes: [NSAttributedString.Key: Any] = [NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName("Helvetica" as CFString, 46, nil), NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 0, alpha: 1)]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: "Release priority next week", attributes: attributes))
        context.textPosition = CGPoint(x: 55, y: 95); CTLineDraw(line, context)
        guard let image = context.makeImage() else { fatalError("No synthetic bitmap") }
        let png = NSMutableData()
        guard let writer = CGImageDestinationCreateWithData(png, UTType.png.identifier as CFString, 1, nil) else { fatalError("No image encoder") }
        CGImageDestinationAddImage(writer, image, nil)
        guard CGImageDestinationFinalize(writer) else { fatalError("Fixture encoding failed") }
        let words = try! ScreenshotOCR.extract(png as Data)
        precondition(words.localizedCaseInsensitiveContains("Release priority next week"), "Unexpected OCR: \(words)")
        print("Session safety: idle, explicit consent, transcription-only guards, stop reset; synthetic screenshot OCR passed.")
    }
}
