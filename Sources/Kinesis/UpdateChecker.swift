import AppKit
import Foundation

/// Looks for a newer kinesis-v2 release on GitHub. Every push to main is built
/// and released there, so the latest release is the newest build.
@MainActor
final class UpdateChecker: ObservableObject {
    static let shared = UpdateChecker()
    static let repository = "weisser-dev/kinesis-v2"
    static let repositoryURL = URL(string: "https://github.com/\(repository)")!
    static let releasesURL = URL(string: "https://github.com/\(repository)/releases/latest")!
    private static let latestReleaseAPI = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")!
    private static let lastCheckKey = "lastUpdateCheck"

    struct Release: Equatable, Sendable {
        let version: String
        let page: URL
    }

    enum State: Equatable {
        case idle, checking, upToDate
        case available(Release)
        case failed(String)
    }

    @Published private(set) var state: State = .idle
    private let defaults: UserDefaults
    private let fetch: @Sendable (URLRequest) async throws -> (Data, URLResponse)

    init(defaults: UserDefaults = .standard,
         fetch: @escaping @Sendable (URLRequest) async throws -> (Data, URLResponse) = { try await URLSession.shared.data(for: $0) }) {
        self.defaults = defaults
        self.fetch = fetch
    }

    var available: Release? {
        if case .available(let release) = state { release } else { nil }
    }

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// True when `candidate` is a higher dotted version than `current`. A leading
    /// "v" is ignored, missing parts count as zero, and unreadable versions never win.
    nonisolated static func isNewer(_ candidate: String, than current: String) -> Bool {
        func parts(_ version: String) -> [Int]? {
            let trimmed = version.hasPrefix("v") ? String(version.dropFirst()) : version
            let numbers = trimmed.split(separator: ".").map { Int($0) }
            guard !numbers.isEmpty, numbers.allSatisfy({ $0 != nil }) else { return nil }
            return numbers.compactMap { $0 }
        }
        guard let new = parts(candidate), let old = parts(current) else { return false }
        for index in 0..<max(new.count, old.count) {
            let a = index < new.count ? new[index] : 0
            let b = index < old.count ? old[index] : 0
            if a != b { return a > b }
        }
        return false
    }

    /// A quiet check at launch, at most every twelve hours.
    func checkInBackground() {
        let last = defaults.double(forKey: Self.lastCheckKey)
        guard Date().timeIntervalSince1970 - last > 12 * 3600 else { return }
        Task { await check() }
    }

    func check() async {
        guard state != .checking else { return }
        state = .checking
        var request = URLRequest(url: Self.latestReleaseAPI, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("kinesis-v2", forHTTPHeaderField: "User-Agent")
        do {
            let (data, response) = try await fetch(request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            // 404: nothing has been released yet.
            if status == 404 { finish(.upToDate); return }
            guard status == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = json["tag_name"] as? String else {
                finish(.failed(String(localized: "GitHub didn't answer as expected (\(status)).")))
                return
            }
            let page = (json["html_url"] as? String).flatMap(URL.init(string:)) ?? Self.releasesURL
            let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
            finish(Self.isNewer(version, than: Self.currentVersion) ? .available(Release(version: version, page: page)) : .upToDate)
        } catch {
            finish(.failed(error.localizedDescription))
        }
    }

    /// The menu item: asks, then reports what it found.
    func checkAndReport() {
        Task {
            await check()
            let alert = NSAlert()
            switch state {
            case .available(let release):
                alert.messageText = String(localized: "Kinesis \(release.version) is available")
                alert.informativeText = String(localized: "You have \(Self.currentVersion). Download the new version from GitHub, quit Kinesis, and replace the app.")
                alert.addButton(withTitle: String(localized: "Download"))
                alert.addButton(withTitle: String(localized: "Later"))
            case .failed(let reason):
                alert.messageText = String(localized: "Couldn't check for updates")
                alert.informativeText = reason
            default:
                alert.messageText = String(localized: "Kinesis is up to date")
                alert.informativeText = String(localized: "You have version \(Self.currentVersion).")
            }
            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertFirstButtonReturn, let release = available {
                NSWorkspace.shared.open(release.page)
            }
        }
    }

    private func finish(_ result: State) {
        state = result
        if case .failed = result { return }
        defaults.set(Date().timeIntervalSince1970, forKey: Self.lastCheckKey)
    }
}

/// The standard About panel, with credits for the original project and this continuation.
@MainActor
enum AboutPanel {
    static func show() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits()])
    }

    static func credits() -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.paragraphSpacing = 4
        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: style,
        ]
        let text = NSMutableAttributedString()
        func add(_ string: String, link: URL? = nil) {
            var attributes = base
            if let link { attributes[.link] = link }
            text.append(NSAttributedString(string: string, attributes: attributes))
        }
        add(String(localized: "Created by "))
        add("callbacked", link: URL(string: "https://github.com/callbacked/kinesis"))
        add(String(localized: " and Alex.") + "\n")
        add(String(localized: "Continued as kinesis-v2 by "))
        add("weisser-dev", link: UpdateChecker.repositoryURL)
        add(".\n")
        add(String(localized: "Newer firmware support by Srihari Rao, reconnect fix by Darcy Brás da Silva.") + "\n")
        switch UpdateChecker.shared.state {
        case .available(let release):
            add(String(localized: "Version \(release.version) is available: "))
            add(String(localized: "download"), link: release.page)
        case .upToDate:
            add(String(localized: "You have the latest version."))
        default:
            add(String(localized: "Updates: "))
            add(String(localized: "releases on GitHub"), link: UpdateChecker.releasesURL)
        }
        return text
    }
}
