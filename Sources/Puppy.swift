import AppKit

func color(_ rgb: Int, _ alpha: Double = 1) -> NSColor {
    NSColor(srgbRed: Double(rgb >> 16)/255, green: Double(rgb >> 8 & 255)/255,
            blue: Double(rgb & 255)/255, alpha: alpha)
}

func oval(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ fill: NSColor, _ angle: Double = 0) {
    let c = NSGraphicsContext.current!.cgContext
    c.saveGState()
    c.translateBy(x: x, y: y)
    c.rotate(by: angle)
    c.setFillColor(fill.cgColor)
    c.fillEllipse(in: CGRect(x: -w/2, y: -h/2, width: w, height: h))
    c.restoreGState()
}

func line(_ a: CGPoint, _ b: CGPoint, _ width: Double, _ ink: NSColor, via: CGPoint? = nil) {
    let c = NSGraphicsContext.current!.cgContext
    c.setStrokeColor(ink.cgColor)
    c.setLineWidth(width)
    c.setLineCap(.round)
    c.move(to: a)
    if let via { c.addQuadCurve(to: b, control: via) } else { c.addLine(to: b) }
    c.strokePath()
}

struct Puppy {
    var heading = 0.0  // clockwise in flipped canvas coordinates
    var phase = 0.0
    var run = 0.0
    var rest = 0.0
    var time = 0.0
    var pounce = 0.0

    var sit = 0.0
    var waiting = 0.0

