func render(_ width:Int,_ height:Int,_ file:String,_ draw: (CGContext)->Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:width,pixelsHigh:height,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)
    let c = NSGraphicsContext.current!.cgContext
    c.translateBy(x:0,y:Double(height))
    c.scaleBy(x:1,y:-1)
    draw(c)
    try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:file))
}
render(1000,510,"预览.png") { c in
    color(0x629FEA).setFill()
    c.fill(CGRect(x:0,y:0,width:1000,height:510))
    for i in 0..<15 {
        c.saveGState()
        c.translateBy(x:Double(100+(i%5)*200),y:Double(92+(i/5)*170))
        c.scaleBy(x:1.55,y:1.55)
        let a = [0.0,0,0,0,0,0.7,1.57,2.5,-1.57,-2.5,2.33,2.33,2.33,0.81,2.75][i]
        let waiting = [0.3,1.4,3.4,4.4,0][max(0,i-10)]
        Puppy(heading:a,phase:Double(i)*1.25,run:i<10 ? 1:0,rest:i==14 ? 1:0,
              time:1.25+waiting,sit:(10..<14).contains(i) ? 1:0,waiting:waiting).draw()
        if i >= 10 {
            c.translateBy(x:i==13 ? 42 : (i==14 ? -46 : -42), y:i==14 ? 18 : 23)
        } else if i >= 5 {
            let d = 38+10*abs(cos(a))+max(0,-sin(a))*11
            c.translateBy(x:d*cos(a),y:d*sin(a))
        }
        if i >= 5 { drawBall(1) }
        c.restoreGState()
    }
}
for n in [16,32,128,256,512] {
    for k in [1,2] {
        render(n*k,n*k,"dist/Puppy.iconset/icon_\(n)x\(n)\(k==1 ? "" : "@2x").png") { c in
            let s = Double(n*k)/100
            c.scaleBy(x:s,y:s)
            NSBezierPath(roundedRect:NSRect(x:5,y:5,width:90,height:90),xRadius:21,yRadius:21).addClip()
            let gradient = CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[color(0x7CD9FF).cgColor,color(0x3667DB).cgColor] as CFArray,locations:nil)!
            c.drawLinearGradient(gradient,start:.zero,end:CGPoint(x:30,y:100),options:[])
            c.translateBy(x:46,y:51)
            c.scaleBy(x:0.93,y:0.93)
            Puppy(heading:0.72,phase:1.4,run:0.5,time:1.1).draw()
            c.translateBy(x:31,y:24)
            drawBall(1)
        }
    }
}

if CommandLine.arguments.contains("--motion") {
    for frame in 0..<150 {
        render(720,200,"dist/frames/\(frame).png") { c in
            color(0x629FEA).setFill()
            c.fill(CGRect(x:0,y:0,width:720,height:200))
            let t = Double(frame)/25
            c.translateBy(x:110,y:108)
            c.scaleBy(x:2,y:2)
            Puppy(heading:0,phase:t*6 * .pi,run:1,time:t).draw()
            c.translateBy(x:50,y:0)
            drawBall(1)
            c.translateBy(x:85,y:0)
            let sit = min(1,t*3,(6-t)*3)
            Puppy(heading:2.33,time:t,sit:sit,waiting:t).draw()
            c.translateBy(x:-42,y:23)
            drawBall(1)
            c.translateBy(x:164,y:-23)
            Puppy(heading:2.75,rest:1,time:t).draw()
            c.translateBy(x:-46,y:18)
            drawBall(1)
        }
    }
}
