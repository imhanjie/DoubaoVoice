import Foundation

public struct ASRFrame: Decodable, Equatable, Sendable {
    public struct Result: Decodable, Equatable, Sendable {
        public var text: String

        enum CodingKeys: String, CodingKey {
            case text = "Text"
        }
    }

    public var event: String
    public var result: Result?
    public var code: Int
    public var message: String

    public var transcript: String? {
        event == "result" ? result?.text : nil
    }

    public var isFinish: Bool {
        event == "finish"
    }
}
