import XCTest

final class NoteFileTests: XCTestCase {
    private var folder: URL!
    private var note: URL { folder.appending(path: "To-do.md") }

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "notefile-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: folder)
    }

    func testReadingAMissingNoteCreatesNothing() throws {
        XCTAssertNil(try NoteFile.read(note))
        XCTAssertFalse(FileManager.default.fileExists(atPath: note.path))
    }

    func testANoteStillInICloudIsNotTreatedAsMissing() throws {
        try Data().write(to: folder.appending(path: ".To-do.md.icloud"))
        XCTAssertThrowsError(try NoteFile.read(note)) { XCTAssertEqual($0 as? VaultError, .notDownloaded) }
        XCTAssertThrowsError(try NoteFile.update(note) { $0 + "- [ ] a\n" }) { XCTAssertEqual($0 as? VaultError, .notDownloaded) }
        XCTAssertFalse(FileManager.default.fileExists(atPath: note.path))
    }

    func testUpdateKeepsWindowsLineEndingsAndEverythingElse() throws {
        try Data("# T\r\n- [ ] a\r\n- [ ] b".utf8).write(to: note)
        XCTAssertTrue(try NoteFile.update(note) { TodoParser.tick($0, line: 1, text: "a") })
        XCTAssertEqual(try String(contentsOf: note, encoding: .utf8), "# T\r\n- [x] a\r\n- [ ] b")
    }

    func testUpdateThatChangesNothingDoesNotRewriteTheFile() throws {
        try Data("- [ ] a\n".utf8).write(to: note)
        let before = try FileManager.default.attributesOfItem(atPath: note.path)[.systemFileNumber] as? Int
        XCTAssertFalse(try NoteFile.update(note) { _ in nil })
        XCTAssertFalse(try NoteFile.update(note) { $0 })
        let after = try FileManager.default.attributesOfItem(atPath: note.path)[.systemFileNumber] as? Int
        XCTAssertEqual(before, after)
    }

    func testUpdateCreatesAMissingNoteAndItsFolder() throws {
        let nested = folder.appending(path: "lists").appending(path: "To-do.md")
        XCTAssertTrue(try NoteFile.update(nested) { TodoParser.append($0, text: "a") })
        XCTAssertEqual(try String(contentsOf: nested, encoding: .utf8), "- [ ] a\n")
    }

    func testANoteThatIsNotTextIsLeftAlone() throws {
        let bytes = Data([0x2D, 0x20, 0x5B, 0x20, 0x5D, 0x20, 0xFF, 0xFE, 0x0A])
        try bytes.write(to: note)
        XCTAssertThrowsError(try NoteFile.read(note))
        XCTAssertThrowsError(try NoteFile.update(note) { $0 + "- [ ] a\n" })
        XCTAssertEqual(try Data(contentsOf: note), bytes)
    }

    func testAFolderIsAVaultOnlyWithObsidianSettingsInside() throws {
        XCTAssertFalse(VaultAccess.looksLikeVault(folder))
        try FileManager.default.createDirectory(at: folder.appending(path: ".obsidian"), withIntermediateDirectories: true)
        XCTAssertTrue(VaultAccess.looksLikeVault(folder))
    }

    func testTicksMadeAtTheSameTimeAllLand() throws {
        let count = 24
        try Data((0..<count).map { "- [ ] item \($0)\n" }.joined().utf8).write(to: note)
        let url = note
        DispatchQueue.concurrentPerform(iterations: count) { index in
            _ = try? NoteFile.update(url) { TodoParser.tick($0, line: index, text: "item \(index)") }
        }
        let open = TodoParser.parse(try String(contentsOf: note, encoding: .utf8)).filter { !$0.done }
        XCTAssertEqual(open.map(\.text), [])
    }
}

final class PendingTicksTests: XCTestCase {
    func testApplyTicksEachQueuedItemOnce() {
        let note = "- [ ] a\n- [ ] a\n- [ ] b\n"
        XCTAssertEqual(PendingTicks.apply(["a", "b"], to: note), "- [x] a\n- [ ] a\n- [x] b\n")
    }

    func testApplyWithNothingToChangeIsNil() {
        XCTAssertNil(PendingTicks.apply(["gone"], to: "- [ ] a\n"))
        XCTAssertNil(PendingTicks.apply([], to: "- [ ] a\n"))
    }

    func testRemovingKeepsTicksQueuedMeanwhile() {
        XCTAssertEqual(PendingTicks.removing(["a", "b"], from: ["a", "b", "a", "c"]), ["a", "c"])
        XCTAssertEqual(PendingTicks.removing(["x"], from: ["a"]), ["a"])
    }
}

final class FailureMessageTests: XCTestCase {
    func testTheAppReportsWhyTheNoteCouldNotBeReached() {
        XCTAssertEqual(TodoSnapshot.problem(for: VaultError.notConnected, inApp: true), TodoSnapshot.connectMessage)
        XCTAssertEqual(TodoSnapshot.problem(for: VaultError.accessDenied, inApp: true), TodoSnapshot.reconnectMessage)
        XCTAssertEqual(TodoSnapshot.problem(for: VaultError.io("x"), inApp: true), TodoSnapshot.reconnectMessage)
        XCTAssertEqual(TodoSnapshot.problem(for: VaultError.notDownloaded, inApp: true), TodoSnapshot.downloadMessage)
    }

    func testTheWidgetOnlyReportsAMissingConnection() {
        XCTAssertEqual(TodoSnapshot.problem(for: VaultError.notConnected, inApp: false), TodoSnapshot.connectMessage)
        XCTAssertNil(TodoSnapshot.problem(for: VaultError.accessDenied, inApp: false))
        XCTAssertNil(TodoSnapshot.problem(for: VaultError.notDownloaded, inApp: false))
    }

    func testThereAreTwoWaysToOpenAnApp() {
        XCTAssertEqual(LaunchMode.allCases, [.intent, .relay])
        XCTAssertNil(LaunchMode(rawValue: "direct"))
    }
}
