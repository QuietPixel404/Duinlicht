import Foundation
import CoreGraphics
import ImageIO

let palettes = [
    [0x345094,0xff9375,0xffefb8,0xd66a64,0x964367,0x502e60,0x241d47],
    [0x035677,0x88e0cc,0xfff3cf,0x57b8b2,0x23899a,0x135477,0x082e54],
    [0x100e39,0x7462ae,0xe4ddff,0x65568e,0x443d7c,0x242453,0x0b1230],
    [0x9c4461,0xffcf87,0xfff5cc,0xe59158,0xb35d45,0x793f45,0x402c41]
]
func color(_ n:Int) -> CGColor {
    CGColor(red:CGFloat(n >> 16)/255,green:CGFloat((n >> 8)&255)/255,blue:CGFloat(n&255)/255,alpha:1)
}
func draw(_ index:Int, icon:Bool = false) {
    let w = icon ? 1024 : 5120, h = icon ? 1024 : 2880
    let space = CGColorSpaceCreateDeviceRGB()
    let c = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    if icon {
        c.addPath(CGPath(roundedRect:CGRect(x:94,y:94,width:836,height:836),cornerWidth:189,cornerHeight:189,transform:nil))
        c.clip()
        c.translateBy(x:94,y:94)
        c.scaleBy(x:0.836,y:0.836)
    }
    let p = palettes[index].map(color)
    func fill(_ a:Int,_ b:Int,_ top:Double,_ bottom:Double) {
        let gradient = CGGradient(colorsSpace:space,colors:[p[a],p[b]] as CFArray,locations:nil)!
        c.drawLinearGradient(gradient,start:CGPoint(x:0,y:top),end:CGPoint(x:0,y:bottom),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
    }
    let height = Double(h), width = Double(w)
    fill(0,1,height,height*0.43)
    let radius = height * (icon ? 0.177 : 0.105)
    let x = width * (icon ? 0.56 : [0.69,0.32,0.74,0.44][index])
    c.setFillColor(p[2])
    c.setShadow(offset:.zero,blur:radius*0.65,color:p[2].copy(alpha:0.6))
    c.fillEllipse(in:CGRect(x:x-radius,y:height*0.61-radius,width:radius*2,height:radius*2))
    c.setShadow(offset:.zero,blur:0,color:nil)
    for i in 0..<4 {
        c.saveGState()
        c.move(to:.zero)
        let base = 0.48 - Double(i)*0.115
        for j in 0...1200 {
            let t = Double(j)/1200
            let phase = Double(index)*1.8 + Double(i)*2.1
            let wave = 0.076*sin(t*6+phase) + 0.034*cos(t*11-phase)
            c.addLine(to:CGPoint(x:t*width,y:(base+wave)*height))
        }
        c.addLine(to:CGPoint(x:w,y:0))
        c.closePath()
        c.clip()
        fill(i+3,min(i+4,6),height*(base+0.07),height*(base-0.23))
        c.restoreGState()
    }
    let path = "Assets/" + (icon ? "icon" : "dune-\(index)") + ".png"
    let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath:path) as CFURL,"public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(out,c.makeImage()!,nil)
    precondition(CGImageDestinationFinalize(out))
}
draw(0,icon:true)
for i in palettes.indices { draw(i) }
