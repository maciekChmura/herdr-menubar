import AppKit
import Testing
@testable import HerdrMenubar

struct KitchenIconsTests {
    @Test func eachStateHasItsOwnSymbolAndColor() {
        #expect(KitchenIcons.icon(for: .blocked) == .init(symbol: "hand.raised.fill", color: .systemOrange))
        #expect(KitchenIcons.icon(for: .working) == .init(symbol: "frying.pan.fill", color: .systemGreen))
        #expect(KitchenIcons.icon(for: .done) == .init(symbol: "bell.fill", color: .systemBlue))
        #expect(KitchenIcons.icon(for: .idle) == .init(symbol: "frying.pan", color: .systemGray))
        #expect(KitchenIcons.icon(for: .unknown) == .init(symbol: "questionmark.circle", color: .systemGray))
        #expect(KitchenIcons.background == .init(symbol: "timer", color: .systemGreen))
    }

    @Test func everySymbolExistsOnThisMac() {
        let symbols = AgentStatus.allCases.map { KitchenIcons.icon(for: $0).symbol } + [KitchenIcons.background.symbol, MenuBarLabel.allIdleSymbol]
        for symbol in symbols {
            #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "\(symbol) is missing")
        }
    }

    @Test func anIdleAgentWithBackgroundJobsGetsTheTimerInItsRow() {
        #expect(KitchenIcons.rowIcon(for: .idle, hasBackgroundJobs: true) == KitchenIcons.background)
        #expect(KitchenIcons.rowIcon(for: .idle, hasBackgroundJobs: false) == KitchenIcons.icon(for: .idle))
        #expect(KitchenIcons.rowIcon(for: .done, hasBackgroundJobs: true) == KitchenIcons.icon(for: .done), "Still waiting to be seen")
    }

    @Test(arguments: AgentStatus.allCases)
    func menuIconsKeepTheirColorsAndShareASizeSoTitlesLineUp(status: AgentStatus) {
        let icon = KitchenIcons.menuIcon(for: status)
        #expect(icon.isTemplate == false, "A template image would be tinted black or white")
        #expect(icon.size == KitchenIcons.menuIconSize)
        #expect(KitchenIcons.menuIconSize.width >= KitchenIcons.size(of: KitchenIcons.icon(for: status).symbol).width)
    }

    @Test func theBitmapForTheMenuBarIsDrawnAtTheScreensScale() throws {
        let icon = KitchenIcons.icon(for: .working)
        let bitmap = try #require(KitchenIcons.bitmap(icon, color: NSColor.systemGreen.cgColor, scale: 2))
        let size = KitchenIcons.size(of: icon.symbol)

        #expect(bitmap.width == Int(size.width) * 2)
        #expect(bitmap.height == Int(size.height) * 2)
        #expect(size.width == size.width.rounded() && size.height == size.height.rounded(), "Whole points, so it isn't blurred")
    }
}
