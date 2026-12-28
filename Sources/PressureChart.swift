import Cocoa

struct PressureChart {
    static var duration: TimeInterval { Double(prefs.window * 60) }
    struct Point {
        let time: TimeInterval
        let level: Int32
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
        guard let last = samples.last else { return }
        func x(_ p:Point) -> CGFloat {
            rect.maxX - CGFloat((last.time-p.time)/duration)*rect.width
        }
        func y(_ p:Point) -> CGFloat {
            rect.maxY - (p.level == 4 ? 32 : p.level == 2 ? 21 : 10)
        }

        // Join identical readings. Round only the transition into a new level.
        var runs = [Point]()
        for (index,sample) in samples.enumerated() where sample.level != runs.last?.level {
            if index+1 < samples.count && samples[index+1].time <= last.time-duration { continue }
            runs.append(sample)
        }
        let first = runs[0]
        let start = max(rect.minX,min(rect.maxX-1,x(first)))
        let area = NSBezierPath()
        area.move(to:NSPoint(x:start,y:rect.maxY))
        area.line(to:NSPoint(x:start,y:y(first)))
        var edges = [start]
        for (a,b) in zip(runs,runs.dropFirst()) {
            let end = max(start,x(b))
            let begin = max(start,x(a),end-3)
            area.line(to:NSPoint(x:begin,y:y(a)))
            let mid = (begin+end)/2
            area.curve(to:NSPoint(x:end,y:y(b)),controlPoint1:NSPoint(x:mid,y:y(a)),controlPoint2:NSPoint(x:mid,y:y(b)))
            edges.append(mid)
        }
        area.line(to:NSPoint(x:rect.maxX,y:y(last)))
        area.line(to:NSPoint(x:rect.maxX,y:rect.maxY))
        area.close()
        area.addClip()
        // Paint adjoining runs on pixel boundaries to avoid hairline gaps.
        edges.append(rect.maxX)
        let scale = NSGraphicsContext.current?.cgContext.ctm.a.magnitude ?? 1
        for (i,p) in runs.enumerated() {
            let left = i == 0 ? rect.minX : (edges[i]*scale).rounded()/scale
            let right = (edges[i+1]*scale).rounded()/scale
            guard right > left else { continue }
            color(p.level).setFill()
            NSRect(x:left,y:rect.minY,width:right-left,height:rect.height).fill()
        }
    }
}
