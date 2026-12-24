import XCTest
import enum Gematria.Method
@testable import Gematria

final class GematriaTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        // אפל דוחה העלאה בלי ארבעת הכיוונים
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    func testMethods() {
        let expected: [(Method, Int)] = [(.reg, 376), (.big, 936), (.small, 16), (.ord, 52), (.atbash, 112), (.mil, 527)]
        for (m, v) in expected { XCTAssertEqual(Gematria.total("שלום", m), v, m.title) }
        XCTAssertEqual(Gematria.total("אבגדהוזחטיכלמנסעפצקרשת"), 1495)
        XCTAssertEqual(Gematria.total("ךםןףץ"), 280)
        XCTAssertEqual(Gematria.total("ךםןףץ", .big), 3500)
    }

    func testIgnoresNikudPunctuationAndOtherText() {
        XCTAssertEqual(Gematria.total("בְּרֵאשִׁ֖ית"), 913)
        XCTAssertEqual(Gematria.total("תשפ״ז"), 787)
        XCTAssertEqual(Gematria.total("abc 123, !"), 0)
        XCTAssertEqual(Gematria.total(""), 0)
        XCTAssertEqual(Gematria.total("ﭏ"), 31) // צורת אלף־למד המחוברת
    }

    func testTanachFromBundle() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "tanach", withExtension: "txt"))
        let t = Tanach(try String(contentsOf: url, encoding: .utf8))
        XCTAssertEqual(t.wordCount, 39632)
        XCTAssertEqual(t.words[376]?.count, 78)
        XCTAssertEqual(t.words[376]?.first?.text, "עשו")
        XCTAssertEqual(t.words[376]?.first?.count, 251)
        let shalom = t.words[376]?.first { $0.text == "שלום" }
        XCTAssertEqual(shalom?.count, 135)
        XCTAssertEqual(shalom?.ref, "בראשית 29:6")
        XCTAssertEqual(t.verses[376]?.map(\.ref), ["שמות 15:18"])
        XCTAssertEqual(t.verses[2701]?.first?.ref, "בראשית 1:1")
        XCTAssertEqual(t.verses[2701]?.count, 7)
    }
}
