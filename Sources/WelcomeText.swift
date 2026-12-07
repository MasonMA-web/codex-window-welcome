import AppKit
import CoreImage
import CoreText

/// Text is rendered locally at playback time. No external tools or API calls are needed.
enum WelcomeFont: String, CaseIterable, Identifiable {
    case theme, system, rounded, serif, monospaced
    var id: String { rawValue }
    var title: String {
        switch self {
        case .theme: return "跟随主题"
        case .system: return "系统默认"
        case .rounded: return "圆角"
        case .serif: return "衬线"
        case .monospaced: return "等宽"
        }
    }
    func font(size: CGFloat, style: AnimationStyle) -> NSFont {
        let design: NSFontDescriptor.SystemDesign
        switch self {
        case .theme: design = style == .glass ? .rounded : .default
        case .system: design = .default
        case .rounded: design = .rounded
        case .serif: design = .serif
        case .monospaced: design = .monospaced
        }
        let base = NSFont.systemFont(ofSize: size, weight: style == .glass ? .semibold : .medium)
        return base.fontDescriptor.withDesign(design).flatMap { NSFont(descriptor: $0, size: size) } ?? base
    }
}

struct WelcomeTextSettings: Equatable {
    static let defaultText = "Hello, Mason."
    static let maximumLength = 48
    var text: String
    var font: WelcomeFont
    static func normalized(_ input: String) -> String {
        input.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
    }
    static func valid(_ input: String) -> Bool {
        let text = normalized(input)
        return !text.isEmpty && text.count <= maximumLength && !text.unicodeScalars.contains { CharacterSet.controlCharacters.contains($0) }
    }
}

/// Renders a reference-size transparent image which can also be used by thumbnail previews.
final class WelcomeTextRenderer {
    static let shared = WelcomeTextRenderer()
    private let context = CIContext(options: [.cacheIntermediates: true])
    private let canvas = CGRect(x: 0, y: 0, width: 1280, height: 720)
    private let glassKernel = CIKernel(source: """
        kernel vec4 welcomeGlass(sampler backdrop, sampler glyph, sampler height, float time) {
            vec2 p = destCoord();
            float a = sample(glyph, samplerTransform(glyph, p)).a;
            float l = sample(height, samplerTransform(height, p + vec2(-2.0,0.0))).r;
            float r = sample(height, samplerTransform(height, p + vec2(2.0,0.0))).r;
            float d = sample(height, samplerTransform(height, p + vec2(0.0,-2.0))).r;
            float u = sample(height, samplerTransform(height, p + vec2(0.0,2.0))).r;
            vec2 slope = vec2(r-l,u-d) * 2.4;
            vec3 normal = normalize(vec3(-slope,1.0));
            vec2 shift = slope * 30.0;
            vec3 color = sample(backdrop, samplerTransform(backdrop,p+shift)).rgb;
            float edge = min(1.0,length(slope));
            vec3 light = normalize(vec3(-0.55,0.7,0.76));
            float spec = pow(max(0.0,dot(normal,light)),22.0);
            float shade = max(0.0,dot(slope,vec2(0.5,-0.6)));
            color += vec3(spec * 0.43);
            color -= vec3(0.20,0.18,0.15) * shade;
            color -= vec3(0.025) * edge;
            return vec4(clamp(color,0.0,1.0) * a,a);
        }
        """)

    var supportsRefraction: Bool { glassKernel != nil }

