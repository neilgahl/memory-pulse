import Cocoa

// The system tooltip waits about a second before it appears. These buttons
// show their hint after a short, fixed delay instead, independent of the
// system setting. The native toolTip stays unset so no second, slower tip
// pops up next to this one.
final class FastTipButton: NSButton {
    var tipText = ""
    static let delay: TimeInterval = 0.15
    private var tip: NSWindow?
    private var pending: Timer?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas { removeTrackingArea(area) }
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil))
    }
    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        pending?.invalidate()
        let t = Timer(timeInterval: Self.delay, repeats: false) { [weak self] _ in self?.present() }
        RunLoop.main.add(t, forMode: .common)
        pending = t
    }
    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        hideTip()
    }
    override func mouseDown(with event: NSEvent) {
        hideTip()
        super.mouseDown(with: event)
    }
    func hideTip() {
        pending?.invalidate()
        pending = nil
        tip?.orderOut(nil)
        tip = nil
    }
    private func present() {
        pending = nil
        guard tipText.isEmpty == false, let host = window else { return }
        let label = NSTextField(labelWithString: tipText)
        label.font = .systemFont(ofSize: 11)
        label.textColor = NSColor.white
        label.sizeToFit()
        let box = NSView(frame: NSRect(x: 0, y: 0, width: label.frame.width + 14, height: label.frame.height + 8))
        box.wantsLayer = true
        box.layer?.cornerRadius = 6
        box.layer?.backgroundColor = NSColor(white: 0.1, alpha: 0.92).cgColor
        label.setFrameOrigin(NSPoint(x: 7, y: 4))
        box.addSubview(label)
        let win = NSWindow(contentRect: box.frame, styleMask: .borderless, backing: .buffered, defer: false)
        win.isReleasedWhenClosed = false
        win.level = .popUpMenu
        win.ignoresMouseEvents = true
        win.backgroundColor = .clear
        win.contentView = box
        let screen = host.convertToScreen(bounds)
        let visible = host.screen?.visibleFrame ?? screen
        let origin = screen.minY - box.frame.height - 6 >= visible.minY
            ? NSPoint(x: screen.midX - box.frame.width / 2, y: screen.minY - box.frame.height - 6)
            : NSPoint(x: screen.midX - box.frame.width / 2, y: screen.maxY + 6)
        win.setFrameOrigin(origin)
        win.orderFrontRegardless()
        tip = win
    }
}