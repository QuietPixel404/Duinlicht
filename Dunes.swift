import SwiftUI

enum Landscape: String, CaseIterable, Identifiable {
    case afterglow = "Afterglow", breeze = "Sea Breeze", moon = "Moonlight", amber = "Amber"
    case blossom = "Petal Pass", neon = "Neon Quay", snow = "First Snow"
    var id: String { rawValue }
    var category: String {
        switch self {
        case .afterglow: "Nature"
        case .breeze: "Ocean"
        case .moon: "Space"
        case .amber: "Abstract"
        case .blossom: "Anime"
        case .neon: "Cyberpunk"
        case .snow: "Rain & Snow"
        }
    }
    var palette: [Int] {
        switch self {
        case .afterglow: [0x303b81,0xfb8191,0xffcb82,0xfff3bd,0xcf6074,0x923769,0x50205c,0x241943]
        case .breeze: [0x024b80,0x4abcbe,0xc0f4dc,0xffffda,0x3daaaa,0x147f94,0x155270,0x052943]
        case .moon: [0x080d32,0x473b91,0xdf94c4,0xffe6f4,0x744895,0x493577,0x211c57,0x080f34]
        case .amber: [0x922f5c,0xea7460,0xffcc79,0xffedaf,0xe7784c,0xb34b40,0x823345,0x431d39]
        case .blossom: [0x6860ab,0xff9fbb,0xffe4c4,0xfff3ed,0xc3709f,0x904774,0x522d62,0x2a1947]
        case .neon: [0x100b32,0x512279,0xec387a,0xff8a91,0x46166f,0x23205a,0x0c1132,0x070b21]
        case .snow: [0x294265,0x90b6d2,0xffdac9,0xfffaf3,0xbbd8ed,0x769cbf,0x35587a,0x132d51]
        }
    }
}

