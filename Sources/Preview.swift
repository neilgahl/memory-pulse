import Cocoa
extension Agent {
    func preview() {
        func capture(_ name:String) {
            let v = panel.contentView!
            v.wantsLayer = true
            v.layer?.backgroundColor = NSColor(white:0.16,alpha:1).cgColor
            v.layoutSubtreeIfNeeded()
            let rep = v.bitmapImageRepForCachingDisplay(in:v.bounds)!
            v.cacheDisplay(in:v.bounds,to:rep)
            try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:name+".png"))
        }
        func tap(_ parent:NSView,_ title:String) {
            let b = parent.subviews.compactMap { $0 as? NSButton }.first { $0.title == title }!
            b.performClick(nil)
        }
        toggle()
        update()
        capture("detail-en")
        let aboutButton = view.subviews.compactMap { $0 as? FastTipButton }.first { $0.tipText == "About" }!
        aboutButton.performClick(nil)
        precondition(editing)
        precondition(about.subviews.contains { ($0 as? NSTextField)?.stringValue.contains("Version") == true })
        capture("about-en")
        tap(about,"Done")
        precondition(!editing)
        tap(view,"Settings")
        func checkHelp(_ prefix:String) {
            let help = settings.subviews.compactMap { $0 as? NSImageView }.first!
            let checkbox = settings.subviews.compactMap { $0 as? NSButton }.first { $0.tag == 100 }!
            precondition(help.image != nil && help.toolTip?.hasPrefix(prefix) == true)
            precondition(help.frame.minX > checkbox.frame.maxX && settings.bounds.contains(help.frame))
            precondition(!settings.subviews.contains { ($0 as? NSTextField)?.stringValue.hasPrefix(prefix) == true })
        }
        checkHelp("After 30")
        capture("settings-en")
        func controls() -> [NSSegmentedControl] { settings.subviews.compactMap { $0 as? NSSegmentedControl } }
        func select(_ idx:Int,_ option:Int) {
            let c = controls()[idx]
            c.selectedSegment = option
            _ = c.sendAction(c.action,to:c.target)
        }
        select(2,0)
        precondition(timer?.timeInterval == 1)
        select(2,2)
        precondition(timer?.timeInterval == 5)
        select(3,3)
        precondition(PressureChart.duration == 1800)
        select(0,1)
        capture("menu-en")
        let buttons = settings.subviews.compactMap { $0 as? NSButton }
        let boxes = buttons.filter { $0.frame.width == 214 }
        precondition(boxes.count == 10)
        for box in boxes where box.state == .on { box.performClick(nil) }
        precondition(item.button?.imagePosition == .imageOnly)
        for box in boxes {
            box.performClick(nil)
            precondition(!item.button!.attributedTitle.string.isEmpty)
            box.performClick(nil)
            precondition(item.button?.imagePosition == .imageOnly)
        }
        for box in boxes where [2,4,5,7].contains(box.tag) { box.performClick(nil) }
        tap(settings,"Compact")
        tap(settings,"Show units")
        buttons.first { $0.tag == -2 }!.performClick(nil)
        precondition(prefs.fields.first == .used && prefs.units == true && prefs.compact == true)
        select(0,2)
        capture("swap-en")
        select(1,2)
        precondition(prefs.limit == 25)
        tap(settings,"Reset stats")
        select(0,0)
        select(1,1)
        select(0,1)
        capture("menu-de")
        select(0,2)
        capture("swap-de")
        select(0,0)
        let domain = "local.memory-pulse.test." + UUID().uuidString
        let store = UserDefaults(suiteName:domain)!
        prefs.save(store)
        let saved = Preferences.load(store)
        store.removePersistentDomain(forName:domain)
        precondition(!saved.english && !saved.swap && !saved.ram && !saved.rateShown && saved.interval == 5 && saved[.inRate] && saved[.apps] && saved[.compressed] && saved[.percent])
        precondition(saved.limit == 25 && saved.window == 30 && saved.fields.first == .used)
        checkHelp("Nach 30")
        capture("settings-de")
        tap(settings,"Fertig")
        capture("detail-de")
        view.subviews.compactMap { $0 as? FastTipButton }.first { $0.tipText == "Info" }!.performClick(nil)
        capture("about-de")
        tap(about,"Fertig")
        tap(view,"Einstellungen")
        tap(settings,"Zurücksetzen")
        precondition(prefs.english && prefs.ram && timer?.timeInterval == 2)
        tap(settings,"Done")
        precondition(!editing)
        closePanel()
        suspend()
        precondition(view.history.isEmpty && !tracker.warning && tracker.average == nil)
        resume()
        precondition(view.history.count == 1 && view.outgoing == nil && timer?.isValid == true)
        for t in 1...60 { _ = tracker.add(now:Double(t),dt:1,out:15,incoming:0,normal:true,limit:10) }
        renderStatus()
        precondition(view.warning && item.button!.attributedTitle.string.hasPrefix("⚠"))
        precondition(!blocked)
        print("UI checks passed")
        exit(0)
    }
}
