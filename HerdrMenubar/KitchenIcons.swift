import AppKit

/// The look of the "Kitchen icons" style: an SF Symbol per state, in the state's color. The agents are cooks:
/// a frying pan while one works, a raised hand when it needs you, a bell when its work is ready, and a timer
/// for what it left running in the background. See "Kitchen icons" in `docs/PRD.md`.
enum KitchenIcons {
    struct Icon: Equatable {
        let symbol: String
        let color: NSColor
    }

    /// The symbols' size in points, which makes them about as tall as the menu bar's text.
    static let pointSize: CGFloat = 12

    static func icon(for status: AgentStatus) -> Icon {
        switch status {
        case .blocked: Icon(symbol: "hand.raised.fill", color: .systemOrange)
        case .working: Icon(symbol: "frying.pan.fill", color: .systemGreen)
        case .done: Icon(symbol: "bell.fill", color: .systemBlue)
        // An empty pan. Only in the menu's rows: the menu bar leaves idle agents out.
        case .idle: Icon(symbol: "frying.pan", color: .systemGray)
        case .unknown: Icon(symbol: "questionmark.circle", color: .systemGray)
        }
    }

    /// Something an agent started is still running. Green, like working.
    static let background = Icon(symbol: "timer", color: .systemGreen)

    /// One agent's icon, in the menu's rows and with one icon per agent in the menu bar. An idle agent with
    /// background jobs gets the timer; a done one keeps its bell, because it's still waiting to be seen.
    static func rowIcon(for status: AgentStatus, hasBackgroundJobs: Bool) -> Icon {
        status == .idle && hasBackgroundJobs ? background : icon(for: status)
    }

    /// The symbol in `color`, or in the color it's drawn over when `color` is nil.
    static func image(_ symbol: String, color: NSColor?) -> NSImage? {
        var configuration = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .medium)
        if let color {
            configuration = configuration.applying(.init(paletteColors: [color]))
        }
        return NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(configuration)
    }

    /// The symbol's size in whole points, so it sits on the pixel grid.
    static func size(of symbol: String) -> CGSize {
        let size = image(symbol, color: nil)?.size ?? .zero
        return CGSize(width: size.width.rounded(.up), height: size.height.rounded(.up))
    }

    /// The icon as a bitmap for a Core Animation layer, `scale` pixels per point. `color` is the icon's color
    /// as it looks in the menu bar; see `StatusDotsView`.
    static func bitmap(_ icon: Icon, color: CGColor, scale: CGFloat) -> CGImage? {
        guard let image = image(icon.symbol, color: NSColor(cgColor: color)) else { return nil }
        let size = size(of: icon.symbol)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return nil }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: centered(image.size, in: size))
        NSGraphicsContext.restoreGraphicsState()
        return rep.cgImage
    }

    /// The menu icons' size: room for the widest symbol, so every row's title starts in the same place.
    static let menuIconSize: NSSize = {
        let sizes = (AgentStatus.allCases.map { icon(for: $0).symbol } + [background.symbol]).map(size(of:))
        return NSSize(width: sizes.map(\.width).max() ?? 0, height: sizes.map(\.height).max() ?? 0)
    }()

    /// The still icon shown before an agent's title in the menu. A non-template image, so it keeps its color.
    static func menuIcon(for status: AgentStatus, hasBackgroundJobs: Bool = false) -> NSImage {
        let icon = rowIcon(for: status, hasBackgroundJobs: hasBackgroundJobs)
        let canvas = menuIconSize
        let image = NSImage(size: canvas, flipped: false) { _ in
            guard let symbol = Self.image(icon.symbol, color: icon.color) else { return false }
            symbol.draw(in: centered(symbol.size, in: canvas))
            return true
        }
        image.isTemplate = false
        return image
    }

    private static func centered(_ size: CGSize, in canvas: CGSize) -> CGRect {
        CGRect(x: (canvas.width - size.width) / 2, y: (canvas.height - size.height) / 2, width: size.width, height: size.height)
    }
}
