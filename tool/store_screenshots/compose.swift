// Composes App Store marketing screenshots from raw simulator captures:
// brand gradient, a caption, and the capture in a rounded device frame.
// Writes two sets: `6.3/` (1206×2622, the required iPhone size, Dynamic
// Island medium display) and `6.9/` (1320×2868, optional). The layout is
// drawn on a 1320-wide canvas and scaled, so both sets look the same.
//
// Run from mobile/ (captures from the iPhone 17 Pro simulator):
//   swift tool/store_screenshots/compose.swift <captures dir> <output dir>
// Captures are read by name (see `shots` below); missing ones are skipped.
import AppKit
import CoreText

let args = CommandLine.arguments
guard args.count == 3 else {
  print("usage: compose.swift <captures dir> <output dir>")
  exit(2)
}
let inputDir = URL(fileURLWithPath: args[1])
let outputDir = URL(fileURLWithPath: args[2])
try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

// The app's own font, so captions match the screens.
for weight in ["SemiBold", "Medium"] {
  let url = URL(fileURLWithPath: "assets/fonts/poppins/Poppins-\(weight).ttf")
  CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
}

struct Shot {
  let file: String
  let title: String
  let subtitle: String
}

let shots: [Shot] = [
  Shot(file: "01-home.png", title: "Shop Taobao, 1688\nand Weidian",
       subtitle: "One app for China's top marketplaces"),
  Shot(file: "02-search.png", title: "Find it in seconds",
       subtitle: "Search by keyword, product link or photo"),
  Shot(file: "03-product.png", title: "Every detail\nbefore you buy",
       subtitle: "Photos, prices and shipping info in English"),
  Shot(file: "04-sku.png", title: "Pick the exact item",
       subtitle: "Choose colour, size and quantity"),
  Shot(file: "05-cart.png", title: "One cart for every shop",
       subtitle: "Check out items from different stores together"),
  Shot(file: "06-orders.png", title: "Follow every order",
       subtitle: "See each purchase from payment to warehouse"),
]

// Layout units: a 1320×2868 canvas.
let width: CGFloat = 1320
let height: CGFloat = 2868
let outputs: [(folder: String, width: Int, height: Int)] = [
  ("6.3", 1206, 2622),
  ("6.9", 1320, 2868),
]
let top = NSColor(srgbRed: 1.0, green: 0.416, blue: 0.0, alpha: 1) // #FF6A00
let bottom = NSColor(srgbRed: 0.812, green: 0.047, blue: 0.008, alpha: 1) // #CF0C02

func font(_ name: String, _ size: CGFloat) -> NSFont {
  NSFont(name: name, size: size) ?? NSFont.systemFont(ofSize: size, weight: .semibold)
}

func drawCentered(_ text: String, font: NSFont, color: NSColor, top y: CGFloat,
                  lineHeight: CGFloat) -> CGFloat {
  let style = NSMutableParagraphStyle()
  style.alignment = .center
  style.minimumLineHeight = lineHeight
  style.maximumLineHeight = lineHeight
  let attributed = NSAttributedString(string: text, attributes: [
    .font: font, .foregroundColor: color, .paragraphStyle: style,
  ])
  let box = attributed.boundingRect(
    with: NSSize(width: width - 160, height: 1000),
    options: [.usesLineFragmentOrigin])
  // AppKit's y axis points up.
  attributed.draw(with: NSRect(x: 80, y: height - y - box.height,
                               width: width - 160, height: box.height),
                  options: [.usesLineFragmentOrigin])
  return y + box.height
}

for shot in shots {
  let source = inputDir.appendingPathComponent(shot.file)
  guard let capture = NSImage(contentsOf: source) else {
    print("skip \(shot.file): not found")
    continue
  }
  for output in outputs {
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: output.width, pixelsHigh: output.height,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: output.width, height: output.height)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  // Draw in layout units; the pixel size comes from `output`.
  let transform = NSAffineTransform()
  transform.scaleX(by: CGFloat(output.width) / width,
                   yBy: CGFloat(output.height) / height)
  transform.concat()

  NSGradient(starting: top, ending: bottom)!
    .draw(in: NSRect(x: 0, y: 0, width: width, height: height), angle: -90)

  var y: CGFloat = 170
  y = drawCentered(shot.title, font: font("Poppins-SemiBold", 96), color: .white,
                   top: y, lineHeight: 118)
  _ = drawCentered(shot.subtitle, font: font("Poppins-Medium", 46),
                   color: NSColor.white.withAlphaComponent(0.88),
                   top: y + 34, lineHeight: 62)

  // Device: the capture scaled into a dark rounded bezel, bleeding off the
  // bottom edge.
  let screenWidth: CGFloat = 1040
  let scale = screenWidth / capture.size.width
  let screenHeight = capture.size.height * scale
  let bezel: CGFloat = 22
  let deviceTop: CGFloat = 760
  let deviceRect = NSRect(
    x: (width - screenWidth) / 2 - bezel,
    y: height - deviceTop - screenHeight - bezel * 2,
    width: screenWidth + bezel * 2, height: screenHeight + bezel * 2)

  let shadow = NSShadow()
  shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
  shadow.shadowBlurRadius = 60
  shadow.shadowOffset = NSSize(width: 0, height: -24)
  NSGraphicsContext.saveGraphicsState()
  shadow.set()
  NSColor(srgbRed: 0.08, green: 0.08, blue: 0.09, alpha: 1).setFill()
  NSBezierPath(roundedRect: deviceRect, xRadius: 132, yRadius: 132).fill()
  NSGraphicsContext.restoreGraphicsState()

  let screenRect = deviceRect.insetBy(dx: bezel, dy: bezel)
  NSGraphicsContext.saveGraphicsState()
  NSBezierPath(roundedRect: screenRect, xRadius: 112, yRadius: 112).addClip()
  capture.draw(in: screenRect)
  NSGraphicsContext.restoreGraphicsState()

  NSGraphicsContext.restoreGraphicsState()
  let png = rep.representation(using: .png, properties: [:])!
  let folder = outputDir.appendingPathComponent(output.folder)
  try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  let out = folder.appendingPathComponent(shot.file)
  try png.write(to: out)
  print("wrote \(out.path)")
  }
}
