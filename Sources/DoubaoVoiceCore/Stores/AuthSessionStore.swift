import Foundation

public final class AuthSessionStore {
    public let sessionURL: URL
    private let legacySessionURL: URL?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public convenience init() {
        self.init(
            sessionURL: Self.defaultSessionURL(),
            legacySessionURL: Self.defaultLegacySessionURL()
        )
    }

    public init(sessionURL: URL, legacySessionURL: URL? = nil) {
        self.sessionURL = sessionURL
        self.legacySessionURL = legacySessionURL
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    public func load() throws -> DoubaoSession? {
        let sourceURL = try migratedSessionURLIfNeeded()
        guard FileManager.default.fileExists(atPath: sourceURL.path) else { return nil }
        let data = try Data(contentsOf: sourceURL)
        return try decoder.decode(DoubaoSession.self, from: data)
    }

    public func save(_ session: DoubaoSession) throws {
        try ensureApplicationSupportDirectory()
        let data = try encoder.encode(session)
        FileManager.default.createFile(atPath: sessionURL.path, contents: data)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: sessionURL.path)
    }

    private func migratedSessionURLIfNeeded() throws -> URL {
        guard !FileManager.default.fileExists(atPath: sessionURL.path),
              let legacySessionURL,
              FileManager.default.fileExists(atPath: legacySessionURL.path)
        else {
            return sessionURL
        }

        try ensureApplicationSupportDirectory()
        try FileManager.default.copyItem(at: legacySessionURL, to: sessionURL)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: sessionURL.path)
        return sessionURL
    }

    private func ensureApplicationSupportDirectory() throws {
        let directory = sessionURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory.path)
    }

    private static func defaultSessionURL() -> URL {
        let applicationSupportURL = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")

        return applicationSupportURL
            .appendingPathComponent("DoubaoVoice", isDirectory: true)
            .appendingPathComponent("doubao-session.json")
    }

    private static func defaultLegacySessionURL() -> URL? {
        let currentDirectoryURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let legacyURL = currentDirectoryURL.appendingPathComponent(".local/doubao-session.json")
        return FileManager.default.fileExists(atPath: legacyURL.path) ? legacyURL : nil
    }
}
