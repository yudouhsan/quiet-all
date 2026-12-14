import Foundation
import Combine

enum FinderAction: String, CaseIterable, Codable, Sendable {
    case closeWindows = "closeWindows"
    case closeAndRelaunch = "closeAndRelaunch"

    var label: String {
        switch self {
        case .closeWindows:
            return "全ウィンドウ・タブを閉じる（高速・推奨）"
        case .closeAndRelaunch:
            return "全ウィンドウを閉じて Finder を再起動（メモリ徹底解放）"
        }
    }
}

@MainActor
final class SettingsStore: ObservableObject {
    private enum Keys {
        static let excludedBundleIDs = "QuietAll.excludedBundleIDs"
        static let excludedAppNames = "QuietAll.excludedAppNames"
        static let finderAction = "QuietAll.finderAction"
        static let showCompletionHUD = "QuietAll.showCompletionHUD"
    }

    @Published var excludedBundleIDs: Set<String> {
        didSet {
            defaults.set(Array(excludedBundleIDs), forKey: Keys.excludedBundleIDs)
        }
    }

    @Published var excludedAppNames: [String: String] {
        didSet {
            defaults.set(excludedAppNames, forKey: Keys.excludedAppNames)
        }
    }

    @Published var finderAction: FinderAction {
        didSet {
            defaults.set(finderAction.rawValue, forKey: Keys.finderAction)
        }
    }

    @Published var showCompletionHUD: Bool {
        didSet {
            defaults.set(showCompletionHUD, forKey: Keys.showCompletionHUD)
        }
    }

    private let defaults = UserDefaults.standard

    init() {
        let savedIDs = defaults.stringArray(forKey: Keys.excludedBundleIDs) ?? []
        self.excludedBundleIDs = Set(savedIDs)

        let savedNames = defaults.dictionary(forKey: Keys.excludedAppNames) as? [String: String] ?? [:]
        self.excludedAppNames = savedNames

        if let rawAction = defaults.string(forKey: Keys.finderAction),
           let action = FinderAction(rawValue: rawAction) {
            self.finderAction = action
        } else {
            self.finderAction = .closeWindows
        }

        if defaults.object(forKey: Keys.showCompletionHUD) != nil {
            self.showCompletionHUD = defaults.bool(forKey: Keys.showCompletionHUD)
        } else {
            self.showCompletionHUD = true
        }
    }

    func toggleExclusion(bundleID: String, appName: String) {
        if excludedBundleIDs.contains(bundleID) {
            excludedBundleIDs.remove(bundleID)
        } else {
            excludedBundleIDs.insert(bundleID)
            excludedAppNames[bundleID] = appName
        }
    }

    func addExclusion(bundleID: String, appName: String) {
        excludedBundleIDs.insert(bundleID)
        excludedAppNames[bundleID] = appName
    }

    func removeExclusion(bundleID: String) {
        excludedBundleIDs.remove(bundleID)
        excludedAppNames.removeValue(forKey: bundleID)
    }
}
