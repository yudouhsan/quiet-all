import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct RunningAppInfo: Identifiable, Hashable {
    let bundleID: String
    let name: String
    let icon: NSImage?

    var id: String { bundleID }
}

struct SettingsView: View {
    @ObservedObject var settings: SettingsStore
    let onExecuteNow: () -> Void
    let onQuitApp: () -> Void

    @State private var runningApps: [RunningAppInfo] = []

    var body: some View {
        VStack(spacing: 0) {
            headerSection

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    finderSection
                    displaySection
                    exclusionSection
                }
                .padding(20)
            }

            Divider()

            footerSection
        }
        .frame(width: 480, height: 540)
        .onAppear {
            refreshRunningApps()
        }
    }

    private var headerSection: some View {
        HStack(spacing: 14) {
            if let appIcon = NSApp.applicationIconImage {
                Image(nsImage: appIcon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 48, height: 48)
            } else {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(.cyan)
                    .frame(width: 44, height: 44)
                    .background(.cyan.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("QuietAll 設定")
                    .font(.headline)
                Text("通常クリックで即終了・⌥ Option キーを押しながらクリックで設定を開きます")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
    }

    private var finderSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Finder の動作", systemImage: "macwindow")
                .font(.subheadline.bold())

            Picker("", selection: $settings.finderAction) {
                ForEach(FinderAction.allCases, id: \.self) { action in
                    Text(action.label).tag(action)
                }
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var displaySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("表示オプション", systemImage: "bell.badge")
                .font(.subheadline.bold())

            Toggle("実行後に完了通知（HUD）を1秒間表示する", isOn: $settings.showCompletionHUD)
                .toggleStyle(.switch)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var exclusionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("終了しないアプリ（除外リスト）", systemImage: "shield.checkmark")
                    .font(.subheadline.bold())
                Spacer()
                Button {
                    refreshRunningApps()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help("起動中のアプリ一覧を更新")

                Button("アプリを追加...") {
                    pickApplicationFile()
                }
                .controlSize(.small)
            }

            Text("チェックを入れたアプリは QuietAll を押しても終了しません。")
                .font(.caption)
                .foregroundStyle(.secondary)

            if combinedAppList.isEmpty {
                Text("現在対象となる起動中アプリはありません")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 6) {
                    ForEach(combinedAppList) { app in
                        HStack(spacing: 10) {
                            Toggle(isOn: Binding(
                                get: { settings.excludedBundleIDs.contains(app.bundleID) },
                                set: { isExcluded in
                                    if isExcluded {
                                        settings.addExclusion(bundleID: app.bundleID, appName: app.name)
                                    } else {
                                        settings.removeExclusion(bundleID: app.bundleID)
                                    }
                                }
                            )) {
                                HStack(spacing: 8) {
                                    if let icon = app.icon {
                                        Image(nsImage: icon)
                                            .resizable()
                                            .frame(width: 20, height: 20)
                                    } else {
                                        Image(systemName: "app.fill")
                                            .frame(width: 20, height: 20)
                                    }
                                    Text(app.name)
                                        .lineLimit(1)
                                    Text(app.bundleID)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                        .lineLimit(1)
                                }
                            }
                            .toggleStyle(.checkbox)
                            Spacer()
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var footerSection: some View {
        HStack {
            Button("今すぐ Quiet All を実行") {
                onExecuteNow()
            }
            .buttonStyle(.borderedProminent)
            .tint(.cyan)

            Spacer()

            Button("閉じて終了") {
                onQuitApp()
            }
            .keyboardShortcut(.cancelAction)
        }
        .padding(16)
    }

    private var combinedAppList: [RunningAppInfo] {
        var map: [String: RunningAppInfo] = [:]
        for app in runningApps {
            map[app.bundleID] = app
        }
        // 現在起動していないが除外リストに入っているアプリも表示する
        for bundleID in settings.excludedBundleIDs where map[bundleID] == nil {
            let name = settings.excludedAppNames[bundleID] ?? bundleID
            let icon = iconForBundleID(bundleID)
            map[bundleID] = RunningAppInfo(bundleID: bundleID, name: name, icon: icon)
        }
        return map.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func refreshRunningApps() {
        let selfID = Bundle.main.bundleIdentifier ?? "local.appdev.quietall"
        let finderID = "com.apple.finder"

        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app -> RunningAppInfo? in
                guard let bundleID = app.bundleIdentifier,
                      bundleID != selfID,
                      bundleID != finderID else { return nil }
                let name = app.localizedName ?? bundleID
                return RunningAppInfo(bundleID: bundleID, name: name, icon: app.icon)
            }

        var unique: [String: RunningAppInfo] = [:]
        for app in apps {
            unique[app.bundleID] = app
        }
        runningApps = Array(unique.values)
    }

    private func pickApplicationFile() {
        let panel = NSOpenPanel()
        panel.title = "除外するアプリを選択"
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")

        if panel.runModal() == .OK {
            for url in panel.urls {
                if let bundle = Bundle(url: url),
                   let bundleID = bundle.bundleIdentifier {
                    let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                        ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
                        ?? url.deletingPathExtension().lastPathComponent
                    settings.addExclusion(bundleID: bundleID, appName: name)
                }
            }
        }
    }

    private func iconForBundleID(_ bundleID: String) -> NSImage? {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
            return nil
        }
        return NSWorkspace.shared.icon(forFile: url.path)
    }
}
