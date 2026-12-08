import AppKit

/// The modifier keys that can trigger dictation. Modifiers only: they type
/// nothing on their own, so watching them never leaks a character into an app.
enum TriggerKey: String, CaseIterable, Identifiable {
    case rightOption, rightCommand, rightControl, fn

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .rightOption: return "⌥"
        case .rightCommand: return "⌘"
        case .rightControl: return "⌃"
        case .fn: return "fn"
        }
    }

    var name: String { self == .fn ? "fn" : "Right \(symbol)" }

    var keyCode: UInt16 {
        switch self {
        case .rightOption: return 61
        case .rightCommand: return 54
        case .rightControl: return 62
        case .fn: return 63
        }
    }

    /// The device-specific bit that is set while this exact key is down.
    var flag: UInt {
        switch self {
        case .rightOption: return 0x40
        case .rightCommand: return 0x10
        case .rightControl: return 0x2000
        case .fn: return NSEvent.ModifierFlags.function.rawValue
        }
    }
}

/// Triggers dictation from one modifier key (Right Option by default) three ways — like Wispr Flow:
///   • Hold        → push-to-talk: records while held, stops on release.
///   • Quick tap    → a brief take that stops on its own after the double-tap window.
///   • Double-tap  → hands-free:   latches recording on; a single tap stops it.
///   • Hold + Space → hands-free too, without letting go first.
///
/// Uses a global flagsChanged monitor so it works in any app (requires Accessibility).
///
/// Everything is an explicit `Phase` so the three gestures can't be confused for
/// one another — the old boolean soup let a plain "tap to stop" be misread as the
/// second half of a double-tap (a stray timestamp), which made stopping erratic.
final class HotkeyMonitor {
    var onStart: () -> Void = {}
    var onStop: () -> Void = {}
    /// Fires when the hands-free latch turns on/off, so the UI can reflect it.
    var onHandsFreeChange: (Bool) -> Void = { _ in }
    /// Fires on Esc — cancel/dismiss the current dictation. No-op if idle.
    var onCancel: () -> Void = {}

    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var escGlobalMonitor: Any?
    private var escLocalMonitor: Any?
    private var spaceTap: CFMachPort?
    private let escKeyCode: UInt16 = 53

    /// The recorder's gesture state. Only these five states exist; every event
    /// is interpreted against the current one, so gestures can't blur together.
    private enum Phase {
        case idle        // not recording
        case holding     // first press is down; keyUp decides hold-vs-tap
        case tapPending  // released one quick tap; waiting for a possible 2nd tap
        case secondDown  // second press is down (completing a double-tap)
        case latched     // hands-free on; a single tap stops
    }
    private var phase: Phase = .idle
    // NSEvent monitors can deliver callbacks after the physical event (and the
    // local + global monitors both see the same event). Use the event's
    // monotonic timestamp rather than callback wall-clock time.
    private var downTimestamp: TimeInterval = 0
    private var lastEventTimestamp: TimeInterval?
    private var tapReleaseTimestamp: TimeInterval?
    private var consumeNextUp = false     // swallow the release that goes with a stop-tap
    private var pendingStop: DispatchWorkItem?

    var key = TriggerKey.rightOption { didSet { reset() } }
    private let holdThreshold: TimeInterval = 0.3   // held longer than this = push-to-talk
    private let doubleTapGap: TimeInterval = 0.4    // max gap between taps for a double-tap

