# Contributing to justwisper

Thanks for helping make a small Mac tool better. Improvements to the everyday recording → transcription → insertion loop are especially useful.

## Build and run

To build, use an Apple Silicon Mac with **Swift 6.2+ / Xcode 26+** and a macOS version supported by that Xcode. The built app targets macOS 14+. The committed dependency lockfile is required; CI selects Xcode 26.2 explicitly. The first speech-model setup needs internet; cached models run locally.

```bash
git clone https://github.com/dhirajcdry/justwisper.git
cd justwisper
./setup-signing.sh  # once per Mac
./build.sh
open /Applications/justwisper.app
```

`./build.sh` installs directly to `/Applications/justwisper.app` using the stable `justwisper Local` identity created by `./setup-signing.sh`. Its generated password is kept in ignored, owner-only `.signing/` storage for automatic unlock. Keep that file and the dedicated keychain; do not recreate the identity for each build. Changing from an earlier signing identity requires one new permission grant. Installed builds refuse ad-hoc signing. This local identity is not Apple Developer ID signing or notarization.

For diagnostic output, quit any running copy and launch the executable directly:

```bash
/Applications/justwisper.app/Contents/MacOS/justwisper
```

Older builds logged dictated text. Current builds log word counts/timings, but diagnostic errors can still include identifying context. Use non-sensitive examples and redact anything private before sharing output.

## Validation

```bash
swift test
swift build -c release
./scripts/smoke-dictation.sh # optional: local synthetic speech + cached Small model; needs FFmpeg
```

The default suite covers hotkey gestures, model-cache selection, and preview decoding settings. The hardware/model and screenshot tests are opt-in:

```bash
# Requires an already downloaded Small model. Uses synthetic silence, no microphone.
# Tokenizer files may download once if the new app-managed cache is empty.
JUSTWISPER_MODEL_SMOKE=1 swift test --filter EngineSmokeTests

# Render real SwiftUI views with fictional fixtures, isolated from your history.
JUSTWISPER_SCREENSHOT_DIR="$PWD/site/assets/screenshots" swift test --filter ScreenshotTests

# Check documentation and local site asset paths.
python3 scripts/check-site.py
```

For recording changes, also exercise a real hold-to-talk and hands-free take, Esc/Undo, and insertion into a normal text field. Automated synthetic events don't prove every physical keyboard, permission state, and microphone works.

## Where to look

| Area | Entry points |
| --- | --- |
| App lifecycle and state | `App.swift`, `AppModel.swift` |
| Right Option gestures | `HotkeyMonitor.swift` |
| Microphone/session queues | `AudioRecorder.swift` |
| Local speech pipeline | `WhisperEngine.swift`, `TranscriptionEngine.swift` |
| Cache discovery and preview options | `ModelCache.swift`, `TranscriptionTuning.swift` |
| Text insertion | `TextInjector.swift`, `FocusTracker.swift` |
| Cleanup and formatting | `TextFormatter.swift`, `TranscriptCleaner.swift`, `FormatMode.swift` |
| Floating bar | `FlowBar.swift`, `FlowBarStyle.swift`, `OverlayController.swift` |
| Visual system | `Theme.swift`, `Components.swift` |
| Local persistence | `Store.swift` |
| Static website | `site/index.html`, `site/style.css`, `site/app.js` |

Use the existing `Palette` and `F` typography helpers for native UI changes. Preserve the app's warm paper, dark ink, and orange accent. For screenshots and the website, see [asset generation](docs/ASSETS.md).

## Useful contributions

- Reproducible reliability reports with Mac, macOS, microphone, and target-app details.
- Tests for gesture or state transitions that previously broke.
- Accessibility and keyboard-navigation improvements.
- Language/model testing with non-sensitive examples.
- Clearer setup instructions when a real user gets stuck.

## Submit a change

1. Fork the repository and create a focused branch.
2. Describe the user-visible problem and the resulting behavior.
3. Run relevant tests and the release build. Add regression coverage for a behavioral fix.
4. Include screenshots or a short recording for UI changes. Use fictional content.
5. Open a pull request with the checks you actually ran and any remaining limitations.

Keep signing keys, credentials, personal history, and generated build products out of commits. Don't change unrelated settings or reformat the whole project for a small fix. Be kind and constructive in reviews.

For release packaging and deployment, see [Releasing](docs/RELEASING.md). For vulnerability reports, see [Security](SECURITY.md).
