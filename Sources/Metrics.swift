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
let pageBytes = UInt64(vm_kernel_page_size)
let physicalBytes = ProcessInfo.processInfo.physicalMemory
let page = Double(pageBytes)
let total = Double(physicalBytes)

enum PressureReading {
    typealias Reader = @convention(c) (UnsafeMutablePointer<Int32>) -> Int32
    // Private API. Resolve once, without a hard dependency at launch.
    static let reader: Reader? = {
        guard let handle = dlopen(nil, RTLD_LAZY),
              let symbol = dlsym(handle, "memorystatus_get_level") else { return nil }
        return unsafeBitCast(symbol, to: Reader.self)
    }()

    static func value(_ read: Reader?) -> Int? {
        var level: Int32 = -1
        guard let read, read(&level) == 0, (0...100).contains(level) else { return nil }
        return 100 - Int(level)
    }
}

struct Sample {
    let time = ProcessInfo.processInfo.systemUptime
    let pressure = readKernel("kern.memorystatus_vm_pressure_level", Int32(0)) ?? 0
    let graphValue = PressureReading.value(PressureReading.reader)
    let swap = readKernel("vm.swapusage", xsw_usage()).map { Double($0.xsu_used) }
    var apps, wired, compressed, cached: Double?
    var free, used: Double?

    struct Memory {
        var apps, wired, compressed, cached, free, used: Double?
    }

    static func account(_ vm: vm_statistics64_data_t, physical: UInt64, pageSize: UInt64) -> Memory {
        var result = Memory()
        guard pageSize > 0, physical >= pageSize, physical % pageSize == 0 else { return result }
        let pages = physical / pageSize
        func bytes(_ count: UInt64) -> Double? {
            count <= pages ? Double(count * pageSize) : nil
        }
        let internalPages = UInt64(vm.internal_page_count)
        let purgeable = UInt64(vm.purgeable_count)
        let external = UInt64(vm.external_page_count)
        result.wired = bytes(UInt64(vm.wire_count))
        result.compressed = bytes(UInt64(vm.compressor_page_count))
        if internalPages <= pages && purgeable <= internalPages {
            result.apps = bytes(internalPages - purgeable)
            result.cached = bytes(external + purgeable)
        }
        // Speculative file pages are already included in external pages.
        let free = UInt64(vm.free_count)
        let speculative = UInt64(vm.speculative_count)
        guard free <= pages, speculative <= free, speculative <= external else { return result }
        let available = free - speculative
        result.free = bytes(available)
        // Purgeable pages contribute to both used memory and cached files.
        if external <= pages - available {
            result.used = bytes(pages - available - external)
        }
        return result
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
        guard status == KERN_SUCCESS, Int(count) == MemoryLayout.size(ofValue: vm)/4 else { return }
        let memory = Self.account(vm, physical:physicalBytes, pageSize:pageBytes)
        (apps, wired, compressed) = (memory.apps, memory.wired, memory.compressed)
        (cached, free, used) = (memory.cached, memory.free, memory.used)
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
    // A snapshot with 32 GiB RAM and 16 KiB pages. No user data is needed.
    var vm = vm_statistics64_data_t()
    vm.external_page_count = 146000
    vm.purgeable_count = 4077
    vm.free_count = 3311
    vm.speculative_count = 2000
    vm.internal_page_count = 500000
    func snapshot() -> Sample.Memory { Sample.account(vm,physical:32 << 30,pageSize:16384) }
    let base = snapshot()
    precondition(base.used == 32*gib-147311*16384)
    precondition(base.free == 1311*16384 && base.cached == 150077*16384)
    precondition(base.apps == 495923*16384)
    vm.purgeable_count = 0
    let zero = snapshot()
    precondition(zero.used == base.used && zero.cached == 146000*16384 && zero.apps == 500000*16384)
    let smallPages = Sample.account(vm,physical:8 << 30,pageSize:4096)
    precondition(smallPages.used == 8*gib-147311*4096)
    vm.purgeable_count = 500001
    precondition(snapshot().apps == nil && snapshot().cached == nil)
    vm.free_count = 1999
    precondition(snapshot().free == nil && snapshot().used == nil)
    vm.free_count = 3311
    vm.external_page_count = .max
    precondition(snapshot().used == nil)
    precondition(Sample.account(vm,physical:4096,pageSize:0).used == nil)
    precondition(detail(nil) == "–" && gb(nil) == "–")
    precondition(PressureReading.value(nil) == nil)
    precondition(PressureReading.value { $0.pointee = 68; return 1 } == nil)
    precondition(PressureReading.value { $0.pointee = -1; return 0 } == nil)
    precondition(PressureReading.value { $0.pointee = 101; return 0 } == nil)
    precondition(PressureReading.value { $0.pointee = 68; return 0 } == 32)
    precondition(PressureReading.value { $0.pointee = 0; return 0 } == 100)
    precondition(PressureReading.value { $0.pointee = 100; return 0 } == 0)
    PressureChart.test()
    let a = Sample()
    Thread.sleep(forTimeInterval: 2)
    let b = Sample()
    print("RAM", gb(b.used), "/", gb(total), "Swap", gb(b.swap), "Druck", b.state, "Out", speed(rate(b.outs,a.outs,b.time-a.time)), "pages", b.outs as Any)
    print("App",detail(b.apps),"Wired",detail(b.wired),"Compressed",detail(b.compressed),"Used",detail(b.used),"Cache",detail(b.cached),"Swap",detail(b.swap))
    if let apps = b.apps, let wired = b.wired, let compressed = b.compressed,
       let free = b.free, let used = b.used, let cached = b.cached {
        precondition(used <= total - free && cached >= total - used - free)
        print("Graph", b.graphValue as Any)
        let parts = apps + wired + compressed
        print("Free", detail(free), "Subtotal", detail(parts), "Difference", detail(used-parts))
    }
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
        PressureChart.draw(history.map { .init(time:$0.time,level:$0.pressure,value:$0.graphValue) },
                           in:NSRect(x:16,y:40,width:306,height:32))
        label("−"+String(prefs.window)+tr(" min"," Min."),16,75,10)
        label(tr("Graph value ","Graphenwert ") + (s.graphValue.map(String.init) ?? "–"),130,75,10)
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
