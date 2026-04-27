import Foundation

public enum DoubaoVoiceError: LocalizedError, Equatable {
    case invalidURL
    case missingSession
    case microphoneDenied
    case audioFormatUnavailable
    case websocketClosed(code: Int, reason: String)
    case websocketMessage(String)

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无法构造豆包 ASR WebSocket 地址。"
        case .missingSession:
            return "需要先登录/刷新豆包授权。"
        case .microphoneDenied:
            return "麦克风权限被拒绝，请在系统设置中允许 DoubaoVoice 使用麦克风。"
        case .audioFormatUnavailable:
            return "无法初始化麦克风音频格式。"
        case let .websocketClosed(code, reason):
            return "语音识别连接已关闭：\(code) \(reason)"
        case let .websocketMessage(message):
            return message
        }
    }
}
