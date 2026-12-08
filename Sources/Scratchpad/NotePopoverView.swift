import AppKit
import SwiftUI

struct NotePopoverView: View {
    @ObservedObject var store: NoteStore
    @ObservedObject var hotKeyManager: HotKeyManager
    @State private var focusTrigger = UUID()
    @State private var showCopiedFeedback = false
    @State private var showClearConfirm = false

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider()
            editorArea
            if let error = activeErrorMessage {
                Divider()
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Divider()
            footerBar
        }
        .frame(width: 380, height: 460)
        .onAppear {
            focusTrigger = UUID()
            store.refreshLaunchAtLoginStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: .scratchpadPopoverDidOpen)) { _ in
            focusTrigger = UUID()
            store.refreshLaunchAtLoginStatus()
        }
        .onDisappear {
            store.saveImmediately()
        }
    }

    private var activeErrorMessage: String? {
        hotKeyManager.errorMessage ?? store.launchAtLoginError
    }

    private var headerBar: some View {
        HStack(spacing: 8) {
            ScratchpadGlyph(size: 16)
                .foregroundStyle(.secondary)
            Text("Scratchpad")
                .font(.headline)

            Text(store.isSaved ? "Saved" : "Saving…")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.quaternary, in: Capsule())

            Spacer()

            Button {
                store.useMonospacedFont.toggle()
            } label: {
                Image(systemName: store.useMonospacedFont ? "textformat.abc" : "chevron.left.forwardslash.chevron.right")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .help(store.useMonospacedFont ? "Switch to Sans-Serif" : "Switch to Monospace")

            Button {
                store.fontSize = max(10, store.fontSize - 1)
            } label: {
                Image(systemName: "textformat.size.smaller")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .help("Decrease Font Size")

            Button {
                store.fontSize = min(24, store.fontSize + 1)
            } label: {
                Image(systemName: "textformat.size.larger")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .help("Increase Font Size")

            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(store.text, forType: .string)
                showCopiedFeedback = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    showCopiedFeedback = false
                }
            } label: {
                Image(systemName: showCopiedFeedback ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 12))
                    .foregroundStyle(showCopiedFeedback ? .green : .primary)
            }
            .buttonStyle(.borderless)
            .disabled(store.text.isEmpty)
            .help("Copy All")

            Button {
                showClearConfirm = true
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .disabled(store.text.isEmpty)
            .help("Clear Note")
            .confirmationDialog("Clear all notes?", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("Clear", role: .destructive) {
                    store.text = ""
                    store.saveImmediately()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
    }

    private var editorArea: some View {
        ZStack(alignment: .topLeading) {
            PlainTextEditor(
                text: $store.text,
                fontSize: CGFloat(store.fontSize),
                useMonospacedFont: store.useMonospacedFont,
                focusTrigger: focusTrigger
            )

            if store.text.isEmpty {
                Text("Type a quick note…")
                    .foregroundStyle(.tertiary)
                    .font(store.useMonospacedFont
                          ? .system(size: store.fontSize, design: .monospaced)
                          : .system(size: store.fontSize))
                    .padding(.leading, 17)
                    .padding(.top, 12)
                    .allowsHitTesting(false)
            }
        }
    }

    private var footerBar: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                HotKeyRecorderView(hotKeyManager: hotKeyManager) {
                    focusTrigger = UUID()
                }

                Spacer()

                Toggle("Start at Login", isOn: Binding(
                    get: { store.launchAtLoginEnabled },
                    set: { store.setLaunchAtLogin($0) }
                ))
                .toggleStyle(.checkbox)
                .font(.caption)
            }

            HStack(spacing: 10) {
                Text("\(store.wordCount) words · \(store.characterCount) chars")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                Spacer()

                Button("Quit") {
                    store.saveImmediately()
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.borderless)
                .font(.caption)
                .foregroundStyle(.secondary)
                .keyboardShortcut("q", modifiers: .command)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}
