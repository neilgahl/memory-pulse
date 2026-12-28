import Cocoa
import UserNotifications

extension Agent {
    func check(_ title:String,_ flag:Bool,_ y:Int,_ id:Int,_ x:Int = 15,_ width:Int = 303) -> NSButton {
        let b = NSButton(checkboxWithTitle:title,target:self,action:#selector(change(_:)))
        b.state = flag ? .on : .off
        b.tag = id
        b.frame = NSRect(x:x,y:y,width:width,height:21)
        settings.addSubview(b)
        return b
    }
    @objc func showSettings() {
        editing = true
        settings.subviews.forEach { $0.removeFromSuperview() }
        let tabs = NSSegmentedControl(labels:[tr("General","Allgemein"),tr("Menu Bar","Menüleiste"),"Swap"],trackingMode:.selectOne,target:self,action:#selector(changeTab(_:)))
        tabs.segmentDistribution = .fillEqually
        tabs.frame = NSRect(x:14,y:12,width:310,height:28)
        tabs.selectedSegment = tab
        settings.addSubview(tabs)
        switch tab {
        case 0:
            label(tr("Language","Sprache"),61)
            segments(["English","Deutsch"],en ? 0 : 1,56,#selector(languageChanged(_:)),tr("Language","Sprache"))
            label(tr("Refresh interval","Aktualisierung"),101)
            segments(["1 s","2 s","5 s"],Preferences.intervals.firstIndex(of:prefs.interval) ?? 1,96,#selector(intervalChanged(_:)),tr("Refresh","Intervall"))
            label(tr("History (min)","Verlauf (Min.)"),141)
            segments(["2","5","15","30"],Preferences.windows.firstIndex(of:prefs.window) ?? 0,136,#selector(historyChanged(_:)),tr("History","Verlauf"))
            _ = check(tr("Adaptive refresh","Adaptives Messintervall"),prefs.eco != false,188,100)
            label(tr("After 30 s of normal pressure and no swap I/O,","Nach 30 s ohne Swap-Aktivität bei grünem"),218,11,.regular,secondary:true)
            label(tr("check every 8 s while the panel is closed.","Druck misst die App im Hintergrund alle 8 s."),234,11,.regular,secondary:true)
            label(tr("Opening the panel restores your interval.","Beim Öffnen gilt wieder dein Messintervall."),260,11,.regular,secondary:true)
        case 1:
            _ = check(tr("Compact","Kompakt"),prefs.compact == true,49,101,15,144)
            _ = check(tr("Show units","Einheiten"),prefs.units == true,49,102,174,144)
            for (i,field) in prefs.fields.enumerated() {
                let y = 78+22*i
                _ = check(field.title,prefs[field],y,field.rawValue,15,214)
                for delta in [-1,1] {
                    let name = delta < 0 ? tr("Move up","Nach oben") : tr("Move down","Nach unten")
                    let b = NSButton(image:NSImage(systemSymbolName:delta < 0 ? "chevron.up" : "chevron.down",accessibilityDescription:name)!,target:self,action:#selector(moveField(_:)))
                    b.isBordered = false
                    b.controlSize = .small
                    b.frame = NSRect(x:delta < 0 ? 249 : 289,y:y,width:33,height:21)
                    b.tag = (i+1)*delta
                    b.isEnabled = (0..<Field.allCases.count).contains(i+delta)
                    b.toolTip = field.title+" · "+name
                    b.setAccessibilityLabel(b.toolTip!)
                    settings.addSubview(b)
                }
            }
        default:
            _ = check(tr("Sustained swap warning","Bei anhaltendem Swap warnen"),prefs.warnings != false,48,103)
            label(tr("Limit (MB/s)","Grenze (MB/s)"),81)
            segments(["5","10","25","50"],Preferences.limits.firstIndex(of:prefs.limit) ?? 1,76,#selector(limitChanged(_:)),tr("Limit","Grenze"))
            label(tr("60 s average, with ≥ 30 s above half the limit.","60-s-Mittel, mind. 30 s ab der halben Grenze."),106,11,.regular,secondary:true)
            let n = check(tr("macOS notifications","macOS-Mitteilungen"),prefs.notifications == true,127,104)
            n.isEnabled = prefs.warnings != false
            if blocked && prefs.notifications == true {
                label(tr("Check notification settings in macOS.","Mitteilungen in macOS prüfen."),151,11,.medium)
            }
            let resetButton = button(settings,tr("Reset stats","Statistik neu"),nil,#selector(clearStats),228,99)
            resetButton.setFrameOrigin(NSPoint(x:228,y:168))
            resetButton.setAccessibilityLabel(resetButton.title)
            resetButton.toolTip = resetButton.title
            label(tr("Since ","Seit ")+DateFormatter.localizedString(from:tracker.start,dateStyle:.none,timeStyle:.medium),174,12,.semibold)
            for i in 0..<4 {
                label([tr("Total out ↑","Ausgelagert ↑"),tr("Total in ↓","Eingelagert ↓"),tr("Peak out ↑","Spitze ↑"),tr("60 s average ↑","60-s-Mittel ↑")][i],201+24*i,12)
                let v = tag("",201+24*i,12,.medium)
                v.frame = NSRect(x:155,y:201+24*i,width:166,height:18)
                v.alignment = .right
                v.identifier = NSUserInterfaceItemIdentifier("stat"+String(i))
                settings.addSubview(v)
            }
            updateStats()
        }
        let rule = NSBox(frame:NSRect(x:16,y:306,width:306,height:1))
        rule.boxType = .separator
        settings.addSubview(rule)
        button(settings,tr("Reset to Defaults","Zurücksetzen"),nil,#selector(reset),10,153)
        button(settings,tr("Done","Fertig"),nil,#selector(done),230,98)
        panel.contentView = settings
    }
    func updateStats() {
        let values = [detail(tracker.bytesOut),detail(tracker.bytesIn),speed(tracker.peak)+" MB/s",speed(tracker.average)+" MB/s"]
        for v in settings.subviews.compactMap({$0 as? NSTextField}) {
            if let key = v.identifier?.rawValue, key.hasPrefix("stat"),let i = Int(key.dropFirst(4)),values.indices.contains(i) { v.stringValue = values[i] }
        }
    }
    @objc func clearStats() {
        update()
        tracker = SwapTracker()
        tracker.totals(ins:view.history.last?.ins,outs:view.history.last?.outs)
        apply()
        showSettings()
    }
    @objc func changeTab(_ c:NSSegmentedControl) { tab = c.selectedSegment; showSettings() }
    @objc func historyChanged(_ c:NSSegmentedControl) {
        prefs.minutes = Preferences.windows[c.selectedSegment]
        apply()
    }
    @objc func limitChanged(_ c:NSSegmentedControl) {
        prefs.threshold = Preferences.limits[c.selectedSegment]
        tracker.clearWindow()
        apply()
        updateStats()
    }
    @objc func moveField(_ b:NSButton) {
        let index = abs(b.tag)-1
        var fields = prefs.fields
        let target = index+b.tag.signum()
        guard fields.indices.contains(target) else { return }
        fields.swapAt(index,target)
        prefs.order = fields.map { $0.rawValue }
        apply()
        showSettings()
    }
    @objc func change(_ b:NSButton) {
        let on = b.state == .on
        switch b.tag {
        case 100: prefs.eco = on; restartTimer()
        case 101: prefs.compact = on
        case 102: prefs.units = on
        case 103: prefs.warnings = on; tracker.clearWindow()
        case 104:
            prefs.notifications = on
            if on && !testing {
                UNUserNotificationCenter.current().requestAuthorization(options:[.alert]) { _,_ in
                    DispatchQueue.main.async { self.configureAlerts() }
                }
            }
        default: if let field = Field(rawValue:b.tag) { prefs[field] = on }
        }
        apply()
        if b.tag >= 103 { showSettings() }
    }
}
