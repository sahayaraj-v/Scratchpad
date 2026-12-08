import AppKit
import Carbon
import SwiftUI

@MainActor
final class HotKeyRecorderController: ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var liveModifiers = ""

    private var eventMonitor: Any?
    private weak var hotKeyManager: HotKeyManager?
    private var onFinish: (() -> Void)?

    func toggleRecording(hotKeyManager: HotKeyManager, onFinish: @escaping () -> Void) {
        if isRecording {
            cancelRecording()
        } else {
            startRecording(hotKeyManager: hotKeyManager, onFinish: onFinish)
        }
    }

    func startRecording(hotKeyManager: HotKeyManager, onFinish: @escaping () -> Void) {
        guard !isRecording else { return }
        self.hotKeyManager = hotKeyManager
        self.onFinish = onFinish
        self.liveModifiers = ""
        self.isRecording = true

        hotKeyManager.errorMessage = nil
        hotKeyManager.suspend()
        NSApp.keyWindow?.makeFirstResponder(nil)

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self else { return event }
            return self.handleEvent(event)
        }
    }

    func cancelRecording() {
        guard isRecording else { return }
        hotKeyManager?.errorMessage = nil
        finishRecording()
    }

    private func finishRecording() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        isRecording = false
        liveModifiers = ""
        hotKeyManager?.resume()
        let callback = onFinish
        onFinish = nil
        callback?()
    }

    private func handleEvent(_ event: NSEvent) -> NSEvent? {
        guard isRecording else { return event }

        if event.type == .flagsChanged {
            liveModifiers = HotKeyShortcut.modifierSymbols(from: event.modifierFlags)
            return nil
        }

        guard event.type == .keyDown else { return event }

        let keyCode = UInt32(event.keyCode)
        let modifiers = HotKeyShortcut.carbonModifiers(from: event.modifierFlags)

        // Ignore bare modifier presses
        if HotKeyShortcut.modifierKeyCodes.contains(keyCode) {
            return nil
        }

        // Escape with no modifiers cancels recording
        if keyCode == UInt32(kVK_Escape) && modifiers == 0 {
            cancelRecording()
            return nil
        }

        // Backspace / Forward Delete with no modifiers clears existing shortcut
        if (keyCode == UInt32(kVK_Delete) || keyCode == UInt32(kVK_ForwardDelete)) && modifiers == 0 {
            hotKeyManager?.clearShortcut()
            finishRecording()
            return nil
        }

        let candidate = HotKeyShortcut(keyCode: keyCode, modifiers: modifiers)
        guard candidate.isValid else {
            hotKeyManager?.errorMessage = "Include ⌘, ⌥, or ⌃ (or use F1–F20)."
            return nil
        }

        hotKeyManager?.setShortcut(candidate)
        finishRecording()
        return nil
    }

    deinit {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}

struct HotKeyRecorderView: View {
    @ObservedObject var hotKeyManager: HotKeyManager
    var onRecordingFinished: () -> Void

    @StateObject private var recorder = HotKeyRecorderController()

    var body: some View {
        HStack(spacing: 4) {
            Button {
                recorder.toggleRecording(
                    hotKeyManager: hotKeyManager,
                    onFinish: onRecordingFinished
                )
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "keyboard")
                        .font(.system(size: 10))
                        .foregroundStyle(recorder.isRecording ? Color.accentColor : .secondary)

                    Text(buttonLabel)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(labelColor)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(recorder.isRecording ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(
                            recorder.isRecording ? Color.accentColor : Color.primary.opacity(0.12),
                            lineWidth: 1
                        )
                )
            }
            .buttonStyle(.plain)
            .help(buttonHelp)

            if recorder.isRecording {
                Button {
                    recorder.cancelRecording()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help("Cancel (Esc)")
            } else if hotKeyManager.shortcut != nil {
                Button {
                    hotKeyManager.clearShortcut()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help("Remove Hotkey")
            }
        }
        .onDisappear {
            recorder.cancelRecording()
        }
    }

    private var buttonLabel: String {
        if recorder.isRecording {
            return recorder.liveModifiers.isEmpty ? "Press shortcut…" : "\(recorder.liveModifiers)…"
        }
        if let shortcut = hotKeyManager.shortcut {
            return shortcut.displayString
        }
        return "Add Hotkey"
    }

    private var labelColor: Color {
        if recorder.isRecording {
            return .accentColor
        }
        return hotKeyManager.shortcut == nil ? .secondary : .primary
    }

    private var buttonHelp: String {
        if recorder.isRecording {
            return "Press a key combination with ⌘, ⌥, or ⌃ (Esc to cancel)"
        }
        if let shortcut = hotKeyManager.shortcut {
            return "Global hotkey: \(shortcut.displayString). Click to change."
        }
        return "Add a global hotkey to toggle Scratchpad"
    }
}
