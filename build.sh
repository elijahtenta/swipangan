#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
OUT="$PWD/build/$(date +%Y%m%d-%H%M%S)"
APP="$OUT/Swipangan.app"
ICON="$OUT/Swipangan.iconset"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$ICON"
cp Info.plist "$APP/Contents/Info.plist"
/usr/bin/swift CreateIcon.swift "$OUT/Swipangan-Icon.png"
for size in 16 32 128 256 512; do
  /usr/bin/sips -z "$size" "$size" "$OUT/Swipangan-Icon.png" --out "$ICON/icon_${size}x${size}.png" >/dev/null
  /usr/bin/sips -z "$((size*2))" "$((size*2))" "$OUT/Swipangan-Icon.png" --out "$ICON/icon_${size}x${size}@2x.png" >/dev/null
done
/usr/bin/iconutil -c icns "$ICON" -o "$APP/Contents/Resources/Swipangan.icns"
/usr/bin/swiftc -swift-version 5 -parse-as-library -target arm64-apple-macos15.0 Swipangan.swift AudioInput.swift SuggestionCadence.swift MeetingWorkspaceCore.swift MeetingWorkspace.swift -o "$APP/Contents/MacOS/Swipangan" -framework SwiftUI -framework AppKit -framework ScreenCaptureKit -framework Speech -framework AVFoundation -framework PDFKit -framework Vision
if [[ -n "${SPEECH_TEST_SAMPLE:-}" ]]; then
  cp "$SPEECH_TEST_SAMPLE" "$APP/Contents/Resources/SpeechTest.aiff"
else
  /usr/bin/say -v Samantha -o "$APP/Contents/Resources/SpeechTest.aiff" "This is an offline speech test. What is our top release priority for next week?"
fi
/usr/bin/swiftc SuggestionCadence.swift SuggestionCadenceTests.swift -o "$OUT/suggestion-tests"
"$OUT/suggestion-tests"
/usr/bin/swiftc -swift-version 5 -parse-as-library -D SWIPANGAN_TEST -target arm64-apple-macos15.0 Swipangan.swift AudioInput.swift SuggestionCadence.swift MeetingWorkspaceCore.swift MeetingWorkspace.swift SessionSafetyTests.swift -o "$OUT/session-safety-tests" -framework SwiftUI -framework AppKit -framework ScreenCaptureKit -framework Speech -framework AVFoundation -framework PDFKit -framework Vision
"$OUT/session-safety-tests"
/usr/bin/swiftc MeetingWorkspaceCore.swift MeetingWorkspaceTests.swift -o "$OUT/workspace-tests"
"$OUT/workspace-tests"
/usr/bin/swiftc AudioInput.swift AudioInputTests.swift -o "$OUT/audio-input-tests"
"$OUT/audio-input-tests"
/usr/bin/codesign --force --sign - "$APP"
/usr/bin/codesign --verify --deep --strict "$APP"
mkdir "$OUT/installer"
ditto "$APP" "$OUT/installer/Swipangan.app"
cp USER-GUIDE.txt "$OUT/installer/READ-ME.txt"
ln -s /Applications "$OUT/installer/Applications"
/usr/bin/hdiutil create -volname "Swipangan" -srcfolder "$OUT/installer" -format UDZO "$OUT/Swipangan.dmg"
echo "Built: $OUT/Swipangan.dmg"
