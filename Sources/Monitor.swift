import Cocoa
import UserNotifications

struct SwapTracker {
    struct Slice {
        let end, seconds, rate: Double
    }
    private var slices = [Slice]()
    private var lastAlert = -Double.infinity
    private(set) var warning = false
    private(set) var average: Double?
    private(set) var peak = 0.0
    private(set) var bytesIn: Double?
    private(set) var bytesOut: Double?
    private var initialIn: UInt64?
    private var initialOut: UInt64?
    mutating func totals(ins:UInt64?,outs:UInt64?) {
        guard let ins, let outs else { return }
        if initialIn == nil || ins < initialIn! || outs < initialOut! {
            initialIn = ins
            initialOut = outs
        }
        bytesIn = Double(ins - initialIn!)*page
        bytesOut = Double(outs - initialOut!)*page
    }
    private(set) var quiet = 0.0
    private(set) var start = Date()

    mutating func clearWindow() {
        slices.removeAll()
        average = nil
        warning = false
        quiet = 0
    }
    mutating func add(now:Double,dt:Double,out:Double?,incoming:Double?,normal:Bool,limit:Int) -> Bool {
        guard let out, let incoming, dt > 0, dt < 12 else { clearWindow(); return false }
        peak = max(peak,out)
        quiet = normal && out == 0 && incoming == 0 ? quiet+dt : 0
        slices.append(Slice(end:now,seconds:dt,rate:out))
        while let first = slices.first, first.end <= now-60 { slices.removeFirst() }
        var active = 0.0, duration = 0.0, amount = 0.0
        for part in slices {
            let time = min(part.seconds,part.end-(now-60))
            duration += time
            amount += time*part.rate
            if part.rate >= Double(limit)/2 { active += time }
        }
        guard duration >= 59.999 else { average = nil; return false }
        let mean = amount/duration
        average = mean
        if mean < Double(limit)/2 || active < 15 { warning = false }
        guard !warning, mean >= Double(limit), active >= 30 else { return false }
        warning = true
        guard now-lastAlert >= 300 else { return false }
        lastAlert = now
        return true
    }
    func interval(base:Int,visible:Bool,eco:Bool) -> Double {
        eco && !visible && quiet >= 30 ? 8 : Double(base)
    }
}

extension Agent: UNUserNotificationCenterDelegate {
    func configureAlerts() {
        guard !testing, prefs.notifications == true else { return }
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.getNotificationSettings { status in
            DispatchQueue.main.async {
                self.blocked = status.authorizationStatus != .authorized && status.authorizationStatus != .provisional
                self.refreshSwapPage()
            }
        }
    }
    func userNotificationCenter(_ center:UNUserNotificationCenter,willPresent notification:UNNotification,
                                withCompletionHandler completionHandler:@escaping (UNNotificationPresentationOptions)->Void) {
        completionHandler([.banner,.list])
    }
    func notifySwap() {
        guard !testing, prefs.notifications == true, prefs.warnings != false, let mean = tracker.average else { return }
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = tr("Sustained swap activity","Anhaltende Swap-Aktivität")
        content.body = tr("Average swap-out over 60 seconds","Auslagerung im letzten Minutenmittel")+" · "+decimal(mean)+" MB/s"
        center.add(UNNotificationRequest(identifier:"swap",content:content,trigger:nil)) { error in
            if error != nil { DispatchQueue.main.async { self.blocked = true; self.refreshSwapPage() } }
        }
    }
    func refreshSwapPage() {
        if editing && panel.contentView === settings && tab == 2 { showSettings() }
    }
    @objc func suspend() {
        timer?.invalidate()
        view.history.removeAll()
        tracker.clearWindow()
        view.incoming = nil
        view.outgoing = nil
    }
    @objc func resume() { update(); restartTimer() }
}

func testMonitor() {
    var monitor = SwapTracker()
    func tick(_ t:Int,_ dt:Int,_ out:Double) -> Bool {
        monitor.add(now:Double(t),dt:Double(dt),out:out,incoming:1,normal:true,limit:10)
    }
    for t in 1...60 { precondition(!tick(t,1,t == 10 ? 1000 : 0)) }
    precondition(!monitor.warning)
    monitor.totals(ins:100,outs:200)
    monitor.clearWindow()
    monitor.totals(ins:105,outs:220)
    precondition(monitor.bytesIn == 5*page && monitor.bytesOut == 20*page && !monitor.warning)
    monitor.totals(ins:0,outs:0)
    precondition(monitor.bytesIn == 0 && monitor.bytesOut == 0)
    monitor = SwapTracker()
    for t in stride(from:5,through:55,by:5) { precondition(!tick(t,5,12)) }
    precondition(tick(60,5,12) && monitor.average == 12)
    for t in 61...120 { precondition(!tick(t,1,0)) }
    precondition(!monitor.warning)
    for t in 121...180 { precondition(!tick(t,1,12)) }
    precondition(monitor.warning)
    precondition(!tick(200,20,12) && monitor.average == nil && !monitor.warning)
    for t in 1...30 { _ = monitor.add(now:Double(t),dt:1,out:0,incoming:0,normal:true,limit:10) }
    precondition(monitor.interval(base:1,visible:false,eco:true) == 8)
    precondition(monitor.interval(base:1,visible:true,eco:true) == 1)
    precondition(monitor.interval(base:1,visible:false,eco:false) == 1)
    _ = monitor.add(now:38,dt:8,out:0,incoming:0,normal:false,limit:10)
    precondition(monitor.interval(base:1,visible:false,eco:true) == 1)
    print("Monitor checks passed")
}
