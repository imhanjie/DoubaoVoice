import AppKit
import DoubaoVoiceCore
import Foundation

@MainActor
final class TextInjectionService {
    struct PasteboardSnapshot {
        var items: [[NSPasteboard.PasteboardType: Data]]
    }

    func paste(text: String, targetApp: NSRunningApplication?) async -> Bool {
        guard let normalized = DictationPastePolicy.normalizedTextForPaste(text) else {
            return false
        }

        let pasteboard = NSPasteboard.general
        let snapshot = snapshotPasteboard(pasteboard)

        pasteboard.clearContents()
        pasteboard.setString(normalized, forType: .string)

        targetApp?.activate(options: [])
        try? await Task.sleep(for: .milliseconds(120))
        postCommandV()
        try? await Task.sleep(for: .milliseconds(600))
        restore(snapshot, to: pasteboard)
        return true
    }

    private func snapshotPasteboard(_ pasteboard: NSPasteboard) -> PasteboardSnapshot {
        let items: [[NSPasteboard.PasteboardType: Data]] = pasteboard.pasteboardItems?.map { item in
            var stored: [NSPasteboard.PasteboardType: Data] = [:]
            for type in item.types {
                if let data = item.data(forType: type) {
                    stored[type] = data
                } else if let string = item.string(forType: type), let data = string.data(using: .utf8) {
                    stored[type] = data
                }
            }
            return stored
        } ?? []
        return PasteboardSnapshot(items: items)
    }

    private func restore(_ snapshot: PasteboardSnapshot, to pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        let items = snapshot.items.map { stored in
            let item = NSPasteboardItem()
            for (type, data) in stored {
                item.setData(data, forType: type)
            }
            return item
        }
        pasteboard.writeObjects(items)
    }

    private func postCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let keyCode: CGKeyCode = 9
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
        keyDown?.flags = .maskCommand
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}
