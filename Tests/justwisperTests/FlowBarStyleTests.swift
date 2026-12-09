import XCTest
@testable import justwisper

final class FlowBarStyleTests: XCTestCase {
    func testRetiredProofStyleMigratesToCaption() {
        XCTAssertEqual(FlowBarStyle(stored: "proof"), .caption)
        XCTAssertEqual(FlowBarStyle(stored: "ticker"), .ticker)
        XCTAssertNil(FlowBarStyle(stored: "nonsense"))
    }
}
