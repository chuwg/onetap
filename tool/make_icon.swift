// 앱 아이콘을 그린다. 사용: swift tool/make_icon.swift <저장할 폴더>
import AppKit

let side: CGFloat = 1024

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha
    )
}

struct Look {
    let name: String
    let background: (top: CGColor, bottom: CGColor)
    let circle, check: CGColor
    let shadow: CGFloat
}

let looks = [
    Look(
        name: "light", background: (color(0xF28A6C), color(0xD95C42)),
        circle: color(0xFFFCF7), check: color(0xDD6549), shadow: 0.22
    ),
    Look(
        name: "dark", background: (color(0x2F2823), color(0x181411)),
        circle: color(0xF58D72), check: color(0xFFFCF7), shadow: 0
    ),
    // 색조 모드는 밝기만 쓰고 색은 사용자가 고른 것으로 바뀐다.
    Look(
        name: "tinted", background: (color(0x2A2A2A), color(0x141414)),
        circle: color(0xE6E6E6), check: color(0x1E1E1E), shadow: 0
    ),
]

func draw(_ look: Look) -> CGImage {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    // 앱스토어는 투명 채널이 있는 아이콘을 거절한다.
    let context = CGContext(
        data: nil, width: Int(side), height: Int(side), bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )!
    context.translateBy(x: 0, y: side)
    context.scaleBy(x: 1, y: -1)

    let gradient = CGGradient(
        colorsSpace: space, colors: [look.background.top, look.background.bottom] as CFArray, locations: [0, 1]
    )!
    context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: side), options: [])

    // 할 일을 끝낼 때 누르는 동그라미
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -22), blur: 50, color: color(0x7A2A18, look.shadow))
    context.setFillColor(look.circle)
    context.fillEllipse(in: CGRect(x: 187, y: 187, width: 650, height: 650))
    context.restoreGState()

    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.setStrokeColor(look.check)
    context.setLineWidth(88)
    context.move(to: CGPoint(x: 367, y: 522))
    context.addLine(to: CGPoint(x: 472, y: 627))
    context.addLine(to: CGPoint(x: 665, y: 415))
    context.strokePath()
    return context.makeImage()!
}

let folder = URL(filePath: CommandLine.arguments[1])
for look in looks {
    let data = NSBitmapImageRep(cgImage: draw(look)).representation(using: .png, properties: [:])!
    try data.write(to: folder.appending(path: "icon-\(look.name).png"))
}
