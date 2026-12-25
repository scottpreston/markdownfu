import AppKit

/// App-wide appearance override: follow the system, or force light or dark.
/// The reader page follows it too, because WKWebView's prefers-color-scheme
/// tracks the view's effective appearance.
enum AppearanceSetting: String, CaseIterable {
    case system, light, dark

    static let defaultsKey = "Appearance"

    var title: String {
        switch self {
        case .system: return "Use System Setting"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }

    /// The saved choice. No saved value means "system", the documented default.
    static var current: AppearanceSetting {
        guard let raw = UserDefaults.standard.string(forKey: defaultsKey) else { return .system }
        guard let setting = AppearanceSetting(rawValue: raw) else {
            preconditionFailure("Invalid saved appearance \"\(raw)\" under \(defaultsKey)")
        }
        return setting
    }

    @MainActor
    static func apply(_ setting: AppearanceSetting) {
        UserDefaults.standard.set(setting.rawValue, forKey: defaultsKey)
        NSApp.appearance = setting.nsAppearance
    }
}
