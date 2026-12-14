import AppKit
import SwiftUI

struct ExecutionReport: Sendable {
    let terminatedCount: Int
    let skippedCount: Int
    let finderClosed: Bool
    let finderError: String?
}

@MainActor
final class QuietEngine {
    static let shared = QuietEngine()

    private let selfBundleID = Bundle.main.bundleIdentifier ?? "local.appdev.quietall"
    private let finderBundleID = "com.apple.finder"

    private init() {}

    func execute(using settings: SettingsStore) -> ExecutionReport {
        let runningApps = NSWorkspace.shared.runningApplications
        var terminatedCount = 0
        var skippedCount = 0

        for app in runningApps {
            // Dockに表示される通常アプリ（システム設定を含む）のみを対象とし、
            // メニューバー常駐アプリ(.accessory)やバックグラウンドデーモン(.prohibited)は触らない
            guard app.activationPolicy == .regular else { continue }
            guard let bundleID = app.bundleIdentifier else { continue }

            // 自分自身とFinderは専用処理のためスキップ
            if bundleID == selfBundleID || bundleID == finderBundleID {
                continue
            }

            // ユーザーが除外指定したアプリはスキップ
            if settings.excludedBundleIDs.contains(bundleID) {
                skippedCount += 1
                continue
            }

            if app.terminate() {
                terminatedCount += 1
            } else {
                // システム設定などで通常終了リクエストが受け付けられない場合のフォールバック
                if bundleID == "com.apple.systempreferences" {
                    _ = runAppleScript("tell application \"System Settings\" to quit")
                }
                terminatedCount += 1
            }
        }

        // Finder のウィンドウ・タブをすべて閉じる
        let (finderClosed, finderError) = closeFinder(action: settings.finderAction, runningApps: runningApps)

        return ExecutionReport(
            terminatedCount: terminatedCount,
            skippedCount: skippedCount,
            finderClosed: finderClosed,
            finderError: finderError
        )
    }

    private func closeFinder(action: FinderAction, runningApps: [NSRunningApplication]) -> (Bool, String?) {
        let scriptSource = """
        tell application "Finder"
            if (count of windows) > 0 then
                close every window
            end if
        end tell
        """
        let errorMsg = runAppleScript(scriptSource)

        if action == .closeAndRelaunch {
            if let finderApp = runningApps.first(where: { $0.bundleIdentifier == finderBundleID }) {
                finderApp.terminate()
            }
        }

        return (errorMsg == nil, errorMsg)
    }

    private func runAppleScript(_ source: String) -> String? {
        var errorDict: NSDictionary?
        guard let script = NSAppleScript(source: source) else {
            return "AppleScriptの初期化に失敗しました"
        }
        script.executeAndReturnError(&errorDict)
        if let errorDict {
            return errorDict[NSAppleScript.errorMessage] as? String ?? "AppleScript実行エラー"
        }
        return nil
    }
}

// MARK: - 完了通知HUD

@MainActor
final class CompletionHUD {
    private var panel: NSPanel?

    func show(report: ExecutionReport, completion: @escaping @MainActor () -> Void) {
        let title: String
        let subtitle: String

        if report.terminatedCount == 0 && report.finderClosed {
            title = "Quiet All 完了"
            subtitle = "Finder のウィンドウを整理しました"
        } else if report.terminatedCount > 0 {
            title = "Quiet All 完了"
            subtitle = "アプリ \(report.terminatedCount)個 と Finder を閉じました"
        } else {
            title = "Quiet All"
            subtitle = "すでにクリーンな状態です"
        }

        let hudView = HUDContentView(
            title: title,
            subtitle: subtitle,
            hasWarning: report.finderError != nil
        )
        let hostingView = NSHostingView(rootView: hudView)
        let size = NSSize(width: 280, height: 76)
        hostingView.frame = NSRect(origin: .zero, size: size)

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .floating
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .transient]
        panel.contentView = hostingView

        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let visible = screen.visibleFrame
            let x = visible.midX - size.width / 2
            let y = visible.minY + 90
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        self.panel = panel

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.18
            panel.animator().alphaValue = 1
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) { [weak self] in
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.22
                panel.animator().alphaValue = 0
            }, completionHandler: {
                Task { @MainActor in
                    self?.panel?.orderOut(nil)
                    self?.panel = nil
                    completion()
                }
            })
        }
    }
}

private struct HUDContentView: View {
    let title: String
    let subtitle: String
    let hasWarning: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: hasWarning ? "exclamationmark.triangle.fill" : "sparkles")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(hasWarning ? .yellow : .cyan)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(width: 280, height: 76)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.white.opacity(0.22), lineWidth: 1)
        )
    }
}