    func image(settings: WelcomeTextSettings, style: AnimationStyle, time: Double,
               background: CIImage, radii: [Double]) -> CGImage? {
        let mask = NSImage(size: canvas.size)
        mask.lockFocus()
        NSColor.clear.setFill(); canvas.fill(using: .copy)
        let collapseStart = style == .classic ? 4.0 : 3.8
        let collapseDuration = style == .classic ? 0.65 : 0.95
        let collapse = ease((time - collapseStart) / collapseDuration)
        let sx = 1 - 0.66 * collapse
        let sy = max(0.008, 1 - 0.986 * collapse)
        NSGraphicsContext.saveGraphicsState()
        let transform = NSAffineTransform()
        transform.translateX(by: 640, yBy: 360)
        transform.scaleX(by: sx, yBy: sy)
        transform.translateX(by: -640, yBy: -360)
        transform.concat()
        let baseSize: CGFloat = style == .classic ? 96 : 120
        let initialFont = settings.font.font(size: baseSize, style: style)
        let text = settings.text
        let rawWidth = (text as NSString).size(withAttributes: [.font: initialFont]).width
        let font = settings.font.font(size: baseSize * min(1, 1100 / max(1, rawWidth)), style: style)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white]
        let fullSize = (text as NSString).size(withAttributes: attributes)
        let origin = NSPoint(x: (1280 - fullSize.width) / 2, y: (720 - fullSize.height) / 2)
        let cadence = min(style == .classic ? 0.16 : 0.085, 2.0 / Double(max(1, text.count)))
        var prefix = ""
        for (index, character) in text.enumerated() {
            let entered = ease((time - 0.5 - Double(index) * cadence) / (style == .classic ? 0.22 : 0.5))
            let opacity = entered * (1 - ease((collapse - 0.75) / 0.25))
            var properties = attributes
            properties[.foregroundColor] = NSColor.white.withAlphaComponent(opacity)
            let x = origin.x + (prefix as NSString).size(withAttributes: attributes).width
            String(character).draw(at: NSPoint(x: x, y: origin.y), withAttributes: properties)
            prefix.append(character)
        }
        NSGraphicsContext.restoreGraphicsState()
        let bridgeStart = style == .classic ? 4.05 : 4.15
        if time > bridgeStart {
            let path = NSBezierPath()
            for index in 0...360 {
                let u = Double(index) / 360
                let point = NSPoint(x: 640 + (u - 0.5) * (style == .classic ? 390 : 370),
                                    y: 360 - (style == .classic ? 12 : 9) * sin(u * .pi * 2))
                if index == 0 { path.move(to: point) } else { path.line(to: point) }
            }
            path.lineWidth = style == .classic ? 3 : 4
            path.lineCapStyle = .round
            NSColor.white.withAlphaComponent(ease((time - bridgeStart) / 0.5)).setStroke()
            path.stroke()
        }
        mask.unlockFocus()
        var rect = canvas
        guard let maskCG = mask.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { return nil }
        let maskCI = CIImage(cgImage: maskCG).transformed(by: CGAffineTransform(scaleX: 1280 / CGFloat(maskCG.width), y: 720 / CGFloat(maskCG.height)))
        let transparent = CIImage(color: .clear).cropped(to: canvas)
        if style == .classic {
            let ink = NSImage(size: canvas.size)
            ink.lockFocus()
            let colors: [NSColor] = [NSColor(srgbRed:0.38,green:0.73,blue:0.27,alpha:1),
                NSColor(srgbRed:0.99,green:0.85,blue:0.22,alpha:1),
                NSColor(srgbRed:0.98,green:0.62,blue:0.18,alpha:1),
                NSColor(srgbRed:0.96,green:0.30,blue:0.42,alpha:1),
                NSColor(srgbRed:0.72,green:0.29,blue:0.81,alpha:1),
                NSColor(srgbRed:0.29,green:0.60,blue:0.96,alpha:1)]
            NSGradient(colors: colors)?.draw(from: NSPoint(x: origin.x, y: 0), to: NSPoint(x: origin.x + fullSize.width, y: 0), options: [.drawsBeforeStartingLocation, .drawsAfterEndingLocation])
            ink.unlockFocus()
            guard let inkCG = ink.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { return nil }
            let filtered = CIImage(cgImage: inkCG).transformed(by: CGAffineTransform(scaleX: 1280 / CGFloat(inkCG.width), y: 720 / CGFloat(inkCG.height))).applyingFilter("CIBlendWithAlphaMask", parameters: [kCIInputBackgroundImageKey: transparent, kCIInputMaskImageKey: maskCI])
            return context.createCGImage(filtered, from: canvas)
        }
        let backdrop = background.cropped(to: canvas).clampedToExtent()
        let height = maskCI.clampedToExtent().applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 3.0])
        if let result = glassKernel?.apply(extent: canvas, roiCallback: { _, rect in rect.insetBy(dx: -90, dy: -90) }, arguments: [backdrop, maskCI, height, time]) {
            return context.createCGImage(result, from: canvas)
        }
        let refracted = backdrop.applyingFilter("CIGlassDistortion", parameters: ["inputTexture": height, "inputCenter": CIVector(x: 640, y: 360), "inputScale": 35])
        let filtered = refracted.applyingFilter("CIBlendWithAlphaMask", parameters: [kCIInputBackgroundImageKey: transparent, kCIInputMaskImageKey: maskCI])
        return context.createCGImage(filtered, from: canvas)
    }
}

final class WelcomeTextView: NSView {
    override var isFlipped: Bool { true }
    var settings: WelcomeTextSettings
    let style: AnimationStyle
    let radii: [Double]
    var time = 0.0
    var background: CIImage?
    init(settings: WelcomeTextSettings, style: AnimationStyle, radii: [Double]) {
        self.settings = settings; self.style = style; self.radii = radii
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ dirtyRect: NSRect) {
        guard let bg = background ?? Bundle.main.url(forResource: style == .classic ? "classic-clean-poster" : "glass-clean-poster", withExtension: "jpg").flatMap({ CIImage(contentsOf: $0) }),
              let image = WelcomeTextRenderer.shared.image(settings: settings, style: style, time: time, background: bg, radii: radii) else { return }
        let scale = min(bounds.width / 1280, bounds.height / 720)
        let destination = NSRect(x: bounds.midX - 640 * scale, y: bounds.midY - 360 * scale, width: 1280 * scale, height: 720 * scale)
        NSImage(cgImage: image, size: NSSize(width: 1280, height: 720))
            .draw(in: destination, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}
