import Foundation

/// A custom-vocabulary entry: how a term is heard vs. how it should be written.
struct VocabEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var spoken: String
    var written: String
}

/// A snippet: say the trigger phrase, get the (possibly multi-line) expansion.
struct SnippetEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var trigger: String
    var expansion: String
}

/// A per-app style pin: dictations landing in this app always use this mode,
/// beating the global Style picker and auto-resolution.
struct AppStyleEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var bundleID: String
    var appName: String
    var mode: FormatMode
}

/// The app's folder in Application Support. It used to be called "Wispr", so
/// an existing folder is moved over (history, lists and downloaded models).
enum AppFolder {
    static let url: URL = {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let folder = base.appendingPathComponent("justwisper", isDirectory: true)
        let old = base.appendingPathComponent("Wispr", isDirectory: true)
        if !fm.fileExists(atPath: folder.path), fm.fileExists(atPath: old.path) {
            try? fm.moveItem(at: old, to: folder)
        }
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }()
}

/// Tiny JSON persistence in the app folder.
enum Persist {
    private static var dir: URL { AppFolder.url }

    static func load<T: Decodable>(_ type: T.Type, from name: String) -> T? {
        let url = dir.appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    static func save<T: Encodable>(_ value: T, to name: String) {
        let url = dir.appendingPathComponent(name)
        if let data = try? JSONEncoder().encode(value) {
            try? data.write(to: url, options: .atomic)
        }
    }
}
