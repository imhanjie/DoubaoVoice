import DoubaoVoiceCore
import SwiftUI

struct ContentView: View {
    @ObservedObject var model: DictationController

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            controls
            transcriptEditor
            footer
        }
        .padding(24)
        .sheet(isPresented: $model.isShowingLogin) {
            LoginSheetView { session in
                model.accept(session: session)
            }
            .frame(minWidth: 920, minHeight: 680)
        }
        .task {
            model.loadSession()
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 6) {
                Text("DoubaoVoice")
                    .font(.largeTitle.bold())
                Text(model.statusText)
                    .foregroundStyle(model.statusColor)
            }
            Spacer()
            Button {
                model.isShowingLogin = true
            } label: {
                Label("登录/刷新授权", systemImage: "person.crop.circle.badge.checkmark")
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                model.toggleRecording()
            } label: {
                Label(model.isRecording ? "停止录音" : "开始录音", systemImage: model.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                    .frame(minWidth: 128)
            }
            .buttonStyle(.borderedProminent)
            .tint(model.isRecording ? .red : .accentColor)

            Button {
                model.copyTranscript()
            } label: {
                Label("复制", systemImage: "doc.on.doc")
            }
            .disabled(model.transcript.isEmpty)

            Button {
                model.clearTranscript()
            } label: {
                Label("清空", systemImage: "trash")
            }
            .disabled(model.transcript.isEmpty || model.isRecording)
        }
    }

    private var transcriptEditor: some View {
        TextEditor(text: $model.transcript)
            .font(.system(.body, design: .rounded))
            .scrollContentBackground(.hidden)
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                if model.transcript.isEmpty {
                    VStack {
                        Text(model.isRecording ? "正在等待识别结果..." : "识别文本会显示在这里")
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.top, 18)
                    .allowsHitTesting(false)
                }
            }
    }

    private var footer: some View {
        HStack {
            Text(model.sessionSummary)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(model.permissionState.title)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            if model.permissionState == .denied {
                Button("打开系统设置") {
                    PermissionService.openAccessibilitySettings()
                }
                .font(.caption)
            }
            if let errorMessage = model.errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
            }
        }
        .font(.caption)
    }
}
