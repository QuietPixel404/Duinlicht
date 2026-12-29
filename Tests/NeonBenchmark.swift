import SwiftUI
@main struct Bench {
    @MainActor static func main() {
        _ = NSApplication.shared
        let scene = Landscape.neon
        let r = ImageRenderer(content:DuneCanvas(scene:scene,time:0).frame(width:5120,height:2880))
        let count = 24
        for pass in 0...5 {
            let start = clock()
            for i in 1...count {
                autoreleasepool {
                    r.content = DuneCanvas(scene:scene,time:Double(i)/20).frame(width:5120,height:2880)
                    let image = r.cgImage!
                    if i == 12 && pass == 0 {
                        let rep = NSBitmapImageRep(cgImage:image)
                        try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[1]))
                    }
                }
            }
            if pass > 0 { print(Double(clock()-start)*1000/Double(CLOCKS_PER_SEC)/Double(count)) }
        }
    }
}