    func draw() {
        let fur = color(0xE49B44), cream = color(0xFFE4B3), ear = color(0xB76828)
        let ink = color(0x291B1B)
        let dx = cos(heading), dy = sin(heading), side = abs(dx)
        let breath = sin(time * 3)
        let sign = dx < 0 ? -1.0 : 1.0
        let jump = (1 + sin(phase-0.4))*0.5*run
        let lift = 7 * jump + pounce * 4
        let stretch = 2*sin(phase)*run
        let hx = dx*(17+stretch-10*sit)
        let hy = (dy*12-7)*(1-sit) - 16*sit + rest*13 - lift + breath
        let bx = -dx*(11+stretch), by = -dy*9*(1-sit) + rest*8 + sit*6 - lift
        let wag = sin(time * 12) * (1-rest)
        let tx = -dx * 29, ty = by - 4 - dy * 7
        let tip = CGPoint(x: tx - dx * (9 + wag*4) + dy*wag*9 + max(0,-dy)*8 - sign*sit*10,
                          y: ty - (17 + wag*5)*(1-rest) + 6*rest + max(0,-dy)*9 + sit*(12-wag*4))
        let root = CGPoint(x: tx + dx*6, y: ty+6)
        let bend = CGPoint(x: tip.x - dx * 6, y: ty - 2 + sit*14)
        let c = NSGraphicsContext.current!.cgContext
        let beat = waiting.truncatingRemainder(dividingBy: 5.6)
        func pulse(_ center: Double, _ width: Double) -> Double {
            let t = min(1,abs(beat-center)/width)
            return (1+cos(t * .pi))*0.5
        }
        let paw = sit * pulse(3.4,0.62)
        let tilt = sign*sit*(0.27*pulse(1.4,0.85)-0.15*pulse(4.4,0.68))
        oval(0, 19, 61 - jump*8, 10, color(0x321F36, 0.14))
        oval(0, 19, 47, 6, color(0x321F36, 0.09))

        // Paint the complete silhouette before the colored layers to keep a single sticker edge.
        for outline in [true, false] {
            let pad = outline ? 4.4 : 0
            func blob(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ paint: NSColor, _ angle: Double = 0) {
                oval(x,y,w+pad,h+pad,outline ? .white : paint,angle)
            }
            func tail() {
                line(root, tip, 10+pad, outline ? .white : fur, via: bend)
                blob(tip.x, tip.y, 11, 13, cream, -dx*0.6)
            }
            if dy >= 0 { tail() }
            func leg(_ front: Double, _ lane: Double) {
                let offset = phase + lane*0.53 + (front < 0 ? 3.45 : 0)
                let reach = sin(offset)*run
                let tuck = max(0,cos(offset))*run
                let x = dx*(front*15 + reach*11 + rest*7) + lane*dy*10
                let y = 13 + front*dy*7 - lane*dx*3 - lift*0.65 - tuck*7
                let up = front > 0 && lane*dx > 0 ? paw : 0
                let seatX = front > 0 ? dx*11 + lane*6.7 + sign*up*9 : bx + lane*10
                let seatY = front > 0 ? 12.5 : 13.5
                let paint = lane*dx > 0 && sit < 0.5 ? ear : fur
                blob(x*(1-sit)+seatX*sit,y*(1-sit)+seatY*sit-up*10,
                     13+rest*6,17-rest*7,paint,-reach*0.85*dx+sign*up*0.8)
            }
            for lane in [-1.0,1.0] {
                leg(-1,lane)
                if sit < 0.1 { leg(1,lane) }
            }
            blob(bx,by,35 + 14*side*(1-sit),34-rest*7 + breath,fur,dx*dy*0.6)
            blob(0,by+3-sit*7,35,29-rest*7+sit*9,fur)
            if sit >= 0.1 {
                blob(dx*6,6,20*sit,22*sit,cream)
                for lane in [-1.0,1.0] { leg(1,lane) }
            }
            c.saveGState()
            c.translateBy(x:hx,y:hy)
            c.rotate(by:tilt)
            c.translateBy(x:-hx,y:-hy)
            let face = dx*(1-sit) + sign*0.46*sit
            blob(hx,hy,39,37-rest*5,fur)
            if dy < -0.70 { tail() }
            let facing = dy > -0.70
            let mx = hx + face*13, my = hy + 7 + dy*4
            if facing {
                blob(mx,my,20,14,cream)
                if !outline {
                    if run > 0.3 && dy > 0.1 {
                        oval(mx+face*2,my+6,6,8,color(0xF78379))
                    }
                    for s in [-1.0,1.0] {
                        if s*face > 0.86 { continue }
                        let x = hx + face*12 + s*(7.5 - abs(face)*2)
                        let y = my - 8
                        if rest > 0.5 || time.truncatingRemainder(dividingBy: 4.1) < 0.12 {
                            line(.init(x:x-2.6,y:y),.init(x:x+2.6,y:y),1.5,ink,via:.init(x:x,y:y+3))
                        } else {
                            oval(x,y,4.5,6.1,ink)
                            oval(x-0.6,y-1,1.5,1.7,.white)
                            oval(x+s*2,y+5,5,2.5,color(0xF18A68,0.8))
                        }
                    }
                    oval(mx+face*4,my-1,7.8,5.7,ink)
                    oval(mx+face*4-1,my-2,2.6,1.2,color(0x997C69))
                }
            }
            for s in [-1.0,1.0] where s*face < 0.68 || !facing {
                let flap = sin(phase-1.2)*run
                let ex = hx + s*(17 - abs(face)*8 + sit*6.5) - face*(5+flap*2)*(1-sit)
                blob(ex,hy-1-flap*3,12,22,ear,-s*0.36 + face*(0.48+flap*0.3))
            }
            c.restoreGState()
            if dy < 0 && dy >= -0.70 { tail() }
        }
        if rest > 0.85 {
            for i in 0...1 {
                let t = (time*0.58 + Double(i)*0.5).truncatingRemainder(dividingBy:1)
                let x = -dx*9 + 4*sin(t*4), y = -12 - t*24, w = 5+t*3
                let a = sin(t * .pi)
                let points = [CGPoint(x:x,y:y),CGPoint(x:x+w,y:y),CGPoint(x:x,y:y+w),CGPoint(x:x+w,y:y+w)]
                for stroke in [3.5,1.8] {
                    for k in 0..<3 { line(points[k],points[k+1],stroke,color(stroke>2 ? 0xffffff : 0x51372B,a)) }
                }
            }
        }
    }
}

func drawBall(_ click: Double) {
    if click < 1 {
        for i in 0..<8 {
            let a = Double(i) * .pi/4
            func point(_ r: Double) -> CGPoint { .init(x:r*cos(a),y:r*sin(a)) }
            line(point(9+10*click), point(15+13*click),3.6,color(0x2185FF,1-click))
        }
    }
    let d = 14 - max(0,1-click*4)*3
    oval(0,1,d+2,d+2,color(0,0.2))
    oval(0,0,d,d,.white)
    oval(0,0,d-3,d-3,color(0x22232B))
    oval(-1.6,-2,3,2,color(0x595B63))
}
