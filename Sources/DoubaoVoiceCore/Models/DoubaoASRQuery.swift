import Foundation

public struct DoubaoASRQuery: Codable, Equatable, Sendable {
    public static let endpoint = "wss://ws-samantha.doubao.com/samantha/audio/asr"
    public static let defaultUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"

    public var versionCode: String
    public var language: String
    public var devicePlatform: String
    public var aid: String
    public var realAid: String
    public var packageType: String
    public var deviceId: String
    public var pcVersion: String
    public var webId: String
    public var teaUuid: String
    public var region: String
    public var sysRegion: String
    public var samanthaWeb: String
    public var useOlympusAccount: String
    public var webTabId: String
    public var format: String

    public init(
        versionCode: String = "20800",
        language: String = "zh",
        devicePlatform: String = "web",
        aid: String = "497858",
        realAid: String = "497858",
        packageType: String = "release_version",
        deviceId: String,
        pcVersion: String = "3.16.3",
        webId: String,
        teaUuid: String,
        region: String = "",
        sysRegion: String = "",
        samanthaWeb: String = "1",
        useOlympusAccount: String = "1",
        webTabId: String,
        format: String = "pcm"
    ) {
        self.versionCode = versionCode
        self.language = language
        self.devicePlatform = devicePlatform
        self.aid = aid
        self.realAid = realAid
        self.packageType = packageType
        self.deviceId = deviceId
        self.pcVersion = pcVersion
        self.webId = webId
        self.teaUuid = teaUuid
        self.region = region
        self.sysRegion = sysRegion
        self.samanthaWeb = samanthaWeb
        self.useOlympusAccount = useOlympusAccount
        self.webTabId = webTabId
        self.format = format
    }

    public static func build(cookies: [SessionCookie], extraction: WebPageExtraction) -> DoubaoASRQuery {
        let cookieValues = Dictionary(uniqueKeysWithValues: cookies.map { ($0.name.lowercased(), $0.value) })
        let values = Dictionary(uniqueKeysWithValues: extraction.values.map { ($0.key.lowercased(), $0.value) })

        func find(_ keys: [String]) -> String? {
            for key in keys {
                let lowered = key.lowercased()
                if let exact = values[lowered], !exact.isEmpty { return exact }
                if let exact = cookieValues[lowered], !exact.isEmpty { return exact }
            }
            for key in keys {
                let lowered = key.lowercased()
                if let match = values.first(where: { $0.key.contains(lowered) })?.value, !match.isEmpty { return match }
                if let match = cookieValues.first(where: { $0.key.contains(lowered) })?.value, !match.isEmpty { return match }
            }
            return nil
        }

        let numericFallback = values.values.first { value in
            value.range(of: #"^\d{16,22}$"#, options: .regularExpression) != nil
        }

        let generatedId = String(Int(Date().timeIntervalSince1970 * 1_000_000))
        let deviceId = find(["device_id", "deviceId", "monitor_device_id", "MONITOR_DEVICE_ID"]) ?? numericFallback ?? generatedId
        let webId = find(["web_id", "webId", "tea_uuid", "teaUuid", "s_v_web_id", "MONITOR_WEB_ID"]) ?? deviceId
        let teaUuid = find(["tea_uuid", "teaUuid", "web_id", "webId", "s_v_web_id"]) ?? webId
        let webTabId = find(["web_tab_id", "webTabId"]) ?? UUID().uuidString.lowercased()

        return DoubaoASRQuery(
            versionCode: find(["version_code", "versionCode"]) ?? "20800",
            language: find(["language", "lang"]) ?? "zh",
            devicePlatform: find(["device_platform", "devicePlatform"]) ?? "web",
            aid: find(["aid"]) ?? "497858",
            realAid: find(["real_aid", "realAid"]) ?? "497858",
            packageType: find(["pkg_type", "packageType"]) ?? "release_version",
            deviceId: deviceId,
            pcVersion: find(["pc_version", "pcVersion"]) ?? "3.16.3",
            webId: webId,
            teaUuid: teaUuid,
            webTabId: webTabId
        )
    }

    public func url() throws -> URL {
        var components = URLComponents(string: Self.endpoint)
        components?.queryItems = [
            URLQueryItem(name: "version_code", value: versionCode),
            URLQueryItem(name: "language", value: language),
            URLQueryItem(name: "device_platform", value: devicePlatform),
            URLQueryItem(name: "aid", value: aid),
            URLQueryItem(name: "real_aid", value: realAid),
            URLQueryItem(name: "pkg_type", value: packageType),
            URLQueryItem(name: "device_id", value: deviceId),
            URLQueryItem(name: "pc_version", value: pcVersion),
            URLQueryItem(name: "web_id", value: webId),
            URLQueryItem(name: "tea_uuid", value: teaUuid),
            URLQueryItem(name: "region", value: region),
            URLQueryItem(name: "sys_region", value: sysRegion),
            URLQueryItem(name: "samantha_web", value: samanthaWeb),
            URLQueryItem(name: "use-olympus-account", value: useOlympusAccount),
            URLQueryItem(name: "web_tab_id", value: webTabId),
            URLQueryItem(name: "format", value: format)
        ]
        guard let url = components?.url else {
            throw DoubaoVoiceError.invalidURL
        }
        return url
    }
}
