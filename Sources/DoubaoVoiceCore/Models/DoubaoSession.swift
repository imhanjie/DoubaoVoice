import Foundation

public struct SessionCookie: Codable, Equatable, Sendable {
    public var name: String
    public var value: String
    public var domain: String
    public var path: String
    public var expiresAt: Date?

    public init(name: String, value: String, domain: String, path: String = "/", expiresAt: Date? = nil) {
        self.name = name
        self.value = value
        self.domain = domain
        self.path = path
        self.expiresAt = expiresAt
    }

    public init(_ cookie: HTTPCookie) {
        self.init(
            name: cookie.name,
            value: cookie.value,
            domain: cookie.domain,
            path: cookie.path,
            expiresAt: cookie.expiresDate
        )
    }
}

public struct WebPageExtraction: Codable, Equatable, Sendable {
    public var location: String
    public var userAgent: String
    public var values: [String: String]

    public init(location: String, userAgent: String, values: [String: String]) {
        self.location = location
        self.userAgent = userAgent
        self.values = values
    }
}

public struct DoubaoSession: Codable, Equatable, Sendable {
    public var savedAt: Date
    public var userAgent: String
    public var cookies: [SessionCookie]
    public var query: DoubaoASRQuery

    public init(savedAt: Date = Date(), userAgent: String, cookies: [SessionCookie], query: DoubaoASRQuery) {
        self.savedAt = savedAt
        self.userAgent = userAgent
        self.cookies = cookies
        self.query = query
    }

    public var cookieHeader: String {
        cookies
            .filter { !$0.name.isEmpty && !$0.value.isEmpty }
            .map { "\($0.name)=\($0.value)" }
            .joined(separator: "; ")
    }

    public var isUsable: Bool {
        !cookieHeader.isEmpty && !query.deviceId.isEmpty && !query.webId.isEmpty && !query.teaUuid.isEmpty
    }

    public var redactedDescription: String {
        "DoubaoSession(savedAt: \(savedAt), cookies: \(cookies.count), deviceId: \(Self.redact(query.deviceId)), webId: \(Self.redact(query.webId)))"
    }

    public static func build(cookies: [SessionCookie], extraction: WebPageExtraction) -> DoubaoSession {
        let usableCookies = cookies
            .filter { cookie in
                let domain = cookie.domain.lowercased()
                return domain.contains("doubao.com") || domain.contains("bytedance.com") || domain.contains("byteacct")
            }
            .sorted { $0.name < $1.name }

        let query = DoubaoASRQuery.build(cookies: usableCookies, extraction: extraction)
        return DoubaoSession(
            userAgent: extraction.userAgent.isEmpty ? DoubaoASRQuery.defaultUserAgent : extraction.userAgent,
            cookies: usableCookies,
            query: query
        )
    }

    private static func redact(_ value: String) -> String {
        guard value.count > 8 else { return "***" }
        return "\(value.prefix(4))...\(value.suffix(4))"
    }
}
