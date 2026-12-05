import XCTest
import SwiftUI

final class LaunchURLTests: XCTestCase {
    func testRelayRoundTrip() {
        for target in ["spotify://", "shortcuts://run-shortcut?name=A%20B&input=x=1", "obsidian://open?vault=V&file=To-do.md"] {
            let relay = LaunchURL.relay(for: target)
            XCTAssertEqual(relay.scheme, "minimalhome")
            XCTAssertEqual(relay.host, "open")
            XCTAssertEqual(LaunchURL.target(fromRelay: relay)?.absoluteString, target)
        }
    }

    func testRelayWithoutTargetIsNil() {
        XCTAssertNil(LaunchURL.target(fromRelay: URL(string: "minimalhome://open")!))
        XCTAssertNil(LaunchURL.target(fromRelay: URL(string: "minimalhome://open?url=")!))
        XCTAssertNil(LaunchURL.target(fromRelay: URL(string: "minimalhome://add")!))
    }

    func testRelayNeverTargetsItself() {
        XCTAssertNil(LaunchURL.target(fromRelay: LaunchURL.relay(for: "minimalhome://open?url=x")))
    }

    func testObsidianNote() {
        XCTAssertEqual(LaunchURL.obsidianNote(vault: "My Vault", path: "To-do.md").absoluteString,
                       "obsidian://open?vault=My%20Vault&file=To-do.md")
    }
}

final class ThemeTests: XCTestCase {
    func testPaletteChoice() {
        XCTAssertEqual(Theme.palette(.system, scheme: .dark), Theme.dark)
        XCTAssertEqual(Theme.palette(.system, scheme: .light), Theme.light)
        XCTAssertEqual(Theme.palette(.light, scheme: .dark), Theme.light)
        XCTAssertEqual(Theme.palette(.dark, scheme: .light), Theme.dark)
    }

    func testHexColour() {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(Color(hex: 0x100F0F)).getRed(&r, green: &g, blue: &b, alpha: &a)
        XCTAssertEqual([r, g, b].map { Int(($0 * 255).rounded()) }, [16, 15, 15])
    }

    func testSheenCompensationShowsTheTargetColour() {
        // What reaches the screen is the drawn colour with white laid over it at the sheen's opacity.
        for t in [0.0, 0.25, 0.5, 0.75, 1.0] {
            let sheen = WidgetSheen.opacity(at: t)
            for target in [40.0 / 255, 39.0 / 255, 38.0 / 255] {
                let drawn = WidgetSheen.compensated(target, at: t)
                XCTAssertEqual(drawn * (1 - sheen) + sheen, target, accuracy: 0.0005)
            }
        }
    }

    func testSheenIsStrongestAtTheTop() {
        XCTAssertGreaterThan(WidgetSheen.opacity(at: 0), WidgetSheen.opacity(at: 1))
        XCTAssertLessThan(WidgetSheen.compensated(0.15, at: 0), WidgetSheen.compensated(0.15, at: 1))
    }

    func testSheenCompensationStopsAtBlack() {
        XCTAssertEqual(WidgetSheen.compensated(0.05, at: 0), 0)
    }

    func testDarkWidgetColourCanBeReachedUnderTheSheen() {
        // Every channel of the colour dark widgets show as must be brighter than the sheen alone.
        let channels = [16, 8, 0].map { Double((Theme.darkWidgetColour >> $0) & 0xFF) / 255 }
        for channel in channels {
            XCTAssertGreaterThan(WidgetSheen.compensated(channel, at: 0), 0)
        }
        XCTAssertEqual(WidgetSheen.stops(showing: Theme.darkWidgetColour).count, 9)
    }

    func testDarkWidgetHairlineStaysVisible() {
        XCTAssertEqual(Theme.darkWidget.background, Color(hex: Theme.darkWidgetColour))
        XCTAssertNotEqual(Theme.darkWidget.hairline, Theme.darkWidget.background)
        XCTAssertEqual(Theme.darkWidget.text, Theme.dark.text)
    }
}

final class TodoSnapshotTests: XCTestCase {
    func testCodableRoundTrip() throws {
        let snap = TodoSnapshot(items: [TodoItem(line: 2, text: "a", done: false)], updated: Date(timeIntervalSince1970: 10), problem: nil)
        let back = try JSONDecoder().decode(TodoSnapshot.self, from: JSONEncoder().encode(snap))
        XCTAssertEqual(back.items, snap.items)
        XCTAssertEqual(back.updated, snap.updated)
    }

    func testHidingPendingRemovesOnePerPendingText() {
        let items = [TodoItem(line: 0, text: "a", done: false), TodoItem(line: 1, text: "a", done: false), TodoItem(line: 2, text: "b", done: false)]
        XCTAssertEqual(TodoSnapshot.hiding(pending: ["a"], from: items).map(\.line), [1, 2])
        XCTAssertEqual(TodoSnapshot.hiding(pending: ["a", "a", "zzz"], from: items).map(\.line), [2])
    }
}
