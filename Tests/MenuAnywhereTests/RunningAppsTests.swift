import XCTest
@testable import MenuAnywhere

final class RunningAppsTests: XCTestCase {
    func testRegularAppOrderUsesNameAndStablePIDTieBreak() {
        let apps: [(name: String, pid: pid_t)] = [("Terminal", 8), ("Safari", 9), ("Finder", 10), ("Safari", 3)]
        let sorted = RunningAppsProvider.ordered(apps, name: { $0.name }, pid: { $0.pid })
        XCTAssertEqual(sorted.map { $0.pid }, [10, 3, 9, 8])
    }
}
