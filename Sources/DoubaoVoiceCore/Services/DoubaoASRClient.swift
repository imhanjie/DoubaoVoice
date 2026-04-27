import Foundation

public final class DoubaoASRClient: NSObject, URLSessionWebSocketDelegate, @unchecked Sendable {
    private var session: URLSession?
    private var task: URLSessionWebSocketTask?
    private let decoder = JSONDecoder()
    private var isClosingNormally = false

    public var onTranscript: @Sendable (String) -> Void = { _ in }
    public var onFinish: @Sendable () -> Void = {}
    public var onError: @Sendable (Error) -> Void = { _ in }

    public override init() {
        super.init()
    }

    public func connect(using authSession: DoubaoSession) throws {
        let url = try authSession.query.url()
        var request = URLRequest(url: url)
        request.setValue("https://www.doubao.com", forHTTPHeaderField: "Origin")
        request.setValue(authSession.userAgent.isEmpty ? DoubaoASRQuery.defaultUserAgent : authSession.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(authSession.cookieHeader, forHTTPHeaderField: "Cookie")

        let configuration = URLSessionConfiguration.default
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: OperationQueue())
        let task = session.webSocketTask(with: request)
        self.session = session
        self.task = task
        isClosingNormally = false
        task.resume()
        receiveNext()
    }

    public func send(_ data: Data) {
        task?.send(.data(data)) { [weak self] error in
            if let error {
                self?.onError(error)
            }
        }
    }

    public func finish() {
        isClosingNormally = true
        task?.send(.string(#"{"event":"finish"}"#)) { [weak self] error in
            if let error {
                self?.onError(error)
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) { [weak self] in
                self?.task?.cancel(with: .normalClosure, reason: nil)
                self?.session?.invalidateAndCancel()
            }
        }
    }

    public func cancel() {
        isClosingNormally = true
        task?.cancel(with: .normalClosure, reason: nil)
        session?.invalidateAndCancel()
    }

    private func receiveNext() {
        task?.receive { [weak self] result in
            guard let self else { return }
            switch result {
            case let .success(message):
                self.handle(message)
                self.receiveNext()
            case let .failure(error):
                if !self.isClosingNormally {
                    self.onError(error)
                }
            }
        }
    }

    private func handle(_ message: URLSessionWebSocketTask.Message) {
        switch message {
        case let .string(text):
            do {
                let frame = try Self.parseFrame(text)
                if let transcript = frame.transcript {
                    onTranscript(transcript)
                }
                if frame.isFinish {
                    onFinish()
                }
                if frame.code != 0 {
                    onError(DoubaoVoiceError.websocketMessage(frame.message))
                }
            } catch {
                onError(error)
            }
        case .data:
            break
        @unknown default:
            break
        }
    }

    public static func parseFrame(_ text: String) throws -> ASRFrame {
        let data = Data(text.utf8)
        return try JSONDecoder().decode(ASRFrame.self, from: data)
    }

    public func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        guard closeCode != .normalClosure, !isClosingNormally else { return }
        let reasonText = reason.flatMap { String(data: $0, encoding: .utf8) } ?? ""
        onError(DoubaoVoiceError.websocketClosed(code: closeCode.rawValue, reason: reasonText))
    }
}
