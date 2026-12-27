import AppKit
import Carbon
import ScreenCaptureKit

private let screenshotHotKeyID = EventHotKeyID(signature: 0x444D4D53, id: 1) // DMMS

@MainActor
private final class SelectionPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
private final class SelectionView: NSView {
    var onSelection: ((CGRect) -> Void)?
    var onCancel: (() -> Void)?

    private var startPoint: CGPoint?
    private var currentPoint: CGPoint?

    override var acceptsFirstResponder: Bool { true }

    private var selectionRect: CGRect? {
        guard let startPoint, let currentPoint else { return nil }
        return CGRect(
            x: min(startPoint.x, currentPoint.x),
            y: min(startPoint.y, currentPoint.y),
            width: abs(currentPoint.x - startPoint.x),
            height: abs(currentPoint.y - startPoint.y)
        )
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.24).setFill()
        bounds.fill()

        guard let selectionRect, selectionRect.width > 0, selectionRect.height > 0 else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current?.compositingOperation = .clear
        NSBezierPath(rect: selectionRect).fill()
        NSGraphicsContext.restoreGraphicsState()

        let border = NSBezierPath(rect: selectionRect)
        border.lineWidth = 2
        NSColor.white.setStroke()
        border.stroke()
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        startPoint = point
        currentPoint = point
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        currentPoint = convert(event.locationInWindow, from: nil)
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        currentPoint = convert(event.locationInWindow, from: nil)
        guard let rect = selectionRect, rect.width >= 4, rect.height >= 4,
              let screen = window?.screen else {
            onCancel?()
            return
        }
        onSelection?(rect.offsetBy(dx: screen.frame.minX, dy: screen.frame.minY))
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) {
            onCancel?()
        } else {
            super.keyDown(with: event)
        }
    }
}

@MainActor
private final class ScreenshotApp: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var panels: [SelectionPanel] = []
    private var captureInProgress = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let logoURL = Bundle.main.url(forResource: "DamaomaoLogo", withExtension: "png"),
           let logo = NSImage(contentsOf: logoURL) {
            logo.size = NSSize(width: 18, height: 18)
            item.button?.image = logo
            item.button?.imagePosition = .imageOnly
        } else {
            item.button?.title = "🐱"
        }
        item.button?.toolTip = "大猫猫截屏"

        let menu = NSMenu()
        let captureItem = NSMenuItem(title: "截屏并复制    Win+2", action: #selector(capture), keyEquivalent: "")
        captureItem.target = self
        menu.addItem(captureItem)
        menu.addItem(.separator())
        let hint = NSMenuItem(title: "框选后按 Win+V 粘贴", action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(hint)
        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "退出大猫猫截屏", action: #selector(quit), keyEquivalent: "")
        quitItem.target = self
        menu.addItem(quitItem)
        item.menu = menu
        statusItem = item

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let handlerStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return noErr }
                let app = Unmanaged<ScreenshotApp>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async { app.capture() }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )
        let keyStatus = RegisterEventHotKey(UInt32(kVK_ANSI_2), UInt32(cmdKey), screenshotHotKeyID,
                                            GetApplicationEventTarget(), 0, &hotKeyRef)
        if handlerStatus != noErr || keyStatus != noErr {
            showError("无法注册 Win+2 快捷键。请检查是否有其他软件占用了它；也可以点菜单栏图标截屏。")
        }
    }

    @objc private func capture() {
        guard !captureInProgress else { return }

        guard CGPreflightScreenCaptureAccess() else {
            _ = CGRequestScreenCaptureAccess()
            showError("请在系统设置的“屏幕与系统音频录制”中允许大猫猫截屏，然后重新打开应用。")
            return
        }

        captureInProgress = true
        NSApp.activate(ignoringOtherApps: true)
        panels = NSScreen.screens.map { screen in
            let panel = SelectionPanel(contentRect: screen.frame,
                                       styleMask: [.borderless],
                                       backing: .buffered,
                                       defer: false,
                                       screen: screen)
            panel.level = .screenSaver
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false

            let selectionView = SelectionView(frame: CGRect(origin: .zero, size: screen.frame.size))
            selectionView.onSelection = { [weak self] rect in self?.finishSelection(rect) }
            selectionView.onCancel = { [weak self] in self?.cancelSelection() }
            panel.contentView = selectionView
            panel.makeKeyAndOrderFront(nil)
            panel.makeFirstResponder(selectionView)
            return panel
        }
    }

    private func closePanels() {
        panels.forEach { $0.orderOut(nil) }
        panels.removeAll()
    }

    private func cancelSelection() {
        closePanels()
        captureInProgress = false
    }

    private func finishSelection(_ selection: CGRect) {
        closePanels()
        let primaryTop = NSScreen.screens.first?.frame.maxY ?? 0
        let displayRect = CGRect(x: selection.minX,
                                 y: primaryTop - selection.maxY,
                                 width: selection.width,
                                 height: selection.height)

        // Allow the selection overlay to leave the display before capturing it.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            SCScreenshotManager.captureImage(in: displayRect) { image, error in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.captureInProgress = false
                    guard let image else {
                        self.showError("截屏失败：\(error?.localizedDescription ?? "未知错误")")
                        return
                    }

                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    let screenshot = NSImage(cgImage: image, size: selection.size)
                    if !pasteboard.writeObjects([screenshot]) {
                        self.showError("截屏成功，但无法复制到剪贴板。")
                    }
                }
            }
        }
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    private func showError(_ message: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "大猫猫截屏"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.runModal()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let eventHandlerRef { RemoveEventHandler(eventHandlerRef) }
    }
}

@main
private struct Main {
    @MainActor private static let appDelegate = ScreenshotApp()

    @MainActor static func main() {
        let app = NSApplication.shared
        app.delegate = appDelegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
