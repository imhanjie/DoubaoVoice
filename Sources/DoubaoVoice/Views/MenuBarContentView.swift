import AppKit
import SwiftUI

struct MenuBarContentView: View {
    @ObservedObject var controller: DictationController
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(controller.menuStatusTitle, systemImage: controller.isRecording ? "mic.fill" : "waveform")
                .foregroundStyle(controller.isRecording ? .red : .primary)

            if let errorMessage = controller.errorMessage {
                Text(short(errorMessage))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Button("设置/登录授权") {
                openWindow(id: "settings")
                NSApp.activate(ignoringOtherApps: true)
            }

            if controller.permissionState == .denied {
                Button("打开系统设置") {
                    PermissionService.openAccessibilitySettings()
                }
            }

            Button("退出") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding(.vertical, 4)
    }

    private func short(_ text: String) -> String {
        if text.count <= 30 { return text }
        return String(text.prefix(27)) + "..."
    }
}
