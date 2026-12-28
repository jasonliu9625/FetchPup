import AppKit
import SwiftUI

final class Canvas: NSView {
    override var isFlipped: Bool { true }
    var paint: () -> Void = {}
    var scale = 1.0
    override func draw(_ dirtyRect: NSRect) {
        let c = NSGraphicsContext.current!.cgContext
        c.clear(bounds)
        c.translateBy(x: bounds.midX, y: bounds.midY)
        c.scaleBy(x: scale, y: scale)
        paint()
    }
    func place(_ p: CGPoint) {
        let origin = CGPoint(x:p.x-bounds.midX, y:p.y-bounds.midY)
        if window?.frame.origin != origin { window?.setFrameOrigin(origin) }
    }
}

func overlay(_ size: Double) -> NSWindow {
    let w = NSWindow(contentRect: .init(x:0,y:0,width:size,height:size),styleMask:.borderless,backing:.buffered,defer:false)
    w.contentView = Canvas(frame:w.frame)
    w.backgroundColor = .clear
    w.isOpaque = false
    w.hasShadow = false
    w.ignoresMouseEvents = true
    w.level = .init(rawValue: Int(CGWindowLevelForKey(.cursorWindow)) - 1)
    w.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
    w.animationBehavior = .none
    return w
}

// Enable background cursor control only on systems where both symbols exist.
func allowBackgroundCursor() {
    typealias Connection = @convention(c) () -> Int32
    typealias SetProperty = @convention(c) (Int32,Int32,CFString,CFTypeRef) -> Int32
    guard let handle = dlopen(nil, RTLD_NOW),
          let get = dlsym(handle,"CGSMainConnectionID") ?? dlsym(handle,"_CGSDefaultConnection"),
          let set = dlsym(handle,"CGSSetConnectionProperty") else { return }
    let id = unsafeBitCast(get,to:Connection.self)()
    _ = unsafeBitCast(set,to:SetProperty.self)(id,id,"SetsCursorInBackground" as CFString,kCFBooleanTrue)
}

