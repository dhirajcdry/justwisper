# Changelog

## 0.4.0 — 2026-12-09

- Add a Mac App Store build (`AppStore/`), with a sandbox, privacy manifest and a new 1024-pixel icon size.
- Watch the dictation key with Input Monitoring, and check the paste permission without the Accessibility prompt. **Existing users are asked for Input Monitoring once.**
- Catch Space (hold + Space) with a hotkey that exists only while the key is held.
- Rename the app's internals from Wispr to justwisper. An existing `Application Support/Wispr` folder is moved to `justwisper` on first launch. Environment variables are now `JUSTWISPER_*`.
- Add a privacy page at `/privacy.html`.

## 0.3.0 — 2026-12-08

- Choose the dictation key: Right Option (default), Right Command, Right Control, or fn.
- Press Space while holding the key to keep dictating, with a tip on the floating bar.
- Run from the menu bar with a smaller icon and no Dock icon; after setup, launch without opening the window.
- Practice dictation at the end of onboarding, with model progress, and an Open at login switch (on by default).
- Add "Finish setup…" to the menu when a permission is missing; show style settings only when AI rewrite is on.
- Repair a partly downloaded model instead of failing to load it.
- Correct the docs: text is inserted through the clipboard and ⌘V.

## 0.2.0 — 2026-09-30

### Reliability

- Interpret Right Option using the right-hand modifier bit and physical event timestamps.
- Cover double-tap, hold, duplicate events, delayed timers, and reset/stop behavior with regression tests.
- Move microphone configuration off the main thread; surface startup and runtime capture errors.
- Keep stale capture callbacks out of later takes.
- Serialize shared WhisperKit pipeline work across asynchronous calls.

- Preserve rich clipboard contents and newer user copies during paste fallback.
- Capture the destination when recording stops and distinguish confirmed insertion from an unverified paste request.
- Stop intentionally writing complete transcripts to diagnostics.

### Startup and performance

- Load complete cached models directly instead of entering the download lookup on every launch.
- Store tokenizer files under Application Support rather than the default Documents cache.
- Persist the selected model and log its load time.
- Skip the extra prewarming pass for cached Tiny, Base, and Small models.
- Bound live preview work to recent audio, with cheaper preview decoding; preserve full-take final transcription.

- Default to Small and retain the user’s selected model across launches.
- Render History rows lazily so opening the page does not lay out every transcript.
- Cache history word counts and avoid redraws for unchanged microphone permissions.
- Limit UI metering to about 17 updates per second without reducing recorded audio.
- Keep focus tracking and overlay dismissal on the main actor.

### Local installation

- Install builds into `/Applications/justwisper.app`, replacing the prior version after signing succeeds.
- Reuse a stable local signing identity with automatic keychain unlock; refuse ad-hoc signing for installed builds so updates retain permissions.
- Clean up temporary app bundles after builds and release packaging.

### Project and presentation

- New screenshot-led README and responsive static landing page.
- Actual SwiftUI screenshots with isolated fictional fixtures; an illustrated shortcut walkthrough.
- Privacy, troubleshooting, release, contribution, and asset-generation documentation.
- CI, issue forms, a PR template, and manual Pages deployment workflow.
- Bundled font attribution and license files.

## 0.1 — 2026-07-04

Initial packaged release with local dictation, Right Option gestures, transcript history, custom vocabulary, snippets, and four floating overlay styles.
