import Foundation

@MainActor
final class AppModel: ObservableObject {
    let controller = DictationController()
    private let monitor = GlobalHotKeyMonitor()
    private var didStart = false

    func start() {
        guard !didStart else { return }
        didStart = true

        controller.loadSession()
        controller.refreshPermission(prompt: true)

        monitor.onRightOptionDown = { [weak self] in
            Task { @MainActor in
                await self?.controller.startHoldDictation()
            }
        }
        monitor.onRightOptionUp = { [weak self] in
            Task { @MainActor in
                await self?.controller.finishHoldDictation()
            }
        }

        if !monitor.start() {
            controller.markHotKeyUnavailable()
        }
    }
}
