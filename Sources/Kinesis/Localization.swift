import AppKit
import Foundation

/// The translation of a string that reached a view as a plain `String`, such as
/// a row title or an action's name. Literal `Text("…")` keys translate on their
/// own; this covers the rest. Unknown strings come back unchanged.
func L(_ string: String) -> String {
    let found = Bundle.main.localizedString(forKey: string, value: string, table: nil)
    guard found == string, string == string.lowercased() else { return found }
    // Titles such as "Full screen (F)" show lowercased; their key keeps its capitals.
    return lowercasedTranslations[string]?.lowercased() ?? string
}

/// Set by render tests, which have no app bundle to read the table from.
nonisolated(unsafe) var localizationTableOverride: [String: String]?

/// The current language's table keyed by lowercased English, for strings a view lowercases.
private let lowercasedTranslations: [String: String] = {
    guard let table = localizationTableOverride ?? Bundle.main.path(forResource: "Localizable", ofType: "strings")
            .flatMap({ NSDictionary(contentsOfFile: $0) as? [String: String] }) else { return [:] }
    var index: [String: String] = [:]
    for (key, value) in table { index[key.lowercased()] = index[key.lowercased()] ?? value }
    return index
}()

/// The language Kinesis shows. `system` follows macOS, which is the default.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system, en, de, es, ru, zhHans = "zh-Hans"
    var id: String { rawValue }

    /// Each language in its own name, so it can be found whatever is showing.
    var title: String {
        switch self {
        case .system: L("system")
        case .en: "English"
        case .de: "Deutsch"
        case .es: "Español"
        case .ru: "Русский"
        case .zhHans: "中文"
        }
    }

    private static let key = "AppleLanguages"

    /// The language picked in Kinesis, or `system` when Kinesis follows macOS.
    static var current: AppLanguage {
        guard UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")?[key] != nil,
              let first = UserDefaults.standard.stringArray(forKey: key)?.first else { return .system }
        return allCases.first { $0 != .system && first.hasPrefix($0.rawValue) } ?? .system
    }

    /// Stores the choice for this app only. Strings load at launch, so Kinesis offers to relaunch.
    @MainActor static func choose(_ language: AppLanguage) {
        guard language != current else { return }
        if language == .system {
            UserDefaults.standard.removeObject(forKey: key)
        } else {
            UserDefaults.standard.set([language.rawValue], forKey: key)
        }
        let alert = NSAlert()
        alert.messageText = L("Restart Kinesis to change the language?")
        alert.informativeText = L("Your band stays paired. Kinesis reconnects when it opens again.")
        alert.addButton(withTitle: L("Restart"))
        alert.addButton(withTitle: L("Later"))
        if alert.runModal() == .alertFirstButtonReturn { relaunch() }
    }

    @MainActor private static func relaunch() {
        let path = Bundle.main.bundlePath
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        // Wait for this instance to finish quitting, then open the app again.
        task.arguments = ["-c", "while kill -0 \(ProcessInfo.processInfo.processIdentifier) 2>/dev/null; do sleep 0.2; done; /usr/bin/open \"$0\"", path]
        try? task.run()
        NSApp.terminate(nil)
    }
}
