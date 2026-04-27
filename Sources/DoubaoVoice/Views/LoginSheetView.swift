import DoubaoVoiceCore
import SwiftUI

struct LoginSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let onSession: (DoubaoSession) -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("豆包登录授权")
                        .font(.title2.bold())
                    Text("登录成功后，等页面进入聊天页，点击右上角完成。")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("完成") {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding()

            Divider()

            DoubaoLoginWebView { session in
                onSession(session)
            }
        }
    }
}
