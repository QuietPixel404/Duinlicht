import SwiftUI
@main struct PerformanceChecks {
    @MainActor static func main() {
        _ = NSApplication.shared
        let live = LiveEngine()
        let oldMode = live.mode, oldHidden = live.pauseHidden
        defer { live.mode = oldMode; live.pauseHidden = oldHidden }
        for mode in PlaybackMode.allCases {
            live.mode = mode
            precondition(LiveEngine().mode == mode)
            precondition(mode.interval == 1.0/Double(mode.rawValue))
        }
        live.pauseHidden = !oldHidden
        precondition(LiveEngine().pauseHidden == !oldHidden)
        live.manual = true
        precondition(live.pauseReason == "Paused")
        live.manual = false
        live.lock()
        precondition(live.pauseReason != nil)
        live.unlock()
        precondition(live.pauseReason == nil)
        for scene in Landscape.allCases {
            func frame(_ time: Double) -> Data {
                let r = ImageRenderer(content:DuneCanvas(scene:scene,time:time).frame(width:640,height:360))
                return NSBitmapImageRep(cgImage:r.cgImage!).representation(using:.png,properties:[:])!
            }
            precondition(frame(0) != frame(2),scene.rawValue)
        }
        print("OK: 10 moving scenes, playback modes, settings persistence, pause and unlock")
    }
}