final class Fetch: NSObject, NSApplicationDelegate {
    let dog = overlay(168), ball = overlay(90)
    var pup = Puppy()
    var settingsWindow: NSWindow?
    var pos = CGPoint.zero, last = CGPoint.zero
    var previous = 0.0, moved = 0.0, clicked = -10.0
    var lastDraw = 0.0
    var waitSide: Double?
    var buttons = 0
    var avoidance = Avoidance()
    var lastAction = Avoidance.Action.follow
    var typingMode: TypingMode {
        TypingMode(rawValue:prefs.string(forKey:"typingMode") ?? "") ?? .smart
    }
    var hidden = false, enabled = true, suspended = false
    var retryAfter = 0.0
    var timer: Timer?
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
    let prefs = UserDefaults.standard
    var scale: Double { prefs.double(forKey:"size") }
    var speed: Double { prefs.double(forKey:"speed") }
    var dogView: Canvas { dog.contentView as! Canvas }
    var ballView: Canvas { ball.contentView as! Canvas }
    func applicationDidFinishLaunching(_ notification: Notification) {
        TypingMode.migratePreference(in:prefs)
        prefs.register(defaults:["size":1.0,"speed":1.0,"sleep":true,"breed":Breed.schnauzer.rawValue])
        item.button?.image = NSImage(systemSymbolName:"pawprint.fill",accessibilityDescription:"小狗光标")
        item.button?.toolTip = "小狗光标"
        pup.breed = Breed(rawValue:prefs.string(forKey:"breed") ?? "") ?? .schnauzer
        dogView.paint = { [weak self] in self?.pup.draw() }
        ballView.paint = { [weak self] in
            guard let self else { return }
            drawBall((self.previous-self.clicked)/0.32)
        }
        let nc = NSWorkspace.shared.notificationCenter
        for n in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            nc.addObserver(self,selector:#selector(suspend),name:n,object:nil)
        }
        for n in [NSWorkspace.didWakeNotification,NSWorkspace.sessionDidBecomeActiveNotification] {
            nc.addObserver(self,selector:#selector(resume),name:n,object:nil)
        }
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown,.rightMouseDown,.otherMouseDown]) { [weak self] _ in
            self?.clicked = CACurrentMediaTime()
            self?.moved = CACurrentMediaTime()
        }
        refresh()
        if CommandLine.arguments.contains("--verify") {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.6) {
                let result = "keyActivityAvailable=\(CGEventSource.counterForEventType(.combinedSessionState,eventType:.keyDown)>0) listenAccess=\(CGPreflightListenEventAccess()) hidden=\(self.hidden) visible=\(visibility()) active=\(NSApp.isActive) windows=\(self.ball.isVisible && self.dog.isVisible)"
                // Exercise a cursor reset while tracking, not just initial startup.
                self.timer?.fireDate = .distantFuture
                self.ball.orderOut(nil)
                self.releaseCursor()
                DispatchQueue.main.asyncAfter(deadline:.now()+0.12) {
                    let reset = visibility()
                    self.tick()
                    let repaired = visibility()
                    self.stop()
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.12) {
                        let restored = visibility()
                        self.refresh()
                        let report = result+" reset=\(reset) repaired=\(repaired) restored=\(restored) resumed=\(visibility())"
                        let url = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("check.txt")
                        try? report.write(to:url,atomically:true,encoding:.utf8)
                    }
                }
            }
        }
    }
    func menu() {
        let m = NSMenu()
        func add(_ label:String,_ action:Selector) -> NSMenuItem {
            let entry = m.addItem(withTitle:label,action:action,keyEquivalent:"")
            entry.target = self
            return entry
        }
        add(enabled ? "暂停追球" : "继续追球",#selector(toggle)).image = NSImage(systemSymbolName:enabled ? "pause.fill":"play.fill",accessibilityDescription:nil)
        m.addItem(.separator())
        func options(_ title:String,_ key:String,_ values:[Double],_ names:[String]) {
            let sub = NSMenu()
            let root = NSMenuItem(title:title,action:nil,keyEquivalent:"")
            m.addItem(root)
            root.submenu = sub
            for (value,name) in zip(values,names) {
                let e = sub.addItem(withTitle:name,action:#selector(selectOption),keyEquivalent:"")
                e.target = self
                e.representedObject = [key:value]
                e.state = prefs.double(forKey:key) == value ? .on : .off
            }
        }
        let settings = add("小狗设置…",#selector(openSettings))
        settings.keyEquivalent = ","
        settings.image = NSImage(systemSymbolName:"gearshape",accessibilityDescription:nil)
        options("小狗大小","size",[0.75,1,1.35],["小","中","大"])
        options("追球速度","speed",[0.65,1,1.6],["慢跑","标准","飞奔"])
        add("停下后睡觉",#selector(sleepToggle)).state = prefs.bool(forKey:"sleep") ? .on : .off
        m.addItem(.separator())
        add("退出小狗光标",#selector(quit)).keyEquivalent = "q"
        item.menu = m
    }
    @objc func openSettings() {
        if settingsWindow == nil {
            let chooser = DogSettings(selection:pup.breed) { [weak self] breed in
                guard let self else { return }
                self.prefs.set(breed.rawValue,forKey:"breed")
                self.pup.breed = breed
                self.moved = CACurrentMediaTime()
                self.dogView.needsDisplay = true
            }
            let window = NSWindow(contentViewController:NSHostingController(rootView:chooser))
            window.styleMask = [.titled,.closable]
            window.title = "小狗光标设置"
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps:true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
    @objc func quit() { NSApp.terminate(nil) }
    @objc func selectOption(_ e:NSMenuItem) {
        if let values = e.representedObject as? [String:Double] {
            for (k,v) in values { prefs.set(v,forKey:k) }
        }
        dogView.scale = scale
        moved = CACurrentMediaTime()
        menu()
    }
    @objc func sleepToggle() { prefs.set(!prefs.bool(forKey:"sleep"),forKey:"sleep"); menu() }
    @objc func toggle() { enabled.toggle(); refresh() }
    @objc func suspend() { suspended = true; stop() }
    @objc func resume() { suspended = false; refresh() }
    func applicationWillTerminate(_ notification: Notification) { stop() }
    func releaseCursor() {
        if hidden {
            CGDisplayShowCursor(CGMainDisplayID())
            hidden = false
        }
    }
    // WindowServer can show the cursor again when another app changes its cursor.
    // Pair every successful hide with a show before retrying so the count never grows.
    func reconcileCursor(_ now: Double) {
        if hidden && visibility() == 0 { return }
        guard now >= retryAfter else { return }
        releaseCursor()
        allowBackgroundCursor()
        if visibility() >= 0 {
            hidden = CGDisplayHideCursor(CGMainDisplayID()) == .success
        }
        if hidden && visibility() == 0 {
            if !ball.isVisible { ball.orderFrontRegardless() }
        } else {
            releaseCursor()
            ball.orderOut(nil)
            retryAfter = now + 0.2
        }
    }
    func stop() {
        timer?.invalidate()
        timer = nil
        releaseCursor()
        ball.orderOut(nil)
        dog.orderOut(nil)
    }
    func refresh() {
        stop()
        menu()
        guard enabled && !suspended else { return }
        avoidance = Avoidance()
        lastAction = .follow
        dog.alphaValue = 1
        previous = CACurrentMediaTime()
        moved = previous
        last = NSEvent.mouseLocation
        pos = CGPoint(x:last.x-90*scale,y:last.y+25*scale)
        dogView.scale = scale
        retryAfter = 0
        dog.orderFrontRegardless()
        tick()
        let t = Timer(timeInterval:1/60,repeats:true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t,forMode:.common)
        timer = t
    }
    func tick() {
        let now = CACurrentMediaTime(), dt = min(0.05,now-previous)
        let point = NSEvent.mouseLocation, keys = NSEvent.pressedMouseButtons
        guard let display = NSScreen.screens.first(where: { $0.frame.contains(point) }) ?? NSScreen.main else { return }
        let screen = display.frame
        let mode = typingMode
        // Only compare aggregate counts. No keyboard event tap or key codes.
        let count = mode == .always ? 0 : CGEventSource.counterForEventType(.combinedSessionState,eventType:.keyDown)
        let pressed = keys & ~buttons != 0
        if pressed { clicked = now }
        let action = avoidance.update(mode:mode,count:count,point:point,
                                      buttons:keys,clicked:pressed || clicked>previous)
        let changed = action != lastAction
        if changed || point != last || keys != 0 { moved = now }
        if action == .follow {
            if changed || point != last || previous-clicked < 0.35 || previous == moved {
                ballView.place(point)
                ballView.needsDisplay = true
            }
            reconcileCursor(now)
        } else if changed {
            ball.orderOut(nil)
            releaseCursor()
            waitSide = nil
        }
        let wasHidden = lastAction == .hide
        lastAction = action
        last = point
        buttons = keys
        previous = now
        let alpha = action == .hide ? 0.0 : 1.0
        if dog.alphaValue != alpha {
            dog.alphaValue += min(dt*9,max(-dt*9,alpha-dog.alphaValue))
        }
        if action == .hide { return }
        if wasHidden && action == .follow {
            pos = CGPoint(x:point.x-70*scale,y:point.y+25*scale)
        }
        let idle = now-moved
        let nap = idle > 8 && prefs.bool(forKey:"sleep")
        let s = scale
        let distance = FollowDistance(rawValue:prefs.string(forKey:"followDistance") ?? "") ?? .medium
        if idle < 0.55 {
            waitSide = nil
        } else {
            waitSide = distance.waitingSide(x:point.x,screen:screen,scale:s,
                                            preferred:waitSide ?? (pos.x > point.x ? -1 : 1))
        }
        let direction = waitSide ?? 1
        var target = point
        var gap = (38 + 10*abs(cos(pup.heading)) + max(0,-sin(pup.heading))*11)*s + 6*(1-s)
        if pup.breed != .golden { gap += 3*s }
        gap += distance.extra*s
        if waitSide != nil {
            let sleepDistance = pup.breed == .golden ? 46.0 : 50.0
            target.x += ((nap ? sleepDistance : 42) + distance.extra)*s*direction
            target.y += (nap ? 18 : 23)*s*(point.y > screen.maxY-60*s ? -1 : 1)
            target.y = min(screen.maxY-46*s,max(screen.minY+32*s,target.y))
            gap = 0
        }
        let vx = target.x-pos.x, vy = target.y-pos.y
        let d = hypot(vx,vy)
        // Back away gently when the pointer approaches a stationary dog.
        let retreat = distance != .near && d < gap-2
        let travel = retreat ? gap-d : max(0,d-gap)
        let pace = min(1250,180+travel*4)*speed
        let step = min(travel,pace*dt)
        let oldPos = pos
        if d > 0 {
            let delta = retreat ? -min(step,420*dt) : step
            pos.x += delta*vx/d
            pos.y += delta*vy/d
        } else if retreat {
            pos.x += (point.x < screen.midX ? 1 : -1)*step
        }
        pos.x = min(screen.maxX-36*s,max(screen.minX+36*s,pos.x))
        pos.y = min(screen.maxY-46*s,max(screen.minY+32*s,pos.y))
        let settled = waitSide != nil && travel < 4
        let sitting = settled && !nap
        let movingToSeat = waitSide != nil && travel > 14 && !nap && pup.sit < 0.1
        let angle: Double
        if settled || nap {
            let pitch = nap ? 0.39 : 0.81
            angle = direction > 0 ? .pi-pitch : pitch
        } else if movingToSeat {
            angle = atan2(-vy,vx)
        } else {
            angle = atan2(pos.y-point.y,point.x-pos.x)
        }
        let delta = angle-pup.heading
        pup.heading += atan2(sin(delta),cos(delta))*(1-exp(-dt*19))
        if sitting { pup.waiting += dt } else { pup.waiting = 0 }
        pup.sit += ((sitting ? 1.0 : 0.0)-pup.sit)*(1-exp(-dt*(sitting ? 9 : 17)))
        pup.rest += ((nap && settled ? 1.0 : 0.0)-pup.rest)*(1-exp(-dt*10))
        let rate = hypot(pos.x-oldPos.x,pos.y-oldPos.y) / max(dt,0.001) / s
        let intensity = nap || settled ? 0 : min(1,rate/240)
        pup.run += (intensity-pup.run)*(1-exp(-dt*16))
        pup.phase += dt*(9+min(17,rate*0.032))
        pup.time = now
        pup.pounce = max(0,1-(now-clicked)*5)
        // Keep tracking the ball at full rate while reducing redraws for quiet poses.
        let sinceDraw = now - lastDraw
        if nap && pup.rest > 0.999 && sinceDraw < 0.079 { return }
        if sitting && pup.sit > 0.999 && sinceDraw < 0.030 { return }
        lastDraw = now
        dogView.place(pos)
        dogView.needsDisplay = true
    }
}

private let readVisibility: (@convention(c) () -> Int32)? = {
    guard let symbol = dlsym(dlopen(nil,RTLD_NOW),"CGCursorIsVisible") else { return nil }
    return unsafeBitCast(symbol,to:(@convention(c) () -> Int32).self)
}()

func visibility() -> Int32 { readVisibility?() ?? -1 }

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = Fetch()
app.delegate = delegate
app.run()
