@testable import DoubaoVoiceCore
import XCTest

final class DoubaoVoiceCoreTests: XCTestCase {
    func testASRURLContainsRequiredParameters() throws {
        let query = DoubaoASRQuery(
            deviceId: "7633463233257555519",
            webId: "7599683860544210447",
            teaUuid: "7599683860544210447",
            webTabId: "cd5aaef1-513c-4ea8-a72c-2b94a2d407d1"
        )

        let url = try query.url().absoluteString

        XCTAssertTrue(url.hasPrefix("wss://ws-samantha.doubao.com/samantha/audio/asr?"))
        XCTAssertTrue(url.contains("aid=497858"))
        XCTAssertTrue(url.contains("device_platform=web"))
        XCTAssertTrue(url.contains("format=pcm"))
        XCTAssertTrue(url.contains("use-olympus-account=1"))
    }

    func testParseResultFrame() throws {
        let frame = try DoubaoASRClient.parseFrame(#"{"event":"result","result":{"Text":"你好，豆包"},"code":0,"message":""}"#)

        XCTAssertEqual(frame.event, "result")
        XCTAssertEqual(frame.transcript, "你好，豆包")
        XCTAssertFalse(frame.isFinish)
    }

    func testParseEmptyResultFrame() throws {
        let frame = try DoubaoASRClient.parseFrame(#"{"event":"result","result":{"Text":""},"code":0,"message":""}"#)

        XCTAssertEqual(frame.transcript, "")
    }

    func testParseFinishFrame() throws {
        let frame = try DoubaoASRClient.parseFrame(#"{"event":"finish","result":null,"code":0,"message":""}"#)

        XCTAssertTrue(frame.isFinish)
        XCTAssertNil(frame.transcript)
    }

    func testRightOptionReducerIgnoresDuplicateTransitions() {
        var reducer = HoldKeyReducer()

        XCTAssertEqual(reducer.handle(isDown: true), .pressed)
        XCTAssertNil(reducer.handle(isDown: true))
        XCTAssertEqual(reducer.handle(isDown: false), .released)
        XCTAssertNil(reducer.handle(isDown: false))
    }

    func testPastePolicySkipsEmptyText() {
        XCTAssertNil(DictationPastePolicy.normalizedTextForPaste(""))
        XCTAssertNil(DictationPastePolicy.normalizedTextForPaste(" \n "))
        XCTAssertEqual(DictationPastePolicy.normalizedTextForPaste("  你好  "), "你好")
    }

    func testAuthSessionStoreMigratesLegacySession() throws {
        let tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let legacyURL = tempDirectory.appendingPathComponent("legacy/doubao-session.json")
        let sessionURL = tempDirectory.appendingPathComponent("Application Support/DoubaoVoice/doubao-session.json")
        defer {
            try? FileManager.default.removeItem(at: tempDirectory)
        }

        let session = makeSession()
        let legacyStore = AuthSessionStore(sessionURL: legacyURL, legacySessionURL: nil)
        try legacyStore.save(session)

        let store = AuthSessionStore(sessionURL: sessionURL, legacySessionURL: legacyURL)
        XCTAssertEqual(try store.load(), session)
        XCTAssertTrue(FileManager.default.fileExists(atPath: sessionURL.path))
    }

    private func makeSession() -> DoubaoSession {
        DoubaoSession(
            savedAt: Date(timeIntervalSince1970: 1_800_000_000),
            userAgent: "UnitTest",
            cookies: [
                SessionCookie(name: "sid", value: "abc", domain: ".doubao.com")
            ],
            query: DoubaoASRQuery(
                deviceId: "7633463233257555519",
                webId: "7599683860544210447",
                teaUuid: "7599683860544210447",
                webTabId: "cd5aaef1-513c-4ea8-a72c-2b94a2d407d1"
            )
        )
    }
}
