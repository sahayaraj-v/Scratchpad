import AppKit
import SwiftUI

extension Notification.Name {
    static let tinyNotesPopoverDidOpen = Notification.Name("tinyNotesPopoverDidOpen")
}

@main
struct TinyTextEditorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private let store = NoteStore()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let hostingController = NSHostingController(rootView: NotePopoverView(store: store))

        let popover = NSPopover()
        popover.contentSize = NSSize(width: 380, height: 440)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = hostingController
        self.popover = popover

        // Wider status item (44pt) for a comfortable, easy-to-click menu bar target
        let statusItem = NSStatusBar.system.statusItem(withLength: 44)
        if let button = statusItem.button {
            let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .medium)
            let image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "Tiny Notes")?
                .withSymbolConfiguration(config)
            image?.isTemplate = true
            button.image = image
            button.imagePosition = .imageOnly
            button.toolTip = "Tiny Notes"
            button.target = self
            button.action = #selector(togglePopover(_:))
        }
        self.statusItem = statusItem
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.saveImmediately()
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            popover.performClose(sender)
            store.saveImmediately()
            return
        }

        guard let button = statusItem.button else { return }
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        NotificationCenter.default.post(name: .tinyNotesPopoverDidOpen, object: nil)
    }
}