struct DuneCanvas: View {
    let scene: Landscape
    let time: Double
    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            guard w > 0, h > 0 else { return }
            let colors = scene.palette.map { n in
                Color(red: Double(n >> 16)/255, green: Double((n >> 8)&255)/255, blue: Double(n&255)/255)
            }
            let t = time
            func point(_ x: Double,_ y: Double) -> CGPoint { CGPoint(x:x*w,y:y*h) }
            func disk(_ x:Double,_ y:Double,_ radius:Double,_ color:Color) {
                let r = radius*h
                context.fill(Path(ellipseIn:CGRect(x:x*w-r,y:y*h-r,width:2*r,height:2*r)),with:.color(color))
            }
            func random(_ i:Int) -> Double {
                let v = sin(Double(i)*127.1+311.7)*43758.5453
                return v-floor(v)
            }
            let sky = Path(CGRect(origin:.zero,size:size))
            context.fill(sky,with:.linearGradient(Gradient(colors:Array(colors.prefix(3))),startPoint:.zero,endPoint:point(0,0.64)))
            let sunX = scene == .breeze || scene == .blossom ? 0.31 : 0.69
            let sunY = 0.36 + 0.12*sin(t/24)
            let sun = point(sunX,sunY)
            context.fill(sky,with:.radialGradient(Gradient(colors:[colors[3].opacity(0.52),.clear]),center:sun,startRadius:h*0.06,endRadius:h*0.48))
            if scene == .moon || scene == .neon || scene == .afterglow {
                for i in 1...96 {
                    let x = (random(i)+t*0.0007).truncatingRemainder(dividingBy:1)
                    let y = random(i+170)*0.46
                    disk(x,y,0.0008+random(i+30)*0.0016,.white.opacity((0.55+0.38*sin(t*0.9+Double(i)))*(1-y)))
                }
            }
            disk(sunX,sunY,scene == .moon ? 0.077 : 0.11,colors[3])
            if scene == .blossom || scene == .snow {
                var peak = Path()
                peak.move(to:point(0.18,0.61))
                peak.addQuadCurve(to:point(0.59,0.23),control:point(0.45,0.53))
                peak.addLine(to:point(0.63,0.23))
                peak.addQuadCurve(to:point(1,0.59),control:point(0.75,0.47))
                peak.addLine(to:point(1,1)); peak.addLine(to:point(0.18,1)); peak.closeSubpath()
                context.fill(peak,with:.color(colors[4]))
                var cap = context
                cap.clip(to:peak)
                var ice = Path()
                ice.move(to:point(0.4,0.1))
                for i in 0...24 { ice.addLine(to:point(0.4+Double(i)/55,0.32+0.07*random(i))) }
                ice.addLine(to:point(0.9,0.1)); ice.closeSubpath()
                cap.fill(ice,with:.color(.white.opacity(0.74)))
            }
            for layer in 0..<4 {
                let k = Double(layer)
                let y = 0.51+k*0.115
                let phase = k*2.15 + t*(0.024+k*0.011)*(scene == .amber ? 2 : 1)
                var ridge = Path()
                ridge.move(to:point(0,1))
                for j in 0...112 {
                    let x = Double(j)/112
                    let wave = 0.078*sin(6*x+phase)+0.029*cos(12*x-phase*1.35)
                    let offset = scene == .breeze ? wave*0.32 + 0.013*sin(23*x+t*0.45+k) : wave
                    ridge.addLine(to:point(x,y+offset))
                }
                ridge.addLine(to:point(1,1)); ridge.closeSubpath()
                context.fill(ridge,with:.linearGradient(Gradient(colors:[colors[4+layer],colors[min(7,5+layer)]]),startPoint:point(0,y-0.09),endPoint:point(0,y+0.22)))
                context.stroke(ridge,with:.color(colors[3].opacity(scene == .amber ? 0.48 : 0.1)),lineWidth:h*0.002)
            }
            if scene == .neon {
                for i in 0..<38 {
                    let x = Double(i)/38, y = 0.22+random(i)*0.42
                    context.fill(Path(CGRect(x:x*w,y:y*h,width:w/36,height:h)),with:.color(colors[6+i%2]))
                    let light = i%2 == 0 ? Color.cyan : Color.pink
                    context.fill(Path(CGRect(x:x*w,y:y*h,width:w/38,height:h*0.004)),with:.color(light))
                    for j in 0..<12 where random(j+i*31)>0.42 {
                        context.fill(Path(CGRect(x:(x+0.005)*w,y:(y+0.023*Double(j+1))*h,width:w*0.009,height:h*0.006)),with:.color(light.opacity(0.45+0.35*sin(t+Double(i+j)))))
                    }
                }
            }
            if scene == .breeze {
                for i in 0..<80 {
                    let y = 0.56+0.42*random(i)
                    let x = sunX+(random(200+i)-0.5)*(y-0.29)+0.015*sin(t+Double(i))
                    context.fill(Path(ellipseIn:CGRect(x:x*w,y:y*h,width:w*random(99+i)*0.043,height:h*0.0028)),with:.color(.white.opacity(0.27+0.26*sin(t*1.4+Double(i)))))
                }
            }
            if [.snow,.neon,.blossom,.afterglow].contains(scene) {
                for i in 1...88 {
                    let depth = random(i+58)+0.5
                    let v = scene == .neon ? 0.4 : 0.039
                    let y = (random(230+i)+t*depth*v).truncatingRemainder(dividingBy:1.04)
                    let x = random(i)+0.035*sin(t*0.5+Double(i))-0.04*y
                    if scene == .neon {
                        var rain = Path()
                        rain.move(to:point(x,y)); rain.addLine(to:point(x-0.002,y+0.036))
                        context.stroke(rain,with:.color(.cyan.opacity(depth*0.22)),lineWidth:h*0.0013)
                    } else if scene == .blossom {
                        var petal = context
                        petal.translateBy(x:x*w,y:y*h); petal.rotate(by:.radians(t*depth+Double(i)))
                        petal.fill(Path(ellipseIn:CGRect(x:0,y:0,width:h*0.014*depth,height:h*0.007)),with:.color(.white.opacity(0.66)))
                    } else if scene == .afterglow {
                        disk(x,0.55+0.42*random(i+20)+0.025*sin(t+Double(i)),0.003*depth,colors[3].opacity(0.34+0.32*sin(t*depth+Double(i))))
                    } else { disk(x,y,0.003*depth,.white.opacity(0.6)) }
                }
            }
        }
    }
}
