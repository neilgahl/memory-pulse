import Cocoa

struct PressureChart {
    static var duration: TimeInterval { Double(prefs.window * 60) }
    struct Point {
        let time: TimeInterval
        let level: Int32
        let value: Int?
    }
    static func color(_ level: Int32) -> NSColor {
        switch level {
        case 1: return .systemGreen
        case 2: return .systemYellow
        case 4: return .systemRed
        default: return .systemGray
        }
    }

    static func draw(_ samples:[Point], in rect:NSRect) {
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        let clip = NSBezierPath(roundedRect:rect,xRadius:4,yRadius:4)
        clip.addClip()
        NSColor.quaternaryLabelColor.setFill()
        rect.fill()
        let scale = NSGraphicsContext.current?.cgContext.ctm.a.magnitude ?? 1
        let width = Int((rect.width * scale).rounded())
        let pixels = columns(samples, seconds:duration, width:width)
        for (index, point) in pixels.enumerated() {
            guard let point, let value = point.value else { continue }
            let height = rect.height * CGFloat(value) / 100
            color(point.level).setFill()
            NSRect(x:rect.minX + CGFloat(index)/scale, y:rect.maxY-height,
                   width:1/scale, height:height).fill()
        }
    }

    // Hold each reading until the next tick. Retain the peak and its own
    // kernel color when several readings land in the same display pixel.
    static func columns(_ samples:[Point], seconds:TimeInterval, width:Int) -> [Point?] {
        guard let last = samples.last, width > 0, seconds > 0 else { return [] }
        let start = last.time - seconds
        var pixels = [Point?](repeating:nil, count:width)
        func column(_ time:TimeInterval) -> Int {
            min(width-1, Int(max(0, time-start) / seconds * Double(width)))
        }
        for (i,p) in samples.enumerated() {
            guard let value = p.value else { continue }
            let next = i+1 < samples.count ? samples[i+1].time : last.time
            guard next > start else { continue }
            let left = column(p.time)
            let end = next-p.time >= 12 ? left+1 : max(left+1, column(next))
            for x in left..<end where value >= (pixels[x]?.value ?? -1) {
                pixels[x] = p
            }
        }
        return pixels
    }

    static func test() {
        for step in [1.0,2.0,5.0] {
            let points = [Point(time:0,level:1,value:32), Point(time:step,level:1,value:65),
                          Point(time:2*step,level:2,value:65), Point(time:3*step,level:4,value:nil)]
            let pixels = columns(points,seconds:3*step,width:12)
            precondition(pixels[0]?.value == 32 && pixels[4]?.value == 65)
            precondition(pixels[4]?.level == 1 && pixels[8]?.level == 2 && pixels[11] == nil)
            precondition(columns(points,seconds:1800,width:20)[19]?.value == 65)
            precondition(columns(points,seconds:step,width:12)[0]?.level == 2)
        }
        let spike = [Point(time:0,level:1,value:20), Point(time:1,level:2,value:75),
                     Point(time:2,level:1,value:24)]
        let peak = columns(spike,seconds:1800,width:306)[305]
        precondition(peak?.value == 75 && peak?.level == 2)
        let gap = [Point(time:0,level:1,value:32), Point(time:15,level:1,value:31)]
        precondition(columns(gap,seconds:15,width:15)[7] == nil)
        precondition(color(3) == .systemGray)
    }
}
