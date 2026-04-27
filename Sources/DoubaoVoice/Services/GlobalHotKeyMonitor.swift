import ApplicationServices
import DoubaoVoiceCore
import Foundation

final class GlobalHotKeyMonitor: @unchecked Sendable {
    private let rightOptionKeyCode: Int64 = 61
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var reducer = HoldKeyReducer()

    var onRightOptionDown: (@MainActor @Sendable () -> Void)?
    var onRightOptionUp: (@MainActor @Sendable () -> Void)?

    func start() -> Bool {
        stop()

        let mask = CGEventMask(1 << CGEventType.flagsChanged.rawValue)
        let callback: CGEventTapCallBack = { proxy, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let monitor = Unmanaged<GlobalHotKeyMonitor>.fromOpaque(refcon).takeUnretainedValue()
            return monitor.handle(proxy: proxy, type: type, event: event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        if let runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        reducer = HoldKeyReducer()
    }

    private func handle(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let eventTap {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        guard type == .flagsChanged else {
            return Unmanaged.passUnretained(event)
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        guard keyCode == rightOptionKeyCode else {
            return Unmanaged.passUnretained(event)
        }

        let isDown = event.flags.contains(.maskAlternate)
        if let action = reducer.handle(isDown: isDown) {
            let onDown = onRightOptionDown
            let onUp = onRightOptionUp
            Task { @MainActor in
                switch action {
                case .pressed:
                    onDown?()
                case .released:
                    onUp?()
                }
            }
        }

        return Unmanaged.passUnretained(event)
    }
}
