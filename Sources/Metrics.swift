import Cocoa

let gib = 1073741824.0
func decimal(_ value: Double, _ digits: Int = 1) -> String {
    String(format: "%.*f", digits, value).replacingOccurrences(of: ".", with: en ? "." : ",")
}
func gb(_ value: Double?) -> String {
    guard let v = value else { return "–" }
    return v > 0 && v < gib/20 ? tr("<0.1","<0,1") : decimal(v/gib)
}
func detail(_ value:Double?) -> String {
    guard let v = value else { return "–" }
    if v > 0 && v < gib { return decimal(v/1048576,1)+" MB" }
    return decimal(v/gib,2)+" GB"
}
func readKernel<T>(_ key: String, _ initial: T) -> T? {
    var result = initial
    var size = MemoryLayout<T>.size
    let rc = withUnsafeMutableBytes(of: &result) { sysctlbyname(key, $0.baseAddress, &size, nil, 0) }
    return rc == 0 && size == MemoryLayout<T>.size ? result : nil
}
let host = mach_host_self()
let page = Double(vm_kernel_page_size)
let total = Double(ProcessInfo.processInfo.physicalMemory)
struct Sample {
    let time = ProcessInfo.processInfo.systemUptime
    let pressure = readKernel("kern.memorystatus_vm_pressure_level", Int32(0)) ?? 0
    let swap = readKernel("vm.swapusage", xsw_usage()).map { Double($0.xsu_used) }
    var apps, wired, compressed, cached: Double?
    var used: Double? {
        guard let apps, let wired, let compressed else { return nil }
        return apps + wired + compressed
    }
    var outs, ins: UInt64?
    init() {
        var vm = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: vm)/4)
        let status = withUnsafeMutablePointer(to: &vm) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard status == KERN_SUCCESS else { return }
        wired = Double(vm.wire_count)*page
        compressed = Double(vm.compressor_page_count)*page
        cached = (Double(vm.external_page_count)+Double(vm.purgeable_count))*page
        // Never attribute the residual system-wide accounting gap to apps.
        if vm.internal_page_count >= vm.purgeable_count {
            apps = Double(vm.internal_page_count - vm.purgeable_count)*page
        }
        outs = vm.swapouts
        ins = vm.swapins
    }
    var color: NSColor { PressureChart.color(pressure) }
    var state: String { [1:"Normal",2:tr("Elevated","Erhöht"),4:tr("Critical","Kritisch")][pressure] ?? tr("Unknown","Unbekannt") }
}
func rate(_ current: UInt64?, _ previous: UInt64?, _ dt: Double) -> Double? {
    guard let a = current, let b = previous, a >= b, dt > 0, dt < 12 else { return nil }
    return Double(a-b)*page/1048576/dt
}
func speed(_ x: Double?) -> String {
    guard let n = x else { return "–" }
    return n == 0 ? "0" : (n < 0.1 ? tr("<0.1","<0,1") : decimal(n, n < 10 ? 1 : 0))
}
func testMetrics() {
    let a = Sample()
    Thread.sleep(forTimeInterval: 2)
    let b = Sample()
    print("RAM", gb(b.used), "/", gb(total), "Swap", gb(b.swap), "Druck", b.state, "Out", speed(rate(b.outs,a.outs,b.time-a.time)), "pages", b.outs as Any)
    print("App",detail(b.apps),"Wired",detail(b.wired),"Compressed",detail(b.compressed),"Used",detail(b.used),"Cache",detail(b.cached),"Swap",detail(b.swap))
    precondition(b.swap != nil && b.used != nil && b.pressure != 0 && b.outs != nil)
    precondition(rate(10,10,2) == 0 && rate(1,2,2) == nil && rate(128,0,2) == 64*page/1048576)
    exit(0)
}

class Dashboard: NSView {
    override var isFlipped: Bool { true }
    var warning = false
    var history = [Sample]()
    var incoming, outgoing: Double?
    override var mouseDownCanMoveWindow: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        guard let s = history.last else { return }
        func label(_ text: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat = 12, _ color: NSColor = .secondaryLabelColor, right: Bool = false, bold: Bool = false) {
            let font = right ? NSFont.monospacedDigitSystemFont(ofSize: size, weight: .medium) : NSFont.systemFont(ofSize:size,weight:bold ? .semibold : .regular)
            let t = NSAttributedString(string:text,attributes:[.font:font,.foregroundColor:color])
            t.draw(at:NSPoint(x:right ? x-t.size().width : x,y:y))
        }
        label(tr("Memory Pressure","Speicherdruck"),16,13,14,.labelColor,bold:true)
        label(s.state,322,13,14,.labelColor,right:true)
        s.color.setFill()
        NSBezierPath(ovalIn:NSRect(x:167,y:17,width:9,height:9)).fill()
        PressureChart.draw(history.map { .init(time:$0.time,level:$0.pressure) },
                           in:NSRect(x:16,y:40,width:306,height:32))
        label("−"+String(prefs.window)+tr(" min"," Min."),16,75,10)
        label(tr("Now","Jetzt"),322,75,10,right:true)
        func row(_ name:String,_ val:String,_ y:CGFloat,_ main:Bool = false) {
            label(name,16,y,main ? 14 : 12,main ? .labelColor : .secondaryLabelColor,bold:main)
            label(val,322,y,main ? 14 : 12,.labelColor,right:true)
        }
        row(tr("Memory Used","RAM belegt"),detail(s.used)+" / "+decimal(total/gib,0)+" GB",98,true)
        row(tr("App Memory","App-Speicher"),detail(s.apps),121)
        row(tr("Wired Memory","Reserviert (Wired)"),detail(s.wired),141)
        row(tr("Compressed","Komprimiert"),detail(s.compressed),161)
        row(tr("Cached Files","Cache"),detail(s.cached),181)
        for y in [207,306] {
            NSColor.separatorColor.setFill()
            NSRect(x:16,y:y,width:306,height:1).fill()
        }
        row((warning ? "⚠ " : "")+tr("Swap Used","Swap belegt"),detail(s.swap),220,true)
        row(tr("Swap Out ↑","Ausgelagert ↑"),speed(outgoing)+" MB/s",246)
        row(tr("Swap In ↓","Eingelagert ↓"),speed(incoming)+" MB/s",268)
    }
}
