# Native picker validation (not yet completed on device)

Use only the installed candidate and the existing synthetic QuickTime clip; no real meeting, screenshots, or clip recording. Open QuickTime and stop any other QuickTime playback. Confirm no unrelated audio is playing in that app. Keep system volume unchanged.

0. With no meeting active, click Test speech recognition. Approve the Speech Recognition permission if needed. A PASS with release/priority/next week confirms on-device file transcription only. Cancel must not start audio capture.

1. Open the versioned app from Applications, not a mounted installer. Confirm nothing is listening. Enable **Transcription-only test** (no AI, screenshots, or clips); confirm consent covers only this synthetic test.
2. Open **Choose window in macOS & listen**, then cancel once. Expect idle/canceled status and no system sharing indicator or speech updates. No audio may be captured.
3. Repeat, select only the synthetic QuickTime window through the visible macOS picker, and personally grant Speech Recognition permission if prompted. If the stream cannot start, record the status verbatim; do not retry other sources or grant broad permissions automatically.
4. Play the existing synthetic clip. Expect a transition from waiting to receiving buffers, then nonzero speech updates with intelligible words that reflect the clip's release-priority question. Audio buffers alone do not establish that transcription worked.
5. While the clip is playing, press Stop. Confirm the system sharing indicator ends, status says stopped, and no new transcript or updates arrive for ten seconds. If macOS reports a stop error, quit and verify the indicator ends. Do not claim a pass from the UI status alone.
6. Repeat the start/stop test twice. Separate from audio validation, test suggestions with synthetic text only if requested. Confirm no local AI service started during transcription-only mode; if testing local AI later, Stop should end only the process started by Swipangan, not a separate preexisting service.
7. Record the exact build, device and outcome for steps 1–6. Do not distribute until this passes and the app has appropriate distribution signing and notarization.

Reference: Apple ScreenCaptureKit session at https://developer.apple.com/videos/play/wwdc2022/10155/ explains app-wide audio scope even with a single-window visual filter.

### 0.3.2 responsiveness and appearance candidate
- Partial speech text remains independent of streamed local replies. Automatic reply cadence is sampled twice per second and requests after roughly one second of stable eligible text or three seconds of continuous updates; one request at a time.
- Short reply, reduced recent context, 45-second live model cache, automatic local AI startup; advanced controls are collapsed. No new model downloads or cloud AI.
- Stop detaches audio immediately and allows up to two seconds for accepted speech to finalize; timeout/error leaves a partial-transcript notice. New sessions preserve prior text with a clear separator while suggestions use current-session text.
- Glass-style cards, restrained amber accent, persistent system/light/dark appearance, overlay recent transcript preview.
- Build and four automated suites passed. Actual capture/latency and visual appearance in both themes are not yet verified; use a consented sample session before considering this reliable.

### 0.3.3 layout refinement
The installed 0.3.2 dashboard was visually checked. The transcript and reply
panels were too short at the default window size. This revision prioritizes
their height, consolidates the controls, and collapses notes and test tools.
All four automated suites pass. Live speech latency remains unverified.

### 0.3.4 direct window capture candidate
- Screenshot + ask offers a native single-window selection when no permitted
  window is active. It saves one PNG locally and reads visible text via Vision;
  the local text model streams a separate Screen response. No external API.
- Record clip offers a native single-window selection for a visible video-only
  clip when idle; existing meeting audio sessions can record a clip and continue
  speech suggestions. A user-initiated screenshot can read the selected clip
  window. No hidden capture, evasion, background screen analysis or full video
  inference is implemented.
- Consent, transcription-only, stop and synthetic text OCR tests passed; all
  four build suites passed. The standalone headless test fixture uses a
  generated bitmap containing only test words; it captures no real screen.
- Actual OS picker, live speech, screenshot, clip playback and model response
  on the selected source remain to be validated with participant permission.

### 0.3.5 reply latency
- On the development Mac the bundled speech sample returned PASS. Two isolated
  Qwen3:8b synthetic chat requests: cold first content 12.35s, complete 13.22s;
  cached first content 0.19s, complete 1.04s.
- Validated empty-prompt preload: HTTP 200, 11.19s; subsequent first content
  0.40s, complete 1.18s. Temporary local test services stopped when done.
  These are synthetic model timings, not guaranteed speech-to-response latency.
- Authorized listening now prepares the installed model while transcription
  continues, with a two-minute model cache and visible reply timing. Launch
  does not preload, transcription-only mode does not start AI, and Stop
  cancels preparation and stops only an app-owned local service.
- All four automated suites passed. No actual meeting, user screen or mic
  content was captured or used in the benchmark. Live-source tests pending.

### 0.3.6 screenshot reply reliability candidate
- In the 0.3.5 source, screenshot OCR fell back after 10 seconds of waiting
  while model prewarm took 11.19 seconds in a synthetic benchmark. This was
  a code finding, not a reproduced interactive failure.
- Extend the bounded wait to 40 seconds, display waiting state, keep
  recognized text in memory for an explicit Retry screen response action,
  and clear pending text on Stop. No second screenshot or new permission
  is required for the retry, and no background capture is added.
- Regression tests cover measured cold load, ready, timeout and cancellation;
  all four automated suites passed. Candidate DMG built, not installed.
- Test a harmless fake document during cold and warm sessions and verify
  that Stop cancels pending work. MP4 recording does not analyze the video;
  the separate speech path and user-initiated screenshot OCR are distinct.