    func start() {
        guard localMonitor == nil else { return }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handle(event)
        }
        // Local monitor so it also works while one of our own windows is key.
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handle(event)
            return event
        }

        // Esc cancels the current dictation from anywhere (global) or from our
        // own windows (local). onCancel is a no-op when nothing is recording,
        // so we don't swallow Esc for other purposes.
        escGlobalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.keyCode == self.escKeyCode else { return }
            DispatchQueue.main.async { self.onCancel() }
        }
        escLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if let self, event.keyCode == self.escKeyCode {
                DispatchQueue.main.async { self.onCancel() }
            }
            return event
        }
    }

    /// Clear all state — call when recording is stopped elsewhere (flow-bar ✓/✕,
    /// Esc, errors) so the key stays in sync with reality.
    func reset() {
        cancelPendingStop()
        phase = .idle
        consumeNextUp = false
        lastEventTimestamp = nil
        tapReleaseTimestamp = nil
    }

    /// Recording was started hands-free from elsewhere (the idle indicator):
    /// latch, so the next tap of the trigger stops it.
    func latch() {
        cancelPendingStop()
        phase = .latched
        consumeNextUp = false
        tapReleaseTimestamp = nil
    }

    private func handle(_ event: NSEvent) {
        guard event.keyCode == key.keyCode else { return }
        // flagsChanged exposes aggregate modifier flags, but the device mask
        // identifies the exact key even when its left twin is held. Deduplicate
        // repeated delivery of the same event by timestamp.
        if let last = lastEventTimestamp, event.timestamp == last { return }
        lastEventTimestamp = event.timestamp
        let down = event.modifierFlags.rawValue & key.flag != 0
        watchSpace(down)
        if down {
            keyDown(at: event.timestamp)
        } else {
            keyUp(at: event.timestamp)
        }
    }

    // The tap holds an unretained pointer to us.
    deinit { if let spaceTap { CFMachPortInvalidate(spaceTap) } }

    /// Space has to be swallowed, or ⌥Space types into the app and ⌘Space opens
    /// Spotlight. Monitors can't do that, so use an event tap, switched on only
    /// while the trigger is held to stay out of the way of normal typing.
    private func watchSpace(_ on: Bool) {
        if spaceTap == nil, on {
            let callback: CGEventTapCallBack = { _, type, event, info in
                let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(info!).takeUnretainedValue()
                if type == .keyDown, event.getIntegerValueField(.keyboardEventKeycode) == 49,
                   monitor.spacePressed() {
                    return nil
                }
                return Unmanaged.passUnretained(event)
            }
            // Needs Accessibility; nil until granted, so try again next press.
            spaceTap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                         options: .defaultTap,
                                         eventsOfInterest: 1 << CGEventType.keyDown.rawValue,
                                         callback: callback,
                                         userInfo: Unmanaged.passUnretained(self).toOpaque())
            if let spaceTap {
                CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, spaceTap, 0), .commonModes)
            }
        }
        if let spaceTap { CGEvent.tapEnable(tap: spaceTap, enable: on) }
    }

    /// Space while holding the trigger locks recording on. Returns whether the
    /// key was ours (including repeats once locked).
    func spacePressed() -> Bool {
        switch phase {
        case .holding, .secondDown:
            phase = .latched
            emitHandsFree(true)
            return true
        case .latched:
            return true
        case .idle, .tapPending:
            return false
        }
    }

    #if DEBUG
    func handleForTesting(_ event: NSEvent) { handle(event) }
    #endif

    private func keyDown(at timestamp: TimeInterval) {
        switch phase {
        case .latched:
            // Hands-free is on → a tap stops it. Swallow the matching release.
            cancelPendingStop()
            phase = .idle
            consumeNextUp = true
            emitHandsFree(false)
            fire(onStop)

        case .tapPending:
            downTimestamp = timestamp
            if let release = tapReleaseTimestamp,
               timestamp - release > doubleTapGap {
                // The timer may be delayed behind this event on the main queue.
                cancelPendingStop()
                tapReleaseTimestamp = nil
                // The first take is still active; keep it continuous. Starting
                // again here would race AppModel's begin-recording guard.
                phase = .holding
                break
            }
            // A second press arrived inside the window → this is a double-tap in
            // progress. Keep the take rolling; keyUp decides latch-vs-hold.
            cancelPendingStop()
            phase = .secondDown

        case .idle:
            // Fresh press → begin recording (covers both a hold and a first tap).
            downTimestamp = timestamp
            phase = .holding
            fire(onStart)

        case .holding, .secondDown:
            // Ignore a duplicate down without changing the hold duration.
            break
        }
    }

    private func keyUp(at timestamp: TimeInterval) {
        if consumeNextUp { consumeNextUp = false; return }

        let held = max(0, timestamp - downTimestamp)

        switch phase {
        case .holding:
            if held >= holdThreshold {
                // Deliberate hold → push-to-talk end.
                phase = .idle
                fire(onStop)
            } else {
                // First quick tap: keep recording through the double-tap window,
                // then finalize as a brief take if no second tap arrives.
                phase = .tapPending
                tapReleaseTimestamp = timestamp
                scheduleFinalize()
            }

        case .secondDown:
            if held >= holdThreshold {
                // Tap-then-hold → treat the hold as push-to-talk; release stops.
                phase = .idle
                fire(onStop)
            } else {
                // Two quick taps → latch hands-free on.
                phase = .latched
                emitHandsFree(true)
            }

        case .idle, .tapPending, .latched:
            // A release with no matching press we care about — ignore.
            break
        }
    }

    /// If no second tap lands within the window, the lone quick tap finalizes as
    /// a short push-to-talk take.
    private func scheduleFinalize() {
        cancelPendingStop()
        let work = DispatchWorkItem { [weak self] in
            guard let self, case .tapPending = self.phase else { return }
            self.phase = .idle
            self.onStop()
        }
        pendingStop = work
        DispatchQueue.main.asyncAfter(deadline: .now() + doubleTapGap, execute: work)
    }

    private func cancelPendingStop() {
        pendingStop?.cancel()
        pendingStop = nil
    }

    private func fire(_ block: @escaping () -> Void) {
        DispatchQueue.main.async(execute: block)
    }

    private func emitHandsFree(_ on: Bool) {
        DispatchQueue.main.async { [weak self] in self?.onHandsFreeChange(on) }
    }
}
