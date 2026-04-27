import AppKit
import SwiftUI

@main
struct DoubaoVoiceApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appModel: AppModel

    init() {
        let model = AppModel()
        _appModel = StateObject(wrappedValue: model)
        Task { @MainActor in
            model.start()
        }
    }

    var body: some Scene {
        Window("设置/登录授权", id: "settings") {
            ContentView(model: appModel.controller)
                .frame(minWidth: 720, minHeight: 520)
        }
        .windowResizability(.contentMinSize)

        MenuBarExtra("DoubaoVoice", systemImage: appModel.controller.isRecording ? "mic.fill" : "waveform") {
            MenuBarContentView(controller: appModel.controller)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
