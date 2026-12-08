import Foundation
import ServiceManagement
import SwiftUI

@MainActor
final class NoteStore: ObservableObject {
    @Published var text: String = "" {
        didSet {
            guard text != oldValue else { return }
            isSaved = false
            scheduleSave()
        }
    }

    @Published private(set) var isSaved: Bool = true
    @Published var launchAtLoginEnabled: Bool = false
    @Published var launchAtLoginError: String?

    @AppStorage("fontSize") var fontSize: Double = 13.0
    @AppStorage("useMonospacedFont") var useMonospacedFont: Bool = false
    @AppStorage("hasAttemptedInitialLoginRegistration") private var hasAttemptedInitialLoginRegistration: Bool = false

    private let fileURL: URL
    private var saveWorkItem: DispatchWorkItem?

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appFolder = appSupport.appendingPathComponent("Scratchpad", isDirectory: true)
        try? FileManager.default.createDirectory(at: appFolder, withIntermediateDirectories: true)
        self.fileURL = appFolder.appendingPathComponent("notes.txt")

        migrateLegacyNotesIfNeeded(appSupport: appSupport)
        loadNote()
        setupLaunchAtLogin()
    }

    private func migrateLegacyNotesIfNeeded(appSupport: URL) {
        let fm = FileManager.default
        guard !fm.fileExists(atPath: fileURL.path) else { return }
        let legacyURL = appSupport
            .appendingPathComponent("TinyTextEditor", isDirectory: true)
            .appendingPathComponent("notes.txt")
        guard fm.fileExists(atPath: legacyURL.path) else { return }
        try? fm.copyItem(at: legacyURL, to: fileURL)
    }

    var wordCount: Int {
        text.split { $0.isWhitespace || $0.isNewline }.count
    }

    var characterCount: Int {
        text.count
    }

    var storagePath: String {
        fileURL.path
    }

    func saveImmediately() {
        saveWorkItem?.cancel()
        saveWorkItem = nil
        writeToDisk()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
            launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
        } catch {
            launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
            launchAtLoginError = "Run as .app bundle to manage Login Items (\(error.localizedDescription))."
        }
    }

    func refreshLaunchAtLoginStatus() {
        launchAtLoginEnabled = (SMAppService.mainApp.status == .enabled)
    }

    private func setupLaunchAtLogin() {
        refreshLaunchAtLoginStatus()
        if !hasAttemptedInitialLoginRegistration {
            hasAttemptedInitialLoginRegistration = true
            if !launchAtLoginEnabled && Bundle.main.bundleURL.pathExtension == "app" {
                setLaunchAtLogin(true)
            }
        }
    }

    private func loadNote() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            self.text = ""
            self.isSaved = true
            return
        }
        if let loaded = try? String(contentsOf: fileURL, encoding: .utf8) {
            self.text = loaded
            self.isSaved = true
        }
    }

    private func scheduleSave() {
        saveWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.writeToDisk()
            }
        }
        saveWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: item)
    }

    private func writeToDisk() {
        do {
            try text.write(to: fileURL, atomically: true, encoding: .utf8)
            isSaved = true
        } catch {
            isSaved = false
        }
    }
}
