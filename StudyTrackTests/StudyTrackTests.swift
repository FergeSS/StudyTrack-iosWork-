import XCTest
@testable import StudyTrack

final class StudyTrackTests: XCTestCase {
    func testTimeFormatting() {
        XCTAssertEqual(minutesString(0), "00:00")
        XCTAssertEqual(minutesString(9 * 60 + 15), "09:15")
        XCTAssertEqual(minutesString(23 * 60 + 59), "23:59")
    }

    func testDataRoundTrip() throws {
        let subject = SubjectItem(name: "Math", startDate: Date(), endDate: Date(), slots: [], grades: [])
        let encoded = try JSONEncoder().encode(subject)
        let decoded = try JSONDecoder().decode(SubjectItem.self, from: encoded)
        XCTAssertEqual(decoded.name, subject.name)
        XCTAssertEqual(decoded.id, subject.id)
    }
}
