# Mac App Store

The store build is a sandboxed copy of the same app, built from `AppStore/justwisper.xcodeproj`. The GitHub download keeps using `build.sh` and `package.sh`.

| | GitHub download | Mac App Store |
| --- | --- | --- |
| Bundle ID | `com.justwisper.app` | `com.justwisper.mac` |
| Built with | `package.sh` | `AppStore/justwisper.xcodeproj` |
| Signing | Ad-hoc | Apple Distribution, managed by Xcode |
| Sandbox | No | Yes (`Resources/AppStore.entitlements`) |
| Version | `Resources/Info.plist` | `MARKETING_VERSION` in the Xcode project |

The two builds have separate data and permissions, so installing one never affects the other. Keep the versions in step by hand when you release.

## Before the first submission

1. In [App Store Connect](https://appstoreconnect.apple.com), create the app record with the bundle ID `com.justwisper.mac`. The bundle ID cannot be changed afterwards. If you want a different one, change `PRODUCT_BUNDLE_IDENTIFIER` in the Xcode project first.
2. Open `AppStore/justwisper.xcodeproj` in Xcode and choose your team under **Signing & Capabilities**. Leave "Automatically manage signing" on. Don't commit the team ID.
3. Fill in the listing (see below). The privacy policy URL is `https://justwisper.app/privacy.html`; the support URL can be `https://github.com/dhirajcdry/justwisper/blob/main/SUPPORT.md`.
4. Add the review notes below.

## Build and upload

1. Choose the `justwisper` scheme and **My Mac** as the destination.
2. **Product → Archive**.
3. In the Organizer, choose **Distribute App → App Store Connect → Upload**. Xcode creates the signing certificates and provisioning profile it needs.
4. When the build finishes processing in App Store Connect, add it to a TestFlight group and try it on a real Mac before submitting for review.

For each later upload, raise `CURRENT_PROJECT_VERSION` (the build number) by one.

## Review notes

Paste this into the "Notes" field of the review submission:

> justwisper is a menu bar app for voice dictation. It has no Dock icon; open it from the menu bar icon.
>
> Hold Right Option, speak, and release to insert the words into the app you are using. On first launch the app asks for three permissions:
> - Microphone, to hear the user.
> - Input Monitoring, to see the dictation key while another app is in front. It only watches that key, Space while it is held, and Esc.
> - Accessibility (listed by macOS as the permission to send key presses), to paste the transcribed text into the app the user is typing in. The app does not read other apps' content.
>
> On first launch the app downloads a speech model (about 480 MB for the default "Small"; choose "Tiny" in Settings → Model for about 75 MB). This needs an internet connection once. After that, all transcription happens on the device and nothing is uploaded. The download is data only; the app does not download or run any code.
>
> To test: open TextEdit, click into a document, hold Right Option, say a sentence, and release. The text appears in the document. The app collects no data and has no account.

## Listing text

**Name:** justwisper
**Subtitle** (30 characters): Voice dictation on your Mac
**Promotional text:** Hold a key, say what's on your mind, and let go. Your words are typed into whatever you were already using, and your voice never leaves your Mac.
**Keywords** (100 characters): dictation,voice,speech to text,transcribe,typing,offline,private,whisper,hands-free
**Category:** Productivity

**Description:**

> Just say it.
>
> justwisper turns your voice into text in any app. Hold a key, speak, and let go. Your words are typed where your cursor is.
>
> • Private by design. Speech recognition runs on your Mac. Your voice is never uploaded, and there is no account.
> • Works everywhere. Notes, Mail, your browser, your editor: if you can type there, you can dictate there.
> • Hands-free when you want it. Hold the key and press Space, or double-tap, to keep talking without holding anything.
> • Your own words. Teach it names and jargon, and save snippets you can expand by voice.
> • Clean text. Fillers and stutters are removed, and voice commands like "new line" work.
> • Your choice of key and look. Pick Right Option, Right Command, Right Control or fn, and one of four floating bar styles.
> • Quiet. It lives in the menu bar with no Dock icon.
>
> The first launch downloads a speech model once. After that it works offline. Apple silicon Macs, macOS 14 or later.

## App Privacy answers

- **Data collection:** none. Choose "No, we do not collect data from this app".
- **Tracking:** none.
- Privacy manifest: `Resources/PrivacyInfo.xcprivacy` declares the two system APIs the app uses (user defaults and system uptime).

Other questions: no content rights issues (the speech model and fonts are openly licensed; see `THIRD_PARTY_NOTICES.md`), encryption is exempt (HTTPS only; already declared in the app), age rating 4+, price free.

## Screenshots

The store takes 1 to 10 Mac screenshots at 1280×800, 1440×900, 2560×1600 or 2880×1800. Regenerate them with fictional content:

```bash
JUSTWISPER_STORE_SHOTS="$PWD/dist/store-screenshots" swift test --filter ScreenshotTests/testRenderStoreScreenshots
```

## If a review is rejected

The most likely questions are about the Accessibility permission and the automatic paste. The app needs it only to send ⌘V to the app the user is typing in. If review will not accept that, the fallback is to copy the text to the clipboard and show "Press ⌘V to paste", which needs no permission.
