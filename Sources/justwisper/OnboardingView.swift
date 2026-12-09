import SwiftUI

/// First-run flow: walk through the three permissions + model download so the app
/// is fully ready before the user's first dictation.
struct OnboardingView: View {
    @ObservedObject var model: AppModel
    @Environment(\.colorScheme) private var scheme
    /// On by default; nothing is registered until onboarding is finished.
    @State private var openAtLogin = true
    /// Second page: one practice dictation before the app itself.
    @State private var trying = false

    private var ready: Bool { model.permissionsGranted && model.modelReady }

    var body: some View {
        let c = Palette.current(scheme)
        Group {
            if trying { tryPage(c) } else { setupPage(c) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(c.paper)
    }

    private func setupPage(_ c: Palette) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 40)
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 10) {
                    Eyebrow(text: "PRIVATE · ON-DEVICE", color: c.sig)
                    Text("Welcome to justwisper.")
                        .font(F.extrabold(40)).tracking(-1.4).foregroundStyle(c.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Hold \(model.triggerKey.name) and speak — your words are transcribed and polished entirely on this Mac, then dropped into whatever you're typing in. Nothing leaves the device.")
                        .font(F.regular(16)).foregroundStyle(c.ink2)
                        .frame(maxWidth: 480, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(spacing: 0) {
                    step(index: "01", title: "Microphone",
                         subtitle: "So justwisper can hear you.",
                         done: model.micGranted, c: c) { model.requestMicrophone() }
                    EditorUI.divider(c)
                    step(index: "02", title: "Accessibility",
                         subtitle: "So it can paste into any app · reopen after granting.",
                         done: model.accessibilityGranted, c: c) { model.refreshAccessibility(prompt: true) }
                    EditorUI.divider(c)
                    step(index: "03", title: "Input Monitoring",
                         subtitle: "So the dictation key works in any app.",
                         done: model.inputMonitoringGranted, c: c) { model.requestInputMonitoring() }
                    EditorUI.divider(c)
                    modelStep(c)
                    EditorUI.divider(c)
                    aiStep(c)
                }
                .padding(.horizontal, 18)
                .background(RoundedRectangle(cornerRadius: 10).fill(c.panel)
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(c.line)))

                HStack(spacing: 16) {
                    // On the vermillion CTA use white; on the neutral ink
                    // button use paper — otherwise it's white-on-cream in dark.
                    primaryButton(ready ? "Try it" : "Continue anyway",
                                  fill: ready ? c.sig : c.ink, text: ready ? .white : c.paper) {
                        trying = true
                    }

                    if ready {
                        Text("You're all set.")
                            .font(F.mono(12)).tracking(0.6).foregroundStyle(c.ink3)
                    }

                    Spacer()
                    Toggle(isOn: $openAtLogin) {
                        Text("Open at login").font(F.semibold(14)).foregroundStyle(c.ink)
                    }
                    .toggleStyle(.switch).tint(c.sig)
                }
            }
            .frame(maxWidth: 560, alignment: .leading)
            .padding(.horizontal, 40)
            Spacer(minLength: 40)
        }
    }

    private func tryPage(_ c: Palette) -> some View {
        let words = model.isRecording ? model.partialText : model.transcript
        var failed = false
        if case .error = model.state { failed = true }
        let hint = failed ? "The speech model didn't load. Retry from the menu bar icon."
            : !model.modelReady ? model.statusText
            : model.isRecording ? "Listening…"
            : model.isBusy ? "Transcribing…"
            : "Your words will appear here."
        return VStack(alignment: .leading, spacing: 20) {
            Eyebrow(text: "ONE PRACTICE RUN", color: c.sig)
            Text("Try it.").font(F.extrabold(44)).tracking(-1.6).foregroundStyle(c.ink)
            Text("Hold \(model.triggerKey.name), say a sentence, then let go.")
                .font(F.regular(16)).foregroundStyle(c.ink2)
            ScrollView {
                Text(words.isEmpty ? hint : words)
                    .font(F.regular(18)).foregroundStyle(words.isEmpty ? c.ink3 : c.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
            }
            .frame(height: 160)
            .background(RoundedRectangle(cornerRadius: 10).fill(c.panel)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(c.line)))
            // A percentage while downloading; loading from disk reports none,
            // so the bar just keeps moving. Hidden (not removed) once ready.
            ProgressView(value: model.downloadProgress)
                .progressViewStyle(.linear).tint(c.sig)
                .opacity(model.modelReady || failed ? 0 : 1)
            primaryButton("Start dictating", fill: c.sig, text: .white) {
                if openAtLogin { model.setLaunchAtLogin(true) }
                model.finishOnboarding()
            }
        }
        .frame(maxWidth: 560, alignment: .leading)
        .padding(.horizontal, 40)
        // Stay in front for the practice run, below the flow bar.
        .onAppear {
            model.isTrying = true
            MainWindow.window?.level = .floating
            MainWindow.show()
        }
        .onDisappear {
            model.isTrying = false
            MainWindow.window?.level = .normal
        }
    }

    private func primaryButton(_ title: String, fill: Color, text: Color,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title).font(F.semibold(15))
                Image(systemName: "arrow.right").font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(text)
            .padding(.horizontal, 22).frame(height: 48)
            .background(RoundedRectangle(cornerRadius: 9).fill(fill))
        }.buttonStyle(.plain)
    }

    private func step(index: String, title: String, subtitle: String, done: Bool,
                      c: Palette, action: @escaping () -> Void) -> some View {
        HStack(spacing: 16) {
            Text(index).font(F.mono(13)).foregroundStyle(done ? c.sig : c.ink3).frame(width: 24, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(F.semibold(16)).foregroundStyle(c.ink)
                Text(subtitle).font(F.mono(11)).tracking(0.4).foregroundStyle(c.ink3)
            }
            Spacer()
            if done { checkChip(c) } else { grantButton(c, action: action) }
        }
        .padding(.vertical, 16)
    }

    private func modelStep(_ c: Palette) -> some View {
        HStack(spacing: 16) {
            Text("04").font(F.mono(13)).foregroundStyle(model.modelReady ? c.sig : c.ink3).frame(width: 24, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text("Speech model").font(F.semibold(16)).foregroundStyle(c.ink)
                Text(ModelCatalog.info(model.modelName).name + " · downloads once, runs offline")
                    .font(F.mono(11)).tracking(0.4).foregroundStyle(c.ink3)
            }
            Spacer()
            if model.modelReady {
                checkChip(c)
            } else if let p = model.downloadProgress {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(c.sig)
                    Text("\(Int(p * 100))%").font(F.monoSemi(12)).foregroundStyle(c.sig)
                }
            } else {
                ProgressView().controlSize(.small).tint(c.sig)
            }
        }
        .padding(.vertical, 16)
    }

    private func aiStep(_ c: Palette) -> some View {
        HStack(spacing: 16) {
            Text("05").font(F.mono(13)).foregroundStyle(c.ink3).frame(width: 24, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text("AI polish").font(F.semibold(16)).foregroundStyle(c.ink)
                Text(model.aiStatus.blurb).font(F.mono(11)).tracking(0.4).foregroundStyle(c.ink3)
            }
            Spacer()
            let ok = model.aiStatus == .ready
            Text(ok ? "READY" : "OPTIONAL")
                .font(F.mono(10)).tracking(1).foregroundStyle(ok ? c.sig : c.ink3)
        }
        .padding(.vertical, 16)
    }

    private func checkChip(_ c: Palette) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
            Text("DONE").font(F.mono(10)).tracking(1)
        }
        .foregroundStyle(Color(hex: 0x28C840))
    }

    private func grantButton(_ c: Palette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("GRANT").font(F.monoSemi(11)).tracking(1).foregroundStyle(.white)
                .padding(.horizontal, 16).padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 7).fill(c.sig))
        }.buttonStyle(.plain)
    }
}
