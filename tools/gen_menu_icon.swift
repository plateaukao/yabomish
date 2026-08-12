import AppKit

// 產生系統輸入法選單風格圖示：黑色圓角鍵帽 + 鏤空「蝦」，純黑+alpha（模板式，系統自動反轉）
// 輸出：多解析度 tiff（16pt @1x/@2x）+ 預覽 png

func drawIcon(pixels: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx

    let s = CGFloat(pixels)
    let scale = s / 16.0

    // 鍵帽：接近滿版的圓角方塊（比照系統 A/あ/한 的比例）
    let inset = 0.5 * scale
    let radius = 3.6 * scale
    let rect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    NSColor.black.setFill()
    path.fill()

    // 「蝦」鏤空
    let fontSize = 11.5 * scale
    let font = NSFont(name: "PingFangTC-Semibold", size: fontSize) ?? NSFont.boldSystemFont(ofSize: fontSize)
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white]
    let str = NSAttributedString(string: "蝦", attributes: attrs)
    let size = str.size()
    ctx.cgContext.setBlendMode(.destinationOut)
    let origin = NSPoint(x: (s - size.width) / 2, y: (s - size.height) / 2 - 0.2 * scale)
    str.draw(at: origin)
    ctx.cgContext.setBlendMode(.normal)

    NSGraphicsContext.restoreGraphicsState()
    // 1x/2x：pixel 尺寸不同、point 尺寸都是 16
    rep.size = NSSize(width: 16, height: 16)
    return rep
}

// 轉灰階（W+A）：輸入法選單對單色圖示才會做深色模式自動反轉
func toGray(_ rep: NSBitmapImageRep) -> NSBitmapImageRep {
    let w = rep.pixelsWide, h = rep.pixelsHigh
    let gray = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
                                bitsPerSample: 8, samplesPerPixel: 2, hasAlpha: true, isPlanar: false,
                                colorSpaceName: .deviceWhite, bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: gray)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx
    rep.draw(in: NSRect(x: 0, y: 0, width: w, height: h))
    NSGraphicsContext.restoreGraphicsState()
    gray.size = NSSize(width: 16, height: 16)
    return gray
}

let rep1x = toGray(drawIcon(pixels: 16))
let rep2x = toGray(drawIcon(pixels: 32))
let tiff = NSBitmapImageRep.representationOfImageReps(in: [rep1x, rep2x], using: .tiff, properties: [:])!
let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
try! tiff.write(to: URL(fileURLWithPath: outDir + "/icon_keycap.tiff"))

// 預覽：大尺寸 + 模擬深色選單（反轉）
let big = drawIcon(pixels: 128)
try! big.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outDir + "/preview_light.png"))

// 深色選單模擬：系統會把黑色反白 → 白鍵帽、鏤空處透出深色背景
let sim = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 128, pixelsHigh: 128,
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let simCtx = NSGraphicsContext(bitmapImageRep: sim)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = simCtx
NSColor(calibratedWhite: 0.17, alpha: 1).setFill()
NSRect(x: 0, y: 0, width: 128, height: 128).fill()
let bigImg = NSImage()
bigImg.addRepresentation(big)
// 反轉：用白色重繪鍵帽形狀
simCtx.cgContext.saveGState()
simCtx.cgContext.translateBy(x: 0, y: 0)
if let ci = CIImage(bitmapImageRep: big) {
    let inverted = ci.applyingFilter("CIColorInvert")
    // 只反轉 RGB，alpha 不變 → 黑鍵帽變白，鏤空仍透明
    let ciCtx = CIContext()
    if let cg = ciCtx.createCGImage(inverted, from: inverted.extent) {
        simCtx.cgContext.draw(cg, in: CGRect(x: 0, y: 0, width: 128, height: 128))
    }
}
simCtx.cgContext.restoreGState()
NSGraphicsContext.restoreGraphicsState()
try! sim.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outDir + "/preview_dark.png"))

print("done")
