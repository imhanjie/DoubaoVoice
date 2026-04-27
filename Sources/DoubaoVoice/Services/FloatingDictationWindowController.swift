import AppKit
import SwiftUI

@MainActor
final class FloatingDictationWindowController {
    private static let horizontalPadding: CGFloat = 6
    private static let verticalPadding: CGFloat = 6
    private static let waveformWidth: CGFloat = 20
    private static let contentSpacing: CGFloat = 6
    private static let minPanelWidth: CGFloat = 80
    private static let maxPanelWidth: CGFloat = 520

    private var panel: NSPanel?
    private var model = FloatingPillModel()

    func show(text: String, level: Double = 0) {
        model.text = text
        model.audioLevel = level
        if panel == nil {
            panel = makePanel()
        }
        positionPanel()
        panel?.orderFrontRegardless()
    }

    func update(text: String, level: Double? = nil) {
        model.text = text
        if let level {
            model.audioLevel = level
        }
        positionPanel()
    }

    func updateLevel(_ level: Double) {
        model.audioLevel = level
    }

    func hide() {
        panel?.orderOut(nil)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 180, height: 30),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.contentView = NSHostingView(rootView: FloatingPillView(model: model))
        return panel
    }

    private func positionPanel() {
        guard let panel else { return }
        let screen = screenForMouse() ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { return }
        let font = NSFont.systemFont(ofSize: 14)
        let text = model.text as NSString
        let singleLineSize = text.size(withAttributes: [.font: font])
        let contentWidth = Self.waveformWidth + Self.contentSpacing + ceil(singleLineSize.width)
        let width = min(max(Self.minPanelWidth, contentWidth + Self.horizontalPadding * 2), Self.maxPanelWidth)
        let textWidth = max(1, width - Self.horizontalPadding * 2 - Self.waveformWidth - Self.contentSpacing)
        let textHeight = text.boundingRect(
            with: NSSize(width: textWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: font]
        ).height
        let height = max(18, ceil(textHeight)) + Self.verticalPadding * 2
        panel.setContentSize(NSSize(width: width, height: height))
        panel.setFrameOrigin(NSPoint(x: frame.midX - width / 2, y: frame.minY + 42))
    }

    private func screenForMouse() -> NSScreen? {
        let point = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(point) }
    }
}

@MainActor
final class FloatingPillModel: ObservableObject {
    @Published var text = "开始说话"
    @Published var audioLevel = 0.0
}

struct FloatingPillView: View {
    @ObservedObject var model: FloatingPillModel

    var body: some View {
        ZStack {
            VisualEffectBackground()
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(.black.opacity(0.58))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(.white.opacity(0.08), lineWidth: 1)
                }
            HStack(alignment: .center, spacing: 6) {
                SoundWaveformView(level: model.audioLevel)
                    .frame(width: 20, height: 18)

                Text(model.text)
                    .font(.system(size: 14))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
        }
    }
}

struct SoundWaveformView: View {
    let level: Double
    private let multipliers: [Double] = [0.45, 0.75, 1.0, 0.75, 0.45]

    var body: some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(multipliers.indices, id: \.self) { index in
                Capsule()
                    .fill(.white.opacity(0.92))
                    .frame(width: 2, height: barHeight(multiplier: multipliers[index]))
            }
        }
        .frame(width: 20, height: 18)
        .animation(.easeOut(duration: 0.08), value: level)
    }

    private func barHeight(multiplier: Double) -> CGFloat {
        let clamped = min(max(level, 0), 1)
        let shapedLevel = sqrt(clamped)
        return 3 + CGFloat(shapedLevel * multiplier) * 15
    }
}

struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.material = .hudWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
