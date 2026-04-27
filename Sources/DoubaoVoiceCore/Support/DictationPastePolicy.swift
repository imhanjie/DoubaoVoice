import Foundation

public enum DictationPastePolicy {
    public static func normalizedTextForPaste(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
