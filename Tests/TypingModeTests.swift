import XCTest
@testable import FetchPup

final class TypingModeTests: XCTestCase {
    func testAvailableModesAndMigration() {
        XCTAssertEqual(TypingMode.allCases, [.smart, .always])
        let suite = UUID().uuidString
        let prefs = UserDefaults(suiteName:suite)!
        defer { prefs.removePersistentDomain(forName:suite) }
        for (old,expected) in [("companion","smart"),("always","always"),("smart","smart")] {
            prefs.set(old,forKey:"typingMode")
            TypingMode.migratePreference(in:prefs)
            XCTAssertEqual(prefs.string(forKey:"typingMode"),expected)
        }
    }

    func testTypingAndPointerRecovery() {
        var state = Avoidance()
        func step(_ count: UInt32,_ x: Double,_ mode: TypingMode = .smart,_ buttons: Int = 0,_ click: Bool = false) -> Avoidance.Action {
            state.update(mode:mode,count:count,point:CGPoint(x:x,y:30),
                         buttons:buttons,clicked:click)
        }
        XCTAssertEqual(step(20,-900),.follow)
        XCTAssertEqual(step(21,-900),.hide)
        XCTAssertEqual(step(22,-900),.hide)
        XCTAssertEqual(step(22,-898),.hide)
        XCTAssertEqual(step(22,-894,.smart),.follow)
        XCTAssertEqual(step(23,-50),.hide)
        XCTAssertEqual(step(23,-50,.smart,0,true),.follow)
        XCTAssertEqual(step(24,-50,.smart),.hide)
        XCTAssertEqual(step(25,-50,.always),.follow)
        XCTAssertEqual(step(0,-50,.always),.follow)
        XCTAssertEqual(step(26,-50),.follow)
        XCTAssertEqual(step(26,-50,.smart,1),.follow)
        XCTAssertEqual(step(26,-30,.smart,1),.hide)
        XCTAssertEqual(step(26,-50,.smart,1),.hide)
        XCTAssertEqual(step(26,-50),.follow)
    }
}
