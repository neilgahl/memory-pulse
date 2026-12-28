import Cocoa
struct Preferences: Codable {
    static let key = "display.v1"
    static let intervals = [1,2,5]
    var english = true
    var interval = 2
    var ram = true
    var swap = true
    var rateShown = true
    var extras: Set<Int>?
    var eco, compact, units, notifications, warnings: Bool?
    var minutes, threshold: Int?
    var order: [Int]?
    static func load(_ store: UserDefaults = .standard) -> Preferences {
        guard let data = store.data(forKey:key),
              let value = try? JSONDecoder().decode(Self.self,from:data),
              intervals.contains(value.interval) else { return Self() }
        return value
    }
    func save(_ store: UserDefaults = .standard) {
        store.set(try? JSONEncoder().encode(self), forKey:Self.key)
    }
}
var prefs = Preferences.load()
var en: Bool { prefs.english }
func tr(_ english:String,_ german:String) -> String { en ? english : german }

enum Field: Int, CaseIterable {
    case used, swap, percent, outRate, apps, inRate, wired, compressed, cache, pressure
    var title: String {
        switch self {
        case .used: return tr("Memory used","RAM belegt")
        case .swap: return tr("Swap used","Swap belegt")
        case .percent: return tr("Memory used (%)","RAM belegt (%)")
        case .outRate: return tr("Swap out ↑","Auslagerung ↑")
        case .apps: return tr("App memory","App-Speicher")
        case .inRate: return tr("Swap in ↓","Einlagerung ↓")
        case .wired: return tr("Wired memory","Reserviert (Wired)")
        case .compressed: return tr("Compressed","Komprimiert")
        case .cache: return tr("Cached files","Cache")
        case .pressure: return tr("Pressure level","Druckstufe")
        }
    }
}
extension Preferences {
    subscript(field:Field) -> Bool {
        get {
            switch field {
            case .used: return ram
            case .swap: return swap
            case .outRate: return rateShown
            default: return extras?.contains(field.rawValue) ?? false
            }
        }
        set {
            switch field {
            case .used: ram = newValue
            case .swap: swap = newValue
            case .outRate: rateShown = newValue
            default:
                var set = extras ?? []
                if newValue { set.insert(field.rawValue) } else { set.remove(field.rawValue) }
                extras = set
            }
        }
    }
}

extension Preferences {
    static let windows = [2,5,15,30]
    static let limits = [5,10,25,50]
    var window: Int { Self.windows.contains(minutes ?? 0) ? minutes! : 2 }
    var limit: Int { Self.limits.contains(threshold ?? 0) ? threshold! : 10 }
    var fields: [Field] {
        let custom = (order ?? []).compactMap(Field.init(rawValue:))
        if custom.count == Field.allCases.count && Set(custom).count == custom.count { return custom }
        return [.pressure,.used,.percent,.apps,.wired,.compressed,.cache,.swap,.outRate,.inRate]
    }
    func menuText(_ s:Sample, out:Double?, incoming:Double?) -> String {
        let isShort = compact == true
        let mem = units == true ? " GB" : ""
        let rateUnit = units == true ? " MB/s" : ""
        func value(_ label:String,_ short:String,_ bytes:Double?) -> String {
            (isShort ? short : label+" ")+gb(bytes)+mem
        }
        let parts = fields.filter { self[$0] }.map { field -> String in
            switch field {
            case .used: return value("RAM","R",s.used)
            case .apps: return value("App","A",s.apps)
            case .wired: return value("W","W",s.wired)
            case .cache: return value("Cache","F",s.cached)
            case .compressed: return value(tr("Comp","Komp"),"C",s.compressed)
            case .swap: return value("Swap","S",s.swap)
            case .pressure: return s.state
            case .percent: return s.used.map { decimal($0/total*100,0)+"%" } ?? "–%"
            case .outRate: return "↑"+speed(out)+rateUnit
            case .inRate: return "↓"+speed(incoming)+rateUnit
            }
        }
        return parts.joined(separator:isShort ? " " : "  ")
    }
}
