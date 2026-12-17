import Foundation

struct Language: Hashable, Codable, CaseIterable {
    private let code: String
    static let simplified = Language(code: "zh-Hans")
    static let traditional = Language(code: "zh-Hant")
    static let english = Language(code: "en")

    // Keep the original preference values readable by older releases.
    private static let legacy = ["simplified": simplified, "traditional": traditional, "english": english]

    private static let bundles: [String: Bundle] = {
        let root = Bundle.main.resourceURL ?? Bundle.main.bundleURL
        let folders = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        var result = [String: Bundle]()
        for folder in folders where folder.pathExtension == "lproj" {
            guard let bundle = Bundle(url: folder),
                  bundle.url(forResource: "Localizable", withExtension: "strings") != nil else { continue }
            result[folder.deletingPathExtension().lastPathComponent] = bundle
        }
        return result
    }()

    static let allCases: [Language] = {
        let original = [simplified, traditional, english]
        let languages = bundles.keys.sorted().map { Language(code: $0) }
        return original.filter(languages.contains) + languages.filter { !original.contains($0) }
    }()

    static func preferred(for preferredLanguages: [String], available: [Language] = allCases) -> Language {
        let pool = available.isEmpty ? [simplified, traditional, english] : available
        let ordered = (pool.contains(.english) ? [.english] : []) + pool.filter { $0 != .english }
        if let match = Bundle.preferredLocalizations(from: ordered.map(\.code), forPreferences: preferredLanguages).first,
           let language = ordered.first(where: { $0.code == match }) {
            return language
        }
        return ordered.first ?? .english
    }

    static var systemDefault: Language {
        preferred(for: Locale.preferredLanguages)
    }

    private init(code: String) { self.code = code }

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        self = Self.legacy[value] ?? Self.allCases.first { $0.code == value } ?? .english
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(Self.legacy.first { $0.value == self }?.key ?? code)
    }

    func text(_ key: String, _ argument: String? = nil) -> String {
        let fallback = Self.bundles["en"]?.localizedString(forKey: key, value: nil, table: nil) ?? key
        let text = Self.bundles[code]?.localizedString(forKey: key, value: fallback, table: nil) ?? fallback
        guard let argument else { return text }
        return text.replacingOccurrences(of: "%@", with: argument)
    }
}
