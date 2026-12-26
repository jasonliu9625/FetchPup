func render(_ width:Int,_ height:Int,_ file:String,_ draw: (CGContext)->Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:width,pixelsHigh:height,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)
    let c = NSGraphicsContext.current!.cgContext
    c.translateBy(x:0,y:Double(height))
    c.scaleBy(x:1,y:-1)
    draw(c)
    try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:file))
}
func row(_ c: CGContext,_ breed: Breed,_ t:Double) {
    let a = [0.10,1.57,2.33,0.81,2.75]
    for i in 0..<5 {
        c.saveGState()
        c.translateBy(x:Double(96+i*200),y:100)
        c.scaleBy(x:1.75,y:1.75)
        let wait = (i==2 ? t : t+2).truncatingRemainder(dividingBy:5.6)
        Puppy(heading:a[i],phase:t*6 * .pi,run:i<2 ? 1:0,rest:i==4 ? 1:0,
              time:t+0.4,sit:i==2 || i==3 ? 1:0,waiting:wait,breed:breed).draw()
        if i == 0 || i == 4 {
            c.translateBy(x:i==0 ? 51:-50,y:i==0 ? 5:18)
            drawBall(1)
        }
        c.restoreGState()
    }
}
func showcase(_ t: Double,_ file:String) {
    render(1000,340,file) { c in
        for breed in [Breed.schnauzer,.samoyed] {
            color(breed == .schnauzer ? 0xFBD7AA : 0x9BD8DB).setFill()
            c.fill(CGRect(x:0,y:0,width:1000,height:170))
            row(c,breed,t)
            c.translateBy(x:0,y:170)
        }
    }
}
showcase(1.4,"预览.png")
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
        showcase(Double(frame)/25,"dist/frames/\(frame).png")
    }
}
