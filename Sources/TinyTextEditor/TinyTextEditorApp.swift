import AppKit
import SwiftUI

@main
struct TinyTextEditorApp: App {
    @StateObject private var store = NoteStore()

    var body: some Scene {
        MenuBarExtra("Tiny Notes", systemImage: "note.text") {
            NotePopoverView(store: store)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    store.saveImmediately()
                }
        }
        .menuBarExtraStyle(.window)
    }
}
