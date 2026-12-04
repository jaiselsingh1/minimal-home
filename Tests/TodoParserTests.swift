import XCTest

final class TodoParserTests: XCTestCase {
    func testParsesOpenAndDoneItems() {
        XCTAssertEqual(TodoParser.parse("- [ ] a\n- [x] b\n"), [
            TodoItem(line: 0, text: "a", done: false),
            TodoItem(line: 1, text: "b", done: true),
        ])
    }

    func testRecognisesStarBulletAndCapitalX() {
        XCTAssertEqual(TodoParser.parse("* [ ] a\n- [X] b"), [
            TodoItem(line: 0, text: "a", done: false),
            TodoItem(line: 1, text: "b", done: true),
        ])
    }

    func testIgnoresLinesThatAreNotTopLevelItems() {
        let note = "  - [ ] sub\n- [] a\n-[ ] a\ntext - [ ] a\n- [ ] \n\t- [ ] tab"
        XCTAssertEqual(TodoParser.parse(note), [])
    }

    func testLineNumbersCountEveryLine() {
        let note = "# Today\n\nsome prose\n- [ ] a\n\n## Later\n- [ ] b\n"
        XCTAssertEqual(TodoParser.parse(note).map(\.line), [3, 6])
    }

    func testTickMarksTheLine() {
        XCTAssertEqual(TodoParser.tick("- [ ] a\n- [ ] b\n", line: 1, text: "b"), "- [ ] a\n- [x] b\n")
    }

    func testTickFindsItemWhenLineIsStale() {
        XCTAssertEqual(TodoParser.tick("# T\n- [ ] a\n- [ ] b\n", line: 0, text: "b"), "# T\n- [ ] a\n- [x] b\n")
    }

    func testTickNeverHitsADifferentItem() {
        XCTAssertNil(TodoParser.tick("- [ ] a\n- [ ] b\n", line: 0, text: "gone"))
    }

    func testTickOfDoneItemIsNil() {
        XCTAssertNil(TodoParser.tick("- [x] a\n", line: 0, text: "a"))
    }

    func testTickWithDuplicatesAndStaleLineTicksOnlyFirst() {
        XCTAssertEqual(TodoParser.tick("x\n- [ ] a\n- [ ] a\n", line: 0, text: "a"), "x\n- [x] a\n- [ ] a\n")
    }

    func testTickWithDuplicatesHonoursExactLine() {
        XCTAssertEqual(TodoParser.tick("- [ ] a\n- [ ] a\n", line: 1, text: "a"), "- [ ] a\n- [x] a\n")
    }

    func testWindowsLineEndingsArePreserved() {
        let note = "# T\r\n- [ ] a\r\n- [ ] b\r\n"
        XCTAssertEqual(TodoParser.parse(note).map(\.text), ["a", "b"])
        XCTAssertEqual(TodoParser.tick(note, line: 2, text: "b"), "# T\r\n- [ ] a\r\n- [x] b\r\n")
        XCTAssertEqual(TodoParser.append(note, text: "c"), "# T\r\n- [ ] a\r\n- [ ] b\r\n- [ ] c\r\n")
    }

    func testTickKeepsMissingTrailingNewline() {
        XCTAssertEqual(TodoParser.tick("- [ ] a", line: 0, text: "a"), "- [x] a")
    }

    func testAppend() {
        XCTAssertEqual(TodoParser.append("- [ ] a", text: "b"), "- [ ] a\n- [ ] b\n")
        XCTAssertEqual(TodoParser.append("- [ ] a\n", text: "b"), "- [ ] a\n- [ ] b\n")
        XCTAssertEqual(TodoParser.append("", text: "b"), "- [ ] b\n")
    }

    func testAppendTrimsAndRejectsEmpty() {
        XCTAssertEqual(TodoParser.append("x\n", text: "  b \n"), "x\n- [ ] b\n")
        XCTAssertEqual(TodoParser.append("x\n", text: "   "), "x\n")
        XCTAssertEqual(TodoParser.append("x\n", text: "two\nlines"), "x\n- [ ] two lines\n")
    }

    func testPreservesOtherContentAndUnicode() {
        let note = "# Tâches ✅\n- [ ] café ☕️\nnotes — here\n"
        XCTAssertEqual(TodoParser.tick(note, line: 1, text: "café ☕️"), "# Tâches ✅\n- [x] café ☕️\nnotes — here\n")
    }
}
