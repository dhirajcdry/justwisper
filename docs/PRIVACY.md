# Privacy and local storage

This describes the current implementation, not a guarantee about other applications or services on your Mac.

## Audio and transcription

Microphone audio is collected while recording, converted to 16 kHz mono samples, and held in memory. WhisperKit runs speech recognition locally through Core ML. The app does not intentionally write captured microphone audio to a recording file. A cancelled take can be held briefly in memory for Undo.

Live previews use a recent audio window to limit repeated inference work. Final transcription uses the complete captured take. Optional AI polish uses Apple's on-device Foundation Models when available; it is off by default.

## Network use

The first setup of a speech model downloads model files from the upstream WhisperKit model repository and tokenizer files from Hugging Face. Choosing another uncached model needs another download. Those requests expose ordinary network metadata to the hosting services. Audio is not uploaded by the dictation pipeline.

Cached models and tokenizer files are reused. After setup, speech recognition can run offline. The app has no account system, app analytics, or telemetry endpoint. External links opened from help/documentation use your browser.

## What stays on disk

Files under `~/Library/Application Support/justwisper/` include:

| File or folder | Contents |
| --- | --- |
| `history.json` | Completed transcripts, date, duration, latency, and destination app name; persisted history is capped at 5,000 entries |
| `dictionary.json` | Your spoken-to-written vocabulary mappings |
| `snippets.json` | Spoken triggers and their saved expansions |
| `appstyles.json` | Per-app formatting preferences |
| `Models/` | Downloaded speech models and the app-managed `Tokenizers/` cache |

Other preferences use macOS UserDefaults for `com.justwisper.app`. Core ML and dependency libraries may keep additional system-managed caches. An older version may have downloaded tokenizers under `~/Documents/huggingface/`; current builds use the app's Application Support folder.

History is ordinary local JSON, not app-level encrypted storage. Its protection depends on your macOS account, disk security, and backups. **Insights → Erase History** removes the app's persisted history; it does not erase text already inserted into other apps, system logs, clipboard-manager history, or backups. Quit before manually removing other local data.

## Permissions and insertion

- **Microphone:** captures audio for a dictation.
- **Input Monitoring:** lets the app see the dictation key while another app is in front. It only acts on that key, on Space while it is held, and on Esc. Other keystrokes are not recorded.
- **Accessibility:** lets the app send the paste shortcut that inserts text into another app. macOS lists the permission to send key presses under this name.

The app tracks the most recently active external app to choose an insertion target. Every insertion, including reinserting from History, temporarily puts the transcript on the system clipboard and posts a ⌘V paste shortcut. Accessibility permission lets the app post that shortcut; it does not write into the destination's text fields directly.

The app snapshots readable clipboard items and their formats before replacing them. Shortly after the transcript is read from the clipboard, it restores them, unless something else has been copied in the meantime. If nothing reads the transcript within about two seconds, it is left on the clipboard so you can paste it yourself, and your previous clipboard contents are not restored. If the app cannot safely snapshot the clipboard, insertion fails without replacing it. Clipboard managers and other software that reads the clipboard may see or retain the transcript.

Once text is inserted, the destination app's storage, sync, and privacy behavior apply.

## Logs and reports

Current builds intentionally log word counts and timings rather than transcript text. Earlier builds logged completed transcripts. Errors, model names, and destination app names can still appear in diagnostics. Its in-app log is bounded, but macOS may also retain diagnostic output. Review and redact logs or screenshots before attaching them to a public issue.

Repository screenshots use fictional fixtures in an isolated preview model. They never read the author's dictation history. See [asset generation](ASSETS.md).
