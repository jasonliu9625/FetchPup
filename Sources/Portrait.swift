import AppKit

extension Puppy {
    // Local head coordinates rotate with the dog's gaze and listening pose.
    func drawPortrait(face f: Double, dy: Double, outline: Bool, fur: NSColor,
                      border: NSColor, curious: Double, happy: Double) {
        let snow = breed == .samoyed
        let ink = color(0x27232B), silver = color(0xF8F6EE)
        let c = NSGraphicsContext.current!.cgContext
        let pad = outline ? (snow ? 2.8 : 4.4) : 0
        let looking = dy > -0.66
        let profile = abs(f)
        let flap = run * (0.5 + 0.5*sin(phase-1))
        func fill(_ path: CGPath, _ paint: NSColor) {
            c.addPath(path)
            c.setFillColor((outline ? border : paint).cgColor)
            if outline {
                c.setLineJoin(.round)
                c.setStrokeColor(border.cgColor)
                c.setLineWidth(pad)
                c.drawPath(using:.fillStroke)
            } else { c.fillPath() }
        }
        func spot(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ paint:NSColor,_ a:Double=0) {
            oval(x,y,w+pad,h+pad,outline ? border : paint,a)
        }
        func ear(_ s:Double) {
            c.saveGState()
            c.translateBy(x:s*(14-3*profile)-f*4,y:-11+rest*4)
            c.scaleBy(x:s,y:1)
            c.rotate(by:flap*0.38 + (s*f<0 ? curious*0.25 : 0) + rest*0.35)
            let path = CGMutablePath()
            if snow {
                path.move(to:.init(x:-9,y:0))
                path.addCurve(to:.init(x:2,y:-15),control1:.init(x:-7,y:-7),control2:.init(x:-2,y:-15))
                path.addCurve(to:.init(x:7,y:4),control1:.init(x:7,y:-15),control2:.init(x:8,y:-4))
                path.closeSubpath()
                fill(path,fur)
                if !outline { oval(2,-6,6.5,10,color(0xFFBEAE),0.18) }
            } else {
                path.move(to:.init(x:-9,y:-4))
                path.addCurve(to:.init(x:9,y:0),control1:.init(x:0,y:-13),control2:.init(x:9,y:-7))
                path.addCurve(to:.init(x:3,y:12),control1:.init(x:9,y:6),control2:.init(x:6,y:12))
                path.addCurve(to:.init(x:-9,y:-4),control1:.init(x:-2,y:12),control2:.init(x:0,y:2))
                fill(path,color(0x353B48))
            }
            c.restoreGState()
        }
        for s in [-1.0,1.0] where snow || (looking && s*f>0.55) { ear(s) }
        if snow {
            spot(0,0,42,38-rest*5,fur)
            for s in [-1.0,1.0] {
                spot(s*11,6,24,21-rest*3,fur)
            }
        } else {
            let box = CGRect(x:-19,y:-18+rest*3,width:38,height:35-rest*4)
            fill(CGPath(roundedRect:box,cornerWidth:14,cornerHeight:14,transform:nil),fur)
            for s in [-1.0,1.0] where !looking || s*f<=0.55 { ear(s) }
        }
        guard looking else { return }
        let mx = f*12, my = 6+dy*2
        if snow {
            spot(mx,my,20,16,fur)
        } else {
            // Drooping beard with a pair of rounded whisker pads.
            spot(mx,my+6-rest*3,17,16-rest*4,silver)
            for s in [-1.0,1.0] {
                spot(mx+s*5,my+2,15,13,silver,s*0.38)
            }
        }
        guard !outline else { return }
        let blink = time.truncatingRemainder(dividingBy:3.8)<0.12
        let grin = happy>0.62 || pounce>0.5 || (snow && run>0.6 && sin(time*4)>0.92)
        for s in [-1.0,1.0] where s*f<0.80 {
            let x = f*11+s*(8-2*profile), y = my-9
            if !snow {
                let lift = curious*(s*f>0 ? 3:0.5)+pounce*2
                oval(x,y-5.3-lift,10.5,4.7,silver,s*(0.27-curious*0.45))
            }
            if rest>0.55 || blink || grin {
                line(.init(x:x-2.8,y:y),.init(x:x+2.8,y:y),1.8,ink,
                     via:.init(x:x,y:y+(grin ? -4:3.3)))
            } else {
                oval(x,y,5.1+curious,6.3+curious,ink)
                oval(x-0.65,y-1.25,1.7,1.7,.white)
            }
            if snow { oval(x+s*2,y+4,6,3,color(0xFFB5A6)) }
        }
        let nose = mx+f*2
        let pant = max(run,sit*(snow ? 1 : happy))*(1-rest)
        if pant>0.2 {
            oval(mx,my+5,7,5+4*pant,ink)
            oval(mx,my+7,5.4,4+4*pant,color(0xFF8089))
        }
        if rest<0.5 {
            for s in [-1.0,1.0] {
                line(.init(x:mx,y:my+1),.init(x:mx+s*(snow ? 6:4),y:my+1),1.45,ink,
                     via:.init(x:mx+s*3,y:my+5))
            }
        }
        oval(nose,my-2,snow ? 7.5 : 9,5.8,ink)
        oval(nose-1.2,my-3,2.8,1.2,color(0x80737B))
    }
}
