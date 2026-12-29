import SwiftUI

enum Landscape: String, CaseIterable, Identifiable {
    case afterglow = "Afterglow", breeze = "Sea Breeze", moon = "Moonlight", amber = "Amber"
    case blossom = "Petal Pass", neon = "Neon Quay", snow = "First Snow"
    case aurora = "Polar Lights", harbor = "Beacon Bay", orbit = "Saturn Rise"
    var id: String { rawValue }
    var category: String {
        switch self {
        case .aurora: "Aurora"
        case .harbor: "Coast"
        case .orbit: "Planets"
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
        case .aurora: [0x050c29,0x10385b,0x69c7b9,0xc0fff0,0x31607c,0x183458,0x101932,0x080c20]
        case .harbor: [0x354b85,0xf39786,0xffd997,0xffefb5,0x626796,0x304975,0x193655,0x0c203c]
        case .orbit: [0x0b0625,0x492c72,0xe188a1,0xffdfa7,0x804779,0x472e62,0x241840,0x120c2b]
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
    // Stable scene geometry shared by all displays and previews.
    nonisolated private static let seeds: [Double] = (0..<1200).map { i in
        let v = sin(Double(i)*127.1+311.7)*43758.5453
        return v-floor(v)
    }
    private struct Drop {
        let x, y, depth, phase: Double
        let group: Int
    }
    private static let drops: [Drop] = (1...88).map { i in
        Drop(x:seeds[i],y:seeds[230+i],depth:seeds[i+58]+0.5,
             phase:Double(i),group:Int(seeds[i+58]*8))
    }
    private struct Skyline {
        var towers = [Path(),Path()]
        var roofs = [Path(),Path()]
        var lights = Array(repeating:Array(repeating:Path(),count:24),count:2)
        init() {
            for i in 0..<38 {
                let x = Double(i)/38, y = 0.22+seeds[i]*0.42
                let color = i%2
                towers[color].addRect(CGRect(x:x,y:y,width:1.0/38,height:1-y))
                roofs[color].addRect(CGRect(x:x,y:y,width:1.0/38,height:0.004))
                for j in 0..<12 where seeds[j+i*31]>0.42 {
                    let phase = Int((Double(i+j)*12 / .pi).rounded())%24
                    lights[color][phase].addRect(CGRect(x:x+0.005,y:y+0.023*Double(j+1),width:0.009,height:0.006))
                }
            }
        }
    }
    private static let skyline = Skyline()
    let scene: Landscape
    let time: Double
    var body: some View {
        Canvas(opaque:true) { context, size in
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
            func random(_ i:Int) -> Double { Self.seeds[i] }
            let sky = Path(CGRect(origin:.zero,size:size))
            context.fill(sky,with:.linearGradient(Gradient(colors:Array(colors.prefix(3))),startPoint:.zero,endPoint:point(0,0.64)))
            let sunX = scene == .breeze || scene == .blossom ? 0.31 : 0.69
            let sunY = 0.36 + 0.12*sin(t/24)
            let sun = point(sunX,sunY)
            context.fill(sky,with:.radialGradient(Gradient(colors:[colors[3].opacity(0.52),.clear]),center:sun,startRadius:h*0.06,endRadius:h*0.48))
            if scene == .aurora || scene == .orbit || scene == .moon || scene == .neon || scene == .afterglow {
                for i in 1...96 {
                    let x = (random(i)+t*0.0007).truncatingRemainder(dividingBy:1)
                    let y = random(i+170)*0.46
                    disk(x,y,0.0008+random(i+30)*0.0016,.white.opacity((0.55+0.38*sin(t*0.9+Double(i)))*(1-y)))
                }
            }
            if scene == .aurora {
                for band in 0...1 {
                    let phase = Double(band)*2 + t*0.19
                    let tint = band == 0 ? Color.mint : Color.purple
                    for i in 0...180 {
                        let x = Double(i)/180
                        let y = 0.29 + 0.09*sin(6*x+phase) + 0.045*sin(13*x-phase)
                        let top = point(x+0.07,y-0.31-0.04*sin(39*x+phase))
                        let base = point(x,y)
                        var ray = Path()
                        ray.move(to:top)
                        ray.addLine(to:base)
                        let alpha = 0.17 + 0.1*sin(17*x+phase)
                        let glow = Gradient(colors:[.clear,tint.opacity(alpha),.clear])
                        context.stroke(ray,with:.linearGradient(glow,startPoint:top,endPoint:base),lineWidth:w/65)
                    }
                }
            } else if scene == .orbit {
                var planet = context
                planet.translateBy(x:w*0.58,y:h*(0.29+0.035*sin(t/8)))
                planet.rotate(by:.radians(-0.25))
                let ring = Path(ellipseIn:CGRect(x:-h*0.36,y:-h*0.057,width:h*0.72,height:h*0.114))
                planet.stroke(ring,with:.color(colors[3].opacity(0.65)),lineWidth:h*0.019)
                let body = Path(ellipseIn:CGRect(x:-h*0.15,y:-h*0.15,width:h*0.3,height:h*0.3))
                planet.fill(body,with:.radialGradient(Gradient(colors:[colors[3],colors[2],colors[5]]),center:CGPoint(x:-h*0.08,y:-h*0.1),startRadius:0,endRadius:h*0.26))
                planet.clip(to:Path(CGRect(x:-h/2,y:0,width:h,height:h)))
                planet.stroke(ring,with:.color(colors[3].opacity(0.85)),lineWidth:h*0.019)
                disk(0.58+0.26*cos(t/9),0.29+0.11*sin(t/9),0.023,colors[3])
            } else {
                disk(sunX,sunY,scene == .moon ? 0.077 : 0.11,colors[3])
            }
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
                    let offset = (scene == .breeze || scene == .harbor) ? wave*0.32 + 0.013*sin(23*x+t*0.45+k) : wave
                    ridge.addLine(to:point(x,y+offset))
                }
                ridge.addLine(to:point(1,1)); ridge.closeSubpath()
                context.fill(ridge,with:.linearGradient(Gradient(colors:[colors[4+layer],colors[min(7,5+layer)]]),startPoint:point(0,y-0.09),endPoint:point(0,y+0.22)))
                context.stroke(ridge,with:.color(colors[3].opacity(scene == .amber ? 0.48 : 0.1)),lineWidth:h*0.002)
            }
            if scene == .neon {
                var city = context
                city.scaleBy(x:w,y:h)
                for i in 0..<2 {
                    city.fill(Self.skyline.towers[i],with:.color(colors[6+i]))
                    let light = i == 0 ? Color.cyan : Color.pink
                    city.fill(Self.skyline.roofs[i],with:.color(light))
                    for (phase, windows) in Self.skyline.lights[i].enumerated() {
                        let brightness = 0.45+0.35*sin(t+Double(phase)*2 * .pi/24)
                        city.fill(windows,with:.color(light.opacity(brightness)))
                    }
                }
            }
            if scene == .harbor {
                var cape = Path()
                cape.move(to:point(0,0.48))
                cape.addQuadCurve(to:point(0.51,0.68),control:point(0.38,0.41))
                cape.addLine(to:point(0,0.72))
                context.fill(cape,with:.color(colors[7]))
                var tower = Path()
                tower.move(to:point(0.22,0.51))
                tower.addLine(to:point(0.232,0.292))
                tower.addLine(to:point(0.254,0.292))
                tower.addLine(to:point(0.266,0.51))
                context.fill(tower,with:.color(colors[7]))
                let lamp = point(0.243,0.315)
                let end = 0.243+0.78*cos(t*0.55)
                var beam = Path()
                beam.move(to:lamp)
                beam.addLine(to:point(end,0.19))
                beam.addLine(to:point(end,0.37))
                context.fill(beam,with:.linearGradient(Gradient(colors:[colors[3].opacity(0.8),.clear]),startPoint:lamp,endPoint:point(end,0.28)))
                disk(0.243,0.315,0.014,colors[3])
            }
            if scene == .breeze || scene == .harbor {
                for i in 0..<80 {
                    let y = 0.56+0.42*random(i)
                    let x = sunX+(random(200+i)-0.5)*(y-0.29)+0.015*sin(t+Double(i))
                    context.fill(Path(ellipseIn:CGRect(x:x*w,y:y*h,width:w*random(99+i)*0.043,height:h*0.0028)),with:.color(.white.opacity(0.27+0.26*sin(t*1.4+Double(i)))))
                }
            }
            if scene == .neon {
                var rain = Array(repeating:Path(),count:8)
                for drop in Self.drops {
                    let y = (drop.y+t*drop.depth*0.4).truncatingRemainder(dividingBy:1.04)
                    let x = drop.x+0.035*sin(t*0.5+drop.phase)-0.04*y
                    rain[drop.group].move(to:point(x,y))
                    rain[drop.group].addLine(to:point(x-0.002,y+0.036))
                }
                for (i,path) in rain.enumerated() {
                    let depth = 0.5+(Double(i)+0.5)/8
                    context.stroke(path,with:.color(.cyan.opacity(depth*0.22)),lineWidth:h*0.0013)
                }
            }
            if [.snow,.blossom,.afterglow].contains(scene) {
                for i in 1...88 {
                    let depth = random(i+58)+0.5
                    let v = 0.039
                    let y = (random(230+i)+t*depth*v).truncatingRemainder(dividingBy:1.04)
                    let x = random(i)+0.035*sin(t*0.5+Double(i))-0.04*y
                    if scene == .blossom {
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
