# justwisper 0.4.0 — early public beta

Local voice dictation for macOS. Hold Right Option, speak, and release to insert your words.

## What changed

- **New permission: Input Monitoring.** The app now uses it to see the dictation key while another app is in front. macOS will ask once; after granting it, quit and reopen the app if the key doesn't respond. Accessibility is still used to paste.
- **Space still keeps you dictating.** Holding the key and pressing Space now works the same way with or without Accessibility for the key itself.
- **A new name inside.** The app's folder in Application Support is now `justwisper` instead of `Wispr`. Your history, dictionary and downloaded models are moved over the first time you open this version. Developer environment variables are now `JUSTWISPER_*`.
- **Ready for the Mac App Store.** A sandboxed build is being prepared, with a privacy manifest, a privacy page at justwisper.app/privacy.html, and a larger app icon.
- Clearer docs for the permissions the app needs.

## Install

Requires an Apple Silicon Mac with macOS 14 or newer.

1. Download `justwisper-0.4.0.dmg` and drag the app into Applications.
2. Open the app. This community build is ad-hoc signed and not notarized. If blocked, use System Settings → Privacy & Security → Open Anyway after trying to open it. [Apple's instructions](https://support.apple.com/en-us/102445).
3. Grant Microphone, Input Monitoring and Accessibility. Allow the first model download to finish.
4. Focus a text field, hold **Right ⌥**, speak, and release.

**Updating from 0.3.0:** macOS may keep the old permission entries without honoring them because the app is re-signed. If dictation or pasting stops working, remove justwisper under System Settings → Privacy & Security → Accessibility and Input Monitoring, add it again, and reopen the app.

To check the download, place the DMG and `SHA256SUMS` in the same folder and run `shasum -a 256 -c SHA256SUMS` there.

## Known limits

This is an early public beta. Fresh installs, permission recovery, the alternative keys, and behavior across apps need wider testing. Please include your Mac, macOS version, model, and steps to reproduce in bug reports, and remove personal transcript text from logs.
