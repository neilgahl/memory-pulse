import Cocoa
func rgb(_ hex:Int, _ alpha:CGFloat = 1) -> NSColor {
    NSColor(srgbRed:CGFloat(hex >> 16)/255, green:CGFloat((hex >> 8) & 255)/255, blue:CGFloat(hex & 255)/255, alpha:alpha)
}
func render(_ pixels:Int) -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:pixels,pixelsHigh:pixels,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep:bitmap)!
    NSGraphicsContext.current = context
    let scale = CGFloat(pixels)/1024
    context.cgContext.scaleBy(x:scale,y:scale)
    let square = NSRect(x:100,y:100,width:824,height:824)
    let tile = NSBezierPath(roundedRect:square,xRadius:188,yRadius:188)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = rgb(0x001535,0.38)
    shadow.shadowOffset = NSSize(width:0,height:-13*scale)
    shadow.shadowBlurRadius = 21*scale
    shadow.set()
    rgb(0x101C43).setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    tile.addClip()
    NSGradient(colors:[rgb(0x101734),rgb(0x123B78),rgb(0x1B78C1)])!.draw(in:square,angle:68)
    NSGradient(colors:[rgb(0x00F3D0,0.35),rgb(0x02BBBB,0)])!.draw(in:square,relativeCenterPosition:NSPoint(x:0.87,y:-0.8))
    if pixels >= 64 {
        let grid = NSBezierPath()
        for v in stride(from:212,through:812,by:100) {
            grid.move(to:NSPoint(x:v,y:100)); grid.line(to:NSPoint(x:v,y:924))
            grid.move(to:NSPoint(x:100,y:v)); grid.line(to:NSPoint(x:924,y:v))
        }
        grid.lineWidth = 3
        rgb(0xC6F9FF,0.10).setStroke()
        grid.stroke()
    }
    let wave = NSBezierPath()
    wave.move(to:NSPoint(x:199,y:468))
    for (x,y) in [(306,468),(411,718),(516,315),(617,607),(681,468),(818,468)] {
        wave.line(to:NSPoint(x:x,y:y))
    }
    wave.lineJoinStyle = .round
    wave.lineCapStyle = .round
    wave.lineWidth = pixels <= 32 ? 80 : 65
    NSGraphicsContext.saveGraphicsState()
    let glow = NSShadow()
    glow.shadowColor = rgb(0x00FFDC,0.7)
    glow.shadowBlurRadius = 38*scale
    glow.shadowOffset = .zero
    glow.set()
    rgb(0x51FFDF).setStroke()
    wave.stroke()
    NSGraphicsContext.restoreGraphicsState()
    rgb(0xB4FFED).setStroke()
    wave.stroke()
    let dot = NSBezierPath(ovalIn:NSRect(x:767,y:417,width:102,height:102))
    rgb(0xF5FFFD).setFill()
    dot.fill()
    rgb(0xC0F2FF,0.33).setStroke()
    tile.lineWidth = 12
    tile.stroke()
    NSGraphicsContext.restoreGraphicsState()
    return bitmap.representation(using:.png,properties:[:])!
}
for n in [16,32,128,256,512] {
    for factor in [1,2] {
        let name = "icon_\(n)x\(n)" + (factor == 2 ? "@2x" : "") + ".png"
        try render(n*factor).write(to:URL(fileURLWithPath:CommandLine.arguments[1]).appendingPathComponent(name))
    }
}
