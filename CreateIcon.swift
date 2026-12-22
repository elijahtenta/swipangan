import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
let n = 1024
let space = CGColorSpaceCreateDeviceRGB()
let c = CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
func color(_ r:CGFloat,_ g:CGFloat,_ b:CGFloat,_ a:CGFloat=1)->CGColor { CGColor(red:r,green:g,blue:b,alpha:a) }
let rect=CGRect(x:64,y:64,width:896,height:896)
let rounded=CGPath(roundedRect:rect,cornerWidth:205,cornerHeight:205,transform:nil)
c.saveGState(); c.addPath(rounded); c.clip()
let gradient=CGGradient(colorsSpace:space,colors:[color(1,0.75,0.28),color(1,0.36,0.075),color(0.76,0.13,0.035)] as CFArray,locations:[0,0.56,1])!
c.drawLinearGradient(gradient,start:CGPoint(x:140,y:900),end:CGPoint(x:890,y:130),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
c.restoreGState()
c.setStrokeColor(color(1,0.84,0.48,0.5)); c.setLineWidth(7); c.addPath(rounded); c.strokePath()
let ink=color(0.13,0.065,0.055)
let eye=CGMutablePath()
eye.move(to:CGPoint(x:155,y:512))
eye.addCurve(to:CGPoint(x:869,y:512),control1:CGPoint(x:350,y:765),control2:CGPoint(x:674,y:765))
eye.addCurve(to:CGPoint(x:155,y:512),control1:CGPoint(x:674,y:259),control2:CGPoint(x:350,y:259)); eye.closeSubpath()
c.setShadow(offset:CGSize(width:0,height:-20),blur:32,color:color(0.32,0.09,0.005,0.42)); c.setFillColor(ink); c.addPath(eye); c.fillPath(); c.setShadow(offset:.zero,blur:0,color:nil)
let inner=CGMutablePath()
inner.move(to:CGPoint(x:205,y:512))
inner.addCurve(to:CGPoint(x:819,y:512),control1:CGPoint(x:370,y:697),control2:CGPoint(x:654,y:697))
inner.addCurve(to:CGPoint(x:205,y:512),control1:CGPoint(x:654,y:327),control2:CGPoint(x:370,y:327)); inner.closeSubpath()
c.saveGState(); c.addPath(inner); c.clip(); c.setFillColor(color(1,0.91,0.68)); c.fill(CGRect(x:195,y:285,width:640,height:450))
let center=CGPoint(x:512,y:512)
let iris=CGRect(x:337,y:337,width:350,height:350)
c.setFillColor(ink); c.fillEllipse(in:iris)
c.setFillColor(color(0.95,0.25,0.035)); c.fillEllipse(in:iris.insetBy(dx:12,dy:12))
c.setStrokeColor(color(0.32,0.09,0.035)); c.setLineWidth(8); c.strokeEllipse(in:iris.insetBy(dx:47,dy:47))
c.setFillColor(ink); c.fillEllipse(in:CGRect(x:462,y:462,width:100,height:100))
for i in 0..<3 {
    c.saveGState(); c.translateBy(x:center.x,y:center.y); c.rotate(by:CGFloat(i)*2*CGFloat.pi/3+CGFloat.pi/2)
    let motif=CGMutablePath()
    motif.move(to:CGPoint(x:119,y:-15))
    motif.addQuadCurve(to:CGPoint(x:127,y:25),control:CGPoint(x:154,y:5))
    motif.addCurve(to:CGPoint(x:87,y:60),control1:CGPoint(x:118,y:50),control2:CGPoint(x:101,y:60))
    motif.addQuadCurve(to:CGPoint(x:105,y:12),control:CGPoint(x:112,y:40))
    motif.addQuadCurve(to:CGPoint(x:119,y:-15),control:CGPoint(x:94,y:-5)); motif.closeSubpath()
    c.setFillColor(ink); c.addPath(motif); c.fillPath(); c.restoreGState()
}
c.setFillColor(color(1,0.92,0.72,0.88)); c.fillEllipse(in:CGRect(x:438,y:569,width:35,height:35))
c.restoreGState()
let out=URL(fileURLWithPath:CommandLine.arguments[1])
let d=CGImageDestinationCreateWithURL(out as CFURL,UTType.png.identifier as CFString,1,nil)!
CGImageDestinationAddImage(d,c.makeImage()!,nil); precondition(CGImageDestinationFinalize(d))
