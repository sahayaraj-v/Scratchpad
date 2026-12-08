import AppKit
import SwiftUI

extension Notification.Name {
    static let scratchpadPopoverDidOpen = Notification.Name("scratchpadPopoverDidOpen")
}

@main
struct ScratchpadApp: App {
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
    private let hotKeyManager = HotKeyManager()
    private weak var previousApp: NSRunningApplication?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let hostingController = NSHostingController(
            rootView: NotePopoverView(store: store, hotKeyManager: hotKeyManager)
        )

        let popover = NSPopover()
        popover.contentSize = NSSize(width: 380, height: 460)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = hostingController
        self.popover = popover

        // Wider status item (44pt) for a comfortable, easy-to-click menu bar target
        let statusItem = NSStatusBar.system.statusItem(withLength: 44)
        if let button = statusItem.button {
            let image = ScratchpadIcons.menuBarImage(size: 18)
            image.accessibilityDescription = "Scratchpad"
            button.image = image
            button.imagePosition = .imageOnly
            button.target = self
            button.action = #selector(togglePopover(_:))
        }
        self.statusItem = statusItem
        updateStatusItemToolTip(shortcut: hotKeyManager.shortcut)

        hotKeyManager.onTrigger = { [weak self] in
            self?.togglePopover(nil)
        }
        hotKeyManager.onShortcutChange = { [weak self] shortcut in
            self?.updateStatusItemToolTip(shortcut: shortcut)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager.tearDown()
        store.saveImmediately()
    }

    private func updateStatusItemToolTip(shortcut: HotKeyShortcut?) {
        if let shortcut {
            statusItem.button?.toolTip = "Scratchpad (\(shortcut.displayString))"
        } else {
            statusItem.button?.toolTip = "Scratchpad"
        }
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            popover.performClose(sender)
            store.saveImmediately()
            if NSApp.isActive, let app = previousApp {
                app.activate(options: [])
            }
            previousApp = nil
            return
        }

        if let frontmost = NSWorkspace.shared.frontmostApplication,
           frontmost.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = frontmost
        }

        guard let button = statusItem.button else { return }
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        NotificationCenter.default.post(name: .scratchpadPopoverDidOpen, object: nil)
    }
}
