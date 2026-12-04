import XCTest

final class AppListStoreTests: XCTestCase {
    private var file: URL!

    override func setUp() {
        file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".json")
    }

    override func tearDown() { try? FileManager.default.removeItem(at: file) }

    func testRoundTripKeepsOrder() throws {
        let apps = [AppEntry(name: "B", url: "b://"), AppEntry(name: "A", url: "a://")]
        let store = AppListStore(fileURL: file)
        try store.save(apps)
        XCTAssertEqual(store.load(), apps)
    }

    func testMissingFileLoadsEmpty() {
        XCTAssertEqual(AppListStore(fileURL: file).load(), [])
    }

    func testGarbageLoadsEmpty() throws {
        try Data("not json".utf8).write(to: file)
        XCTAssertEqual(AppListStore(fileURL: file).load(), [])
    }

    func testCatalogueIsValid() {
        let names = AppCatalogue.all.map(\.name)
        XCTAssertEqual(Set(names).count, names.count)
        XCTAssertGreaterThan(names.count, 20)
        for app in AppCatalogue.all {
            XCTAssertNotNil(URL(string: app.url)?.scheme, app.name)
        }
    }

    func testCustomURLValidation() {
        XCTAssertTrue(AppEntry.isValid(url: "spotify://"))
        XCTAssertTrue(AppEntry.isValid(url: "shortcuts://run-shortcut?name=Open%20Bank"))
        XCTAssertFalse(AppEntry.isValid(url: "spotify"))
        XCTAssertFalse(AppEntry.isValid(url: ""))
        XCTAssertFalse(AppEntry.isValid(url: "has space://"))
    }
}
