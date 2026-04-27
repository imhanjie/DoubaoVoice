import AppKit
import DoubaoVoiceCore
import SwiftUI

@MainActor
final class DictationController: ObservableObject {
    private static let defaultFloatingText = "开始说话"

    @Published var isShowingLogin = false
    @Published var isRecording = false
    @Published var transcript = ""
    @Published var floatingText = DictationController.defaultFloatingText
    @Published var errorMessage: String?
    @Published var permissionState: PermissionState = .unknown
    @Published private var session: DoubaoSession?

    private let store = AuthSessionStore()
    private let floatingWindow = FloatingDictationWindowController()
    private let textInjection = TextInjectionService()
    private var recorder: AudioRecorderService?
    private var client: DoubaoASRClient?
    private var targetApp: NSRunningApplication?
    private var pasteWhenFinished = false
    private var showFloating = false
    private var finishContinuation: CheckedContinuation<Void, Never>?

    var statusText: String {
        if isRecording { return "正在录音并识别" }
        if session?.isUsable == true { return "授权可用，可以开始录音" }
        return "需要登录授权"
    }

    var statusColor: Color {
        if isRecording { return .red }
        if session?.isUsable == true { return .green }
        return .orange
    }

    var sessionSummary: String {
        guard let session else { return "会话文件：\(store.sessionURL.path)" }
        return session.redactedDescription
    }

    var menuStatusTitle: String {
        if isRecording { return "正在听写" }
        if permissionState == .denied { return "需要辅助功能权限" }
        if session?.isUsable != true { return "需要登录授权" }
        return "按住右 Option 开始"
    }

    func loadSession() {
        do {
            session = try store.load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func accept(session: DoubaoSession) {
        do {
            try store.save(session)
            self.session = session
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshPermission(prompt: Bool) {
        permissionState = PermissionService.accessibilityTrusted(prompt: prompt) ? .granted : .denied
    }

    func markHotKeyUnavailable() {
        permissionState = .denied
        errorMessage = "无法监听右 Option，请允许 DoubaoVoice 使用辅助功能。"
    }

    func toggleRecording() {
        if isRecording {
            Task {
                await stopManualRecording()
            }
        } else {
            Task {
                await startManualRecording()
            }
        }
    }

    func clearTranscript() {
        transcript = ""
        errorMessage = nil
    }

    func copyTranscript() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(transcript, forType: .string)
    }

    func startHoldDictation() async {
        guard !isRecording else { return }
        refreshPermission(prompt: false)
        guard permissionState == .granted else {
            markHotKeyUnavailable()
            floatingWindow.show(text: "需要辅助功能权限")
            try? await Task.sleep(for: .milliseconds(900))
            floatingWindow.hide()
            return
        }

        targetApp = NSWorkspace.shared.frontmostApplication
        await startRecording(showFloating: true, pasteWhenFinished: true)
    }

    func finishHoldDictation() async {
        guard isRecording else { return }
        await finishRecording()
    }

    private func startManualRecording() async {
        await startRecording(showFloating: false, pasteWhenFinished: false)
    }

    private func stopManualRecording() async {
        await finishRecording()
    }

    private func startRecording(showFloating: Bool, pasteWhenFinished: Bool) async {
        guard let session, session.isUsable else {
            errorMessage = DoubaoVoiceError.missingSession.localizedDescription
            if showFloating {
                floatingWindow.show(text: "需要登录授权")
                try? await Task.sleep(for: .milliseconds(900))
                floatingWindow.hide()
            }
            isShowingLogin = true
            return
        }

        self.showFloating = showFloating
        self.pasteWhenFinished = pasteWhenFinished
        transcript = ""
        floatingText = Self.defaultFloatingText
        if showFloating {
            floatingWindow.show(text: floatingText)
        }

        let client = DoubaoASRClient()
        client.onTranscript = { [weak self] text in
            Task { @MainActor in
                self?.transcript = text
                if let self, self.showFloating {
                    self.floatingText = text.isEmpty ? Self.defaultFloatingText : text
                    self.floatingWindow.update(text: self.floatingText)
                }
                self?.errorMessage = nil
            }
        }
        client.onFinish = { [weak self] in
            Task { @MainActor in
                self?.finishContinuation?.resume()
                self?.finishContinuation = nil
            }
        }
        client.onError = { [weak self] error in
            Task { @MainActor in
                self?.errorMessage = error.localizedDescription
                self?.isRecording = false
                self?.recorder?.stop()
                self?.floatingWindow.update(text: "识别失败", level: 0)
            }
        }

        let recorder = AudioRecorderService()
        do {
            try client.connect(using: session)
            try await recorder.start(onLevel: { [weak self] level in
                Task { @MainActor in
                    guard let self, self.showFloating else { return }
                    self.floatingWindow.updateLevel(level)
                }
            }) { data in
                client.send(data)
            }
            self.client = client
            self.recorder = recorder
            isRecording = true
            errorMessage = nil
        } catch {
            client.cancel()
            recorder.stop()
            errorMessage = error.localizedDescription
            isRecording = false
            if showFloating {
                floatingWindow.update(text: error.localizedDescription, level: 0)
                try? await Task.sleep(for: .milliseconds(1_200))
                floatingWindow.hide()
            }
        }
    }

    private func finishRecording() async {
        recorder?.stop()
        if showFloating {
            floatingWindow.updateLevel(0)
            floatingWindow.hide()
        }

        client?.finish()
        await waitForFinishOrTimeout()

        let finalText = transcript
        let shouldPaste = pasteWhenFinished
        let targetApp = targetApp

        cleanupRecordingState()

        if shouldPaste {
            _ = await textInjection.paste(text: finalText, targetApp: targetApp)
        }
        if !shouldPaste {
            floatingWindow.hide()
        }
    }

    private func waitForFinishOrTimeout() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { [weak self] in
                await withCheckedContinuation { continuation in
                    Task { @MainActor in
                        self?.finishContinuation = continuation
                    }
                }
            }
            group.addTask {
                try? await Task.sleep(for: .milliseconds(1_200))
            }
            await group.next()
            group.cancelAll()
            if finishContinuation != nil {
                finishContinuation?.resume()
                finishContinuation = nil
            }
        }
    }

    private func cleanupRecordingState() {
        recorder = nil
        client = nil
        targetApp = nil
        pasteWhenFinished = false
        showFloating = false
        isRecording = false
    }
}
