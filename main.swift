import AppKit
import Carbon

private let screenshotHotKeyID = EventHotKeyID(signature: 0x444D4D53, id: 1) // DMMS

@MainActor
final class ScreenshotApp: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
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

        // On a Windows keyboard connected to a Mac, the Win key is Command.
        let keyStatus = RegisterEventHotKey(UInt32(kVK_ANSI_2), UInt32(cmdKey), screenshotHotKeyID,
                                            GetApplicationEventTarget(), 0, &hotKeyRef)
        if handlerStatus != noErr || keyStatus != noErr {
            showError("无法注册 Win+2 快捷键。你仍可点菜单栏的 🐱 截屏；请检查是否有其他软件占用了这个快捷键。")
        }
    }

    @objc private func capture() {
        guard !captureInProgress else { return }
        captureInProgress = true

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        process.arguments = ["-i", "-s", "-c", "-x"]
        process.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async { self?.captureInProgress = false }
        }

        do {
            try process.run()
        } catch {
            captureInProgress = false
            showError("无法启动系统截图：\(error.localizedDescription)")
        }
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    private func showError(_ message: String) {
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
struct Main {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = ScreenshotApp()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
