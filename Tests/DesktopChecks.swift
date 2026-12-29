import SwiftUI

@main struct DesktopChecks {
    @MainActor static func main() {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        let live = LiveEngine()
        for hz in [60,120] {
            for mode in PlaybackMode.allCases {
                var pacer = FramePacer(interval:mode.interval)
                let steps = (0...hz*10).compactMap { pacer.advance(Double($0)/Double(hz)) }
                precondition(steps.count == 10*mode.rawValue)
                precondition(steps.allSatisfy { abs($0-mode.interval)<0.0001 })
                precondition(pacer.advance(10.3)! <= mode.interval*1.5)
                precondition(pacer.advance(10.301) == nil)
            }
        }
        precondition(!LiveEngine.covered(pid:nil,displayIDs:[]))
        precondition(!LiveEngine.covered(pid:ProcessInfo.processInfo.processIdentifier,displayIDs:[1]))
        live.active = .landscape(.neon)
        live.batteryPause = false
        live.fullPause = false
        live.pauseHidden = false
        live.speed = 1
        let frame = CGRect(x:0,y:0,width:480,height:270)
        let gallery = NSWindow(contentRect:frame,styleMask:[.titled,.miniaturizable,.closable],backing:.buffered,defer:false)
        gallery.isReleasedWhenClosed = false
        gallery.alphaValue = 0.001
        gallery.contentView = NSHostingView(rootView:LiveSurface(engine:live,item:.landscape(.neon)))
        gallery.orderFrontRegardless()
        live.observeGallery(gallery)
        let desktop = NSHostingView(rootView:DuneCanvas(scene:.neon,time:0))
        desktop.sizingOptions = []
        live.desktopClock.render = { [weak live] time in
            live?.drawDesktop(desktop,scene:.neon,time:time)
        }
        desktop.frame = frame
        func snapshot() -> Data {
            desktop.layoutSubtreeIfNeeded()
            let rep = desktop.bitmapImageRepForCachingDisplay(in:frame)!
            desktop.cacheDisplay(in:frame,to:rep)
            return rep.representation(using:.png,properties:[:])!
        }
        func run(_ state:String) {
            let from = live.desktopClock.time
            let a = snapshot()
            RunLoop.main.run(until:Date().addingTimeInterval(0.7))
            let delta = live.desktopClock.time-from
            print(state, "elapsed",delta,"miniaturized",gallery.isMiniaturized)
            precondition(delta > 0.45 && delta < 1.1)
            precondition(a != snapshot())
        }
        live.mode = .balanced
        run("open")
        let center = NotificationCenter.default
        center.post(name:NSWindow.didMiniaturizeNotification,object:gallery)
        precondition(live.galleryMinimized && live.desktopClock.usingBackgroundTimer)
        run("simulated miniaturization notification")
        for mode in PlaybackMode.allCases {
            live.mode = mode
            run("background " + mode.label)
        }
        live.manual = true
        precondition(!live.desktopClock.usingBackgroundTimer)
        live.manual = false
        precondition(live.desktopClock.usingBackgroundTimer)
        run("background resume")
        print(live.desktopClock.report)
        center.post(name:NSWindow.didDeminiaturizeNotification,object:gallery)
        precondition(!live.galleryMinimized && !live.desktopClock.usingBackgroundTimer)
        run("restored")
        gallery.orderOut(nil)
        run("hidden")
        gallery.close()
        run("closed")
        gallery.orderFrontRegardless()
        run("reopened")
        for mode in PlaybackMode.allCases {
            live.mode = mode
            run(mode.label)
        }
        live.manual = true
        let paused = live.desktopClock.time
        RunLoop.main.run(until:Date().addingTimeInterval(0.3))
        precondition(paused == live.desktopClock.time)
        live.manual = false
        run("resumed")
        print(live.desktopClock.report)
        live.desktopClock.resetStats()
        precondition(live.desktopClock.report.contains("Frame updates: 0\n"))
        precondition(live.desktopClock.report.contains("Longest raw callback gap: 0 ms"))
        live.fullPause = true
        live.batteryPause = true
        live.check()
        live.stop()
        let stopped = live.desktopClock.time
        RunLoop.main.run(until:Date().addingTimeInterval(0.2))
        precondition(stopped == live.desktopClock.time)
        print("OK: pause, resume, stop")
    }
}
