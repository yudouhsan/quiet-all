import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = SettingsStore()
    private let hud = CompletionHUD()
    private var settingsWindow: NSWindow?
    private var isExecuting = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let openSettings = NSEvent.modifierFlags.contains(.option)
            || CommandLine.arguments.contains("--settings")

        if openSettings {
            showSettingsWindow()
        } else {
            runQuietAllAndQuit()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if let window = settingsWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return true
        }
        if NSEvent.modifierFlags.contains(.option) {
            showSettingsWindow()
        } else {
            runQuietAllAndQuit()
        }
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return settingsWindow != nil
    }

    private func runQuietAllAndQuit() {
        guard !isExecuting else { return }
        isExecuting = true

        // 設定ウィンドウが出ないようアクセサリ扱いにして、バックグラウンドで即処理
        NSApp.setActivationPolicy(.accessory)

        let report = QuietEngine.shared.execute(using: settings)

        if settings.showCompletionHUD {
            hud.show(report: report) {
                NSApp.terminate(nil)
            }
        } else {
            NSApp.terminate(nil)
        }
    }

    private func showSettingsWindow() {
        NSApp.setActivationPolicy(.regular)

        if let window = settingsWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let contentView = SettingsView(
            settings: settings,
            onExecuteNow: { [weak self] in
                self?.settingsWindow?.close()
                self?.settingsWindow = nil
                self?.runQuietAllAndQuit()
            },
            onQuitApp: {
                NSApp.terminate(nil)
            }
        )

        let hostingController = NSHostingController(rootView: contentView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "QuietAll 設定"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        self.settingsWindow = window
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
