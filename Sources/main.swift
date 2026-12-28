import Cocoa

class Sheet: NSView {
    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { true }
}
class Agent: NSObject, NSApplicationDelegate {
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let panel = NSPanel(contentRect:NSRect(x:0,y:0,width:338,height:354),styleMask:[.titled,.fullSizeContentView,.nonactivatingPanel],backing:.buffered,defer:false)
    let view = Dashboard(frame:NSRect(x:0,y:0,width:338,height:354))
    let settings = Sheet(frame:NSRect(x:0,y:0,width:338,height:354))
    let about = Sheet(frame:NSRect(x:0,y:0,width:338,height:354))
    var tracker = SwapTracker()
    var tab = 0
    var blocked = false
    var monitor: Any?
    var timer: Timer?
    var pinned = false
    var editing = false
    var lastPressure: Int32?
    let testing = CommandLine.arguments.contains("--preview")
    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
        panel.contentView = view
        item.button?.target = self
        item.button?.action = #selector(toggle)
        if testing { prefs = Preferences() }
        let events = NSWorkspace.shared.notificationCenter
        events.addObserver(self,selector:#selector(suspend),name:NSWorkspace.willSleepNotification,object:nil)
        events.addObserver(self,selector:#selector(resume),name:NSWorkspace.didWakeNotification,object:nil)
        configureAlerts()
        footer()
        update()
        restartTimer()
        if testing { preview() }
    }
    func restartTimer() {
        let seconds = tracker.interval(base:prefs.interval,visible:panel.isVisible,eco:prefs.eco != false)
        if timer?.isValid == true && timer?.timeInterval == seconds { return }
        timer?.invalidate()
        let t = Timer(timeInterval:seconds,repeats:true) { [weak self] _ in self?.update() }
        t.tolerance = seconds / 10
        RunLoop.main.add(t,forMode:.common)
        timer = t
    }
    @discardableResult
    func button(_ parent:NSView,_ title:String,_ symbol:String?,_ action:Selector,_ x:Int,_ width:Int,iconOnly:Bool=false) -> NSButton {
        let b = FastTipButton(title:iconOnly ? "" : title,target:self,action:action)
        b.controlSize = .small
        b.bezelStyle = .rounded
        if let symbol {
            b.image = NSImage(systemSymbolName:symbol,accessibilityDescription:title)
            b.imagePosition = iconOnly ? .imageOnly : .imageLeading
        }
        b.setAccessibilityLabel(title)
        b.tipText = title
        b.frame = NSRect(x:x,y:316,width:width,height:28)
        parent.addSubview(b)
        return b
    }
    func hideTips() {
        for parent in [view,settings,about] {
            for sub in parent.subviews { (sub as? FastTipButton)?.hideTip() }
        }
    }
    func footer() {
        view.subviews.forEach { $0.removeFromSuperview() }
        button(view,tr("Settings","Einstellungen"),"gearshape",#selector(showSettings),10,122)
        button(view,pinned ? tr("Unpin","Lösen") : tr("Pin","Anheften"),pinned ? "pin.fill" : "pin",#selector(pin),134,32,iconOnly:true)
        button(view,tr("Activity Monitor","Aktivitätsanzeige"),"waveform.path.ecg",#selector(activity),168,32,iconOnly:true)
        button(view,tr("About","Info"),"info.circle",#selector(showAbout),202,32,iconOnly:true)
        button(view,tr("Quit","Beenden"),nil,#selector(quit),236,92)
    }
    func tag(_ text:String,_ y:Int,_ size:CGFloat=13,_ weight:NSFont.Weight = .regular,secondary:Bool=false) -> NSTextField {
        let t = NSTextField(labelWithString:text)
        t.font = .systemFont(ofSize:size,weight:weight)
        t.textColor = secondary ? .secondaryLabelColor : .labelColor
        t.sizeToFit()
        t.setFrameOrigin(NSPoint(x:16,y:y))
        return t
    }
    func label(_ text:String,_ y:Int,_ size:CGFloat=13,_ weight:NSFont.Weight = .regular,secondary:Bool=false) {
        settings.addSubview(tag(text,y,size,weight,secondary:secondary))
    }
    func segments(_ choices:[String],_ index:Int,_ y:Int,_ action:Selector,_ name:String) {
        let c = NSSegmentedControl(labels:choices,trackingMode:.selectOne,target:self,action:action)
        c.frame = NSRect(x:139,y:y,width:183,height:26)
        c.segmentDistribution = .fillEqually
        c.selectedSegment = index
        c.setAccessibilityLabel(name)
        settings.addSubview(c)
    }
    func apply() {
        if !testing { prefs.save() }
        footer()
        renderStatus()
        view.needsDisplay = true
    }
    @objc func languageChanged(_ c:NSSegmentedControl) {
        prefs.english = c.selectedSegment == 0
        apply()
        showSettings()
    }
    @objc func intervalChanged(_ c:NSSegmentedControl) {
        guard Preferences.intervals.indices.contains(c.selectedSegment) else { return }
        prefs.interval = Preferences.intervals[c.selectedSegment]
        restartTimer()
        apply()
    }
    @objc func reset() {
        prefs = Preferences()
        tracker.clearWindow()
        tab = 0
        restartTimer()
        apply()
        showSettings()
    }
    @objc func done() {
        hideTips()
        editing = false
        panel.contentView = view
        view.needsDisplay = true
    }
    @objc func showAbout() {
        hideTips()
        editing = true
        about.subviews.forEach { $0.removeFromSuperview() }
        let info = Bundle.main.infoDictionary
        let name = info?["CFBundleName"] as? String ?? "Memory Pulse"
        let short = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        if let url = Bundle.main.url(forResource:"AppIcon",withExtension:"icns"), let icon = NSImage(contentsOf:url) {
            icon.size = NSSize(width:64,height:64)
            let iv = NSImageView(frame:NSRect(x:16,y:16,width:64,height:64))
            iv.image = icon
            about.addSubview(iv)
        }
        for (t,y,size,weight,sec) in [(name,24,17 as CGFloat,NSFont.Weight.semibold,false),("Version "+short+" ("+"Build"+" "+build+")",52,13 as CGFloat,NSFont.Weight.regular,false)] {
            let t2 = tag(t,y,size,weight,secondary:sec)
            t2.setFrameOrigin(NSPoint(x:92,y:y))
            about.addSubview(t2)
        }
        for y in [106,306] {
            let rule = NSBox(frame:NSRect(x:16,y:y,width:306,height:1))
            rule.boxType = .separator
            about.addSubview(rule)
        }
        about.addSubview(tag(tr("Memory pressure in the menu bar.","Speicherdruck in der Menüleiste."),118))
        about.addSubview(tag(tr("Data: host_statistics64, vm.swapusage","Daten: host_statistics64, vm.swapusage"),146,11,.regular,secondary:true))
        about.addSubview(tag("+ kern.memorystatus_vm_pressure_level",164,11,.regular,secondary:true))
        about.addSubview(tag("+ memorystatus_get_level",182,11,.regular,secondary:true))
        about.addSubview(tag(tr("Derived values may differ from Activity Monitor.","Abweichungen zur Aktivitätsanzeige sind möglich."),210,11,.regular,secondary:true))
        if let copyright = info?["NSHumanReadableCopyright"] as? String {
            about.addSubview(tag(copyright,278,11,.regular,secondary:true))
        }
        button(about,tr("Done","Fertig"),nil,#selector(done),230,98)
        panel.contentView = about
    }
    @objc func pin() { pinned.toggle(); footer() }
    @objc func activity() { NSWorkspace.shared.open(URL(fileURLWithPath:"/System/Applications/Utilities/Activity Monitor.app")) }
    @objc func quit() { NSApp.terminate(nil) }
    func closePanel() {
        hideTips()
        panel.orderOut(nil)
        if let m = monitor { NSEvent.removeMonitor(m); monitor = nil }
        if editing { done() }
        tab = 0
        restartTimer()
    }
    @objc func toggle() {
        if panel.isVisible { closePanel(); return }
        guard let w = item.button?.window, let screen = w.screen else { return }
        let f = screen.visibleFrame
        panel.setFrameTopLeftPoint(NSPoint(x:max(f.minX+5,min(f.maxX-343,w.frame.midX-169)),y:f.maxY-5))
        view.needsDisplay = true
        panel.orderFrontRegardless()
        if let latest = view.history.last, ProcessInfo.processInfo.systemUptime-latest.time >= Double(prefs.interval) { update() }
        restartTimer()
        monitor = NSEvent.addGlobalMonitorForEvents(matching:[.leftMouseDown,.rightMouseDown]) { [weak self] _ in
            if let self, !self.pinned { self.closePanel() }
        }
    }
    func update() {
        let s = Sample()
        tracker.totals(ins:s.ins,outs:s.outs)
        if let prev = view.history.last {
            let dt = s.time-prev.time
            view.outgoing = rate(s.outs,prev.outs,dt)
            view.incoming = rate(s.ins,prev.ins,dt)
            if tracker.add(now:s.time,dt:dt,out:view.outgoing,incoming:view.incoming,normal:s.pressure == 1,limit:prefs.limit) { notifySwap() }
            if dt >= 12 { view.history.removeAll() }
        }
        view.history.append(s)
        // Keep the reading in force at the left edge, even between ticks.
        while view.history.count > 1 && s.time-view.history[1].time >= 1800 {
            view.history.removeFirst()
        }
        restartTimer()
        if editing && tab == 2 && panel.contentView === settings { updateStats() }
        if panel.isVisible && !editing { view.needsDisplay = true }
        renderStatus()
    }
    func renderStatus() {
        guard let s = view.history.last, let b = item.button else { return }
        if lastPressure != s.pressure {
            let color = s.color
            b.image = NSImage(size:NSSize(width:12,height:12),flipped:false) { _ in
                color.setFill()
                NSBezierPath(ovalIn:NSRect(x:1,y:2,width:8,height:8)).fill()
                return true
            }
            lastPressure = s.pressure
        }
        view.warning = tracker.warning && prefs.warnings != false
        let text = (view.warning ? "⚠ " : "") + prefs.menuText(s,out:view.outgoing,incoming:view.incoming)
        if b.attributedTitle.string != text {
            b.attributedTitle = NSAttributedString(string:text,attributes:[.font:NSFont.monospacedDigitSystemFont(ofSize:11,weight:.medium)])
        }
        let position:NSControl.ImagePosition = text.isEmpty ? .imageOnly : .imageLeading
        if b.imagePosition != position { b.imagePosition = position }
        let tip = (view.warning ? tr("Sustained swap activity","Anhaltende Swap-Aktivität")+"\n" : "")+"Memory Pulse · "+tr("Memory pressure","Speicherdruck")+" · "+s.state+"\nRAM "+gb(s.used)+" GB · Swap "+gb(s.swap)+" GB · ↑ "+speed(view.outgoing)+" MB/s · ↓ "+speed(view.incoming)+" MB/s"
        if b.toolTip != tip { b.toolTip = tip; b.setAccessibilityLabel(tip) }
    }
}
if CommandLine.arguments.contains("--test") { testMonitor(); testMetrics() }
let app = NSApplication.shared
let agent = Agent()
app.delegate = agent
app.setActivationPolicy(.accessory)
app.run()
