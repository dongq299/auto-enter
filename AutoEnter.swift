import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!

    var running = false
    var interval: TimeInterval = 5.0
    var count = 0
    var errors = 0
    var nextFire: Date?
    var lastError = ""

    var stateLabel: NSTextField!
    var countdownLabel: NSTextField!
    var intervalLabel: NSTextField!
    var countLabel: NSTextField!
    var errorsLabel: NSTextField!
    var statusLabel: NSTextField!
    var toggleButton: NSButton!
    var timer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)

        // Trigger Accessibility permission dialog (only the first time)
        let key = "AXTrustedCheckOptionPrompt" as CFString
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)

        let rect = NSRect(x: 0, y: 0, width: 440, height: 400)
        window = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Auto Enter"
        window.center()

        let view = NSView(frame: rect)
        window.contentView = view
        buildUI(in: view)

        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.tick()
        }

        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            switch event.charactersIgnoringModifiers {
            case " ": self.toggle(); return nil
            case "+", "=": self.adjust(by: 1.0); return nil
            case "-": self.adjust(by: -1.0); return nil
            case ".": self.adjust(by: 0.1); return nil
            case ",": self.adjust(by: -0.1); return nil
            case "q": NSApp.terminate(nil); return nil
            default: return event
            }
        }

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func buildUI(in view: NSView) {
        stateLabel = label("OFF", size: 38, bold: true, color: .systemGray)
        stateLabel.alignment = .center
        stateLabel.frame = NSRect(x: 0, y: 320, width: 440, height: 50)
        view.addSubview(stateLabel)

        let n = label("next input", size: 11, color: .secondaryLabelColor)
        n.alignment = .center
        n.frame = NSRect(x: 0, y: 296, width: 440, height: 16)
        view.addSubview(n)

        countdownLabel = label("—", size: 22, bold: true, mono: true)
        countdownLabel.alignment = .center
        countdownLabel.frame = NSRect(x: 0, y: 264, width: 440, height: 28)
        view.addSubview(countdownLabel)

        let ivCap = label("interval", size: 12, color: .secondaryLabelColor)
        ivCap.frame = NSRect(x: 36, y: 224, width: 100, height: 18)
        view.addSubview(ivCap)

        let minus = NSButton(title: "−", target: self, action: #selector(decInterval))
        minus.bezelStyle = .rounded
        minus.frame = NSRect(x: 236, y: 218, width: 34, height: 30)
        view.addSubview(minus)

        intervalLabel = label("5.0s", size: 17, bold: true, mono: true)
        intervalLabel.alignment = .center
        intervalLabel.frame = NSRect(x: 274, y: 220, width: 66, height: 26)
        intervalLabel.isBezeled = true
        intervalLabel.drawsBackground = true
        intervalLabel.backgroundColor = .textBackgroundColor
        view.addSubview(intervalLabel)

        let plus = NSButton(title: "+", target: self, action: #selector(incInterval))
        plus.bezelStyle = .rounded
        plus.frame = NSRect(x: 344, y: 218, width: 34, height: 30)
        view.addSubview(plus)

        let ctCap = label("count", size: 12, color: .secondaryLabelColor)
        ctCap.frame = NSRect(x: 36, y: 188, width: 100, height: 18)
        view.addSubview(ctCap)

        countLabel = label("0", size: 17, bold: true, mono: true)
        countLabel.alignment = .right
        countLabel.frame = NSRect(x: 270, y: 186, width: 108, height: 22)
        view.addSubview(countLabel)

        let erCap = label("errors", size: 12, color: .secondaryLabelColor)
        erCap.frame = NSRect(x: 36, y: 162, width: 100, height: 18)
        view.addSubview(erCap)

        errorsLabel = label("0", size: 17, bold: true, mono: true)
        errorsLabel.alignment = .right
        errorsLabel.frame = NSRect(x: 270, y: 160, width: 108, height: 22)
        view.addSubview(errorsLabel)

        toggleButton = NSButton(title: "START   (space)", target: self, action: #selector(toggleAction))
        toggleButton.bezelStyle = .rounded
        toggleButton.font = NSFont.boldSystemFont(ofSize: 14)
        toggleButton.frame = NSRect(x: 110, y: 90, width: 220, height: 40)
        toggleButton.keyEquivalent = "\r"
        view.addSubview(toggleButton)

        statusLabel = label("ready — press START, then focus target app",
                            size: 11, color: .secondaryLabelColor)
        statusLabel.alignment = .center
        statusLabel.frame = NSRect(x: 12, y: 56, width: 416, height: 18)
        view.addSubview(statusLabel)

        let footer = label("space toggle  ·  + / −  ±1s  ·  . / ,  ±0.1s  ·  q quit",
                           size: 10, color: .tertiaryLabelColor)
        footer.alignment = .center
        footer.frame = NSRect(x: 12, y: 22, width: 416, height: 16)
        view.addSubview(footer)
    }

    func label(_ text: String, size: CGFloat, bold: Bool = false,
               color: NSColor = .labelColor, mono: Bool = false) -> NSTextField {
        let l = NSTextField(labelWithString: text)
        if mono {
            l.font = NSFont.monospacedSystemFont(ofSize: size, weight: bold ? .bold : .regular)
        } else {
            l.font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        }
        l.textColor = color
        return l
    }

    @objc func toggleAction() { toggle() }
    @objc func incInterval() { adjust(by: 1.0) }
    @objc func decInterval() { adjust(by: -1.0) }

    func toggle() {
        running.toggle()
        if running {
            nextFire = Date().addingTimeInterval(interval)
            stateLabel.stringValue = "ON"
            stateLabel.textColor = .systemGreen
            toggleButton.title = "STOP   (space)"
        } else {
            nextFire = nil
            stateLabel.stringValue = "OFF"
            stateLabel.textColor = .systemGray
            toggleButton.title = "START   (space)"
        }
    }

    func adjust(by delta: TimeInterval) {
        interval = max(0.2, ((interval + delta) * 10).rounded() / 10)
        intervalLabel.stringValue = String(format: "%.1fs", interval)
        if running { nextFire = Date().addingTimeInterval(interval) }
    }

    func tick() {
        if let next = nextFire, running, Date() >= next {
            sendEnter()
            nextFire = Date().addingTimeInterval(interval)
        }

        if running, let next = nextFire {
            let r = max(0.0, next.timeIntervalSinceNow)
            countdownLabel.stringValue = String(format: "%.1fs", r)
        } else {
            countdownLabel.stringValue = "—"
        }
        countLabel.stringValue = "\(count)"
        errorsLabel.stringValue = "\(errors)"
        errorsLabel.textColor = errors > 0 ? .systemRed : .labelColor

        if !lastError.isEmpty {
            statusLabel.stringValue = "⚠ \(lastError)"
            statusLabel.textColor = .systemRed
        } else if running {
            statusLabel.stringValue = "running — focus target app to receive Enter"
            statusLabel.textColor = .systemGreen
        } else {
            statusLabel.stringValue = "ready — press START, then focus target app"
            statusLabel.textColor = .secondaryLabelColor
        }
    }

    func sendEnter() {
        if !AXIsProcessTrusted() {
            errors += 1
            lastError = "Accessibility permission missing"
            return
        }
        let src = CGEventSource(stateID: .hidSystemState)
        guard let down = CGEvent(keyboardEventSource: src, virtualKey: 0x24, keyDown: true),
              let up = CGEvent(keyboardEventSource: src, virtualKey: 0x24, keyDown: false) else {
            errors += 1
            lastError = "CGEvent create failed"
            return
        }
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
        count += 1
        lastError = ""
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
