import Foundation

public enum HoldKeyAction: Equatable, Sendable {
    case pressed
    case released
}

public struct HoldKeyReducer: Equatable, Sendable {
    public private(set) var isPressed = false

    public init() {}

    public mutating func handle(isDown: Bool) -> HoldKeyAction? {
        if isDown, !isPressed {
            isPressed = true
            return .pressed
        }

        if !isDown, isPressed {
            isPressed = false
            return .released
        }

        return nil
    }
}
