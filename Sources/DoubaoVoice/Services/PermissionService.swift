import AppKit
import ApplicationServices
import Foundation

enum PermissionState: Equatable {
    case unknown
    case granted
    case denied

    var title: String {
        switch self {
        case .unknown:
            return "正在检查辅助功能权限"
        case .granted:
            return "辅助功能权限可用"
        case .denied:
            return "需要辅助功能权限"
        }
    }
}

enum PermissionService {
    static func accessibilityTrusted(prompt: Bool) -> Bool {
        let options = ["AXTrustedCheckOptionPrompt": prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
