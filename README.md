# Swipangan

A local-first SwiftUI meeting copilot for Apple silicon Macs. It provides consent-based on-device speech transcription, suggested responses using a local Ollama model, presenter notes, and manually triggered screenshots and meeting clips.

## Requirements

- macOS 15 or later on Apple silicon
- Xcode or current Command Line Tools for development
- Ollama for AI suggestions; a locally installed model such as `qwen3:8b`
- macOS Screen & System Audio Recording and Speech Recognition permissions for capture

## Build

Run `./build.sh` from this repository on a Mac. It creates an ad-hoc signed development app and DMG in a new timestamped build directory. The original orange eye icon is rendered locally from the Swift drawing source. No Apple Developer account or external AI API is required; a distributed product would need proper signing and notarization.

## Privacy and usage

- Obtain participant permission before any transcription, screenshot or clip.
- Preferred source selection: after obtaining participant permission, use Choose window in macOS & listen. This uses the system single-window chooser for per-session authorization and leaves system capture indicators visible. Legacy listing is a fallback. Audio may include other tabs or windows of the chosen app; close unrelated playback before selection.
- Install to Applications and eject the DMG before granting permission. The first-run screen authorization check uses Core Graphics preflight; only the explicit Grant permission button asks. The app displays buffer arrival and speech updates separately. No test captures are sent to a network service.
- Nothing is captured automatically on launch. Choose the meeting window and start explicitly; stop when finished.
- Capture operates on the selected app/window; audio may include other playback from that application.
- Speech recognition is requested on-device; response suggestions go only to localhost Ollama.
- Clips and screenshots are saved in `~/Documents/Swipangan Captures`.
- Private Overlay opens a separate compact floating panel, sharing the same notes, live session and suggestions as the main dashboard. After consent and source selection, opening it starts listening and local AI. Closing the panel does not stop the session; use Stop.
- Floating presenter notes are not guaranteed hidden during full-display sharing. Share only the intended window or a separate display and verify the participant view.
- The repo excludes captured content, model binaries, build products and credentials.

## Validation

Use Transcription-only test to disable automatic/manual AI and saved clips or screenshots while assessing the speech pipeline. Stop cancels pending suggestions and stops only an AI service owned by Swipangan. See [the test checklist](VALIDATION.md) for the consented synthetic audio run.

## Verification

The initial development build passed an idle launch smoke test, the installer mounted and its executable and icon were verified, and a synthetic question produced a response using Qwen3 8B on localhost. Real-system audio transcription, recording and screenshot functionality still require a consented interactive test. See USER-GUIDE.txt for setup.

## Reliability candidate (0.2.5)

Native picker consent, canceled-start generation checks, explicit standalone synthetic speech test, and more responsive debounced local suggestions. Both no-capture test suites are executed by build.sh. The speech test is opt-in and uses a bundled locally synthesized audio file; it does not test ScreenCaptureKit or request screen access. No hiding, monitoring evasion, or silent recording. Real consented meeting capture still requires validation.

## Meeting workspace (0.3.0 candidate)

Prepare agendas and review ended meetings with a brief, selected TXT/text PDF documents (five maximum), and transcript text. Choose a summary, decisions/actions, follow-up draft, or question and explicitly approve local processing; requests use the local qwen3:8b model on localhost Ollama with redirects rejected. Longer transcripts use the most recent 18,000 characters; reference documents are limited to 6,000 characters each. Copy or edit the result. Save only when requested, then search, reopen, or delete records in the local history. Document text is not retained in saved records. Workspace generation is unavailable during capture. No monitoring evasion, hidden recording, automated typing, or automatic email sending. The build runs a storage and bounded-prompt test suite; interactive consented audio still needs validation.

## Live transcript candidate (0.3.1)

Explicit single-source app audio or microphone-only room transcription with visible permission and activity indicators. Stream samples are copied to PCM and converted to the recognizer-native format, with separate silence, delivery and conversion diagnostics. The bundled synthetic check feeds buffered PCM into the same speech pipeline. The transcript remains visible as words arrive; use Save transcript after Stop to choose a text-file destination. No simultaneous microphone and app mix or speaker diarization yet. No capture activates automatically from the overlay. Real app-audio and microphone validation must still be performed with consent.
