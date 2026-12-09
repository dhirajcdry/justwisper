# justwisper 0.3.0 — early public beta

Local voice dictation for macOS. Hold Right Option, speak, and release to insert your words.

## New

- **Pick your key:** Right Option (default), Right Command, Right Control, or fn.
- **Keep going hands-free:** press Space while holding the key, then tap the key to finish. Double-tap still works.
- **Menu bar app:** no Dock icon, a smaller menu bar icon, and no window at launch once set up. Use the menu bar icon to open it.
- **Easier first run:** a practice dictation with model progress, and an Open at login switch (on by default).
- **Clearer settings:** style options appear only when AI rewrite is on.

## Fixed

- A partly downloaded speech model now repairs itself instead of failing to load.
- The docs now say that text is inserted through the clipboard and ⌘V.

## Install

Requires an Apple Silicon Mac with macOS 14 or newer.

1. Download `justwisper-0.3.0.dmg` and drag the app into Applications.
2. Open the app. This community build is ad-hoc signed and not notarized. If blocked, use System Settings → Privacy & Security → Open Anyway after trying to open it. [Apple's instructions](https://support.apple.com/en-us/102445).
3. Grant Microphone and Accessibility. Allow the first model download to finish.
4. Focus a text field, hold **Right ⌥**, speak, and release.

**Updating from 0.2.0:** macOS may keep the old permission entry without honoring it. If dictation or pasting stops working, remove justwisper under System Settings → Privacy & Security → Accessibility, add it again, and reopen the app.

To check the download, place the DMG and `SHA256SUMS` in the same folder and run `shasum -a 256 -c SHA256SUMS` there.

## Known limits

This is an early public beta. Fresh installs, permission recovery, the alternative keys, and behavior across apps need wider testing. Please include your Mac, macOS version, model, and steps to reproduce in bug reports, and remove personal transcript text from logs.
