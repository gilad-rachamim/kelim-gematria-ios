import XCTest

/// הערכים הצפויים חושבו בנפרד (שלום=376 וכו׳) וספירת התנ״ך נספרה מחדש מקובץ הטקסט.
final class GematriaUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    // MARK: עזרים

    private func launch(reset: Bool = true) {
        app.terminate()
        app.launchEnvironment = reset ? ["UITEST_RESET": "1"] : [:]
        app.launchArguments = ["-seenGuide", "YES"]
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    /// ‏SwiftUI עוטף ערכים משובצים בתווי כיווניות בלתי נראים; מתעלמים מהם בהשוואה
    private func loose(_ s: String) -> String {
        s.map { NSRegularExpression.escapedPattern(for: String($0)) }.joined(separator: "[\\u200e\\u200f\\u2066-\\u2069]*")
    }

    private func any(_ part: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "(?s).*" + loose(part) + ".*")).firstMatch
    }

    /// מה שכן על המסך, בשורה אחת, כדי שהכשל יהיה קריא בלוג
    private func dump() -> String {
        var out: [String] = []
        func walk(_ s: XCUIElementSnapshot) {
            if !s.label.isEmpty { out.append(s.label) }
            if let v = s.value as? String, !v.isEmpty { out.append(v) }
            s.children.forEach(walk)
        }
        if let s = try? app.snapshot() { walk(s) }
        return String(out.joined(separator: " ¦ ").replacingOccurrences(of: "\n", with: " ").prefix(1800))
    }

    private func see(_ part: String, _ wait: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        if any(part).waitForExistence(timeout: wait) { return }
        shot("missing")
        print("TREE \(app.debugDescription)")
        XCTFail("not on screen: \(part) | have: \(dump())", file: file, line: line)
    }

    private func total(_ n: Int, file: StaticString = #filePath, line: UInt = #line) {
        let e = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", loose("ערך: \(n)").replacingOccurrences(of: "]*", with: ",]*"))) // מספר גדול מוצג עם פסיק: 4,000.firstMatch
        if !e.waitForExistence(timeout: 8) {
            shot("total-\(n)")
            print("TREE \(app.debugDescription)")
            XCTFail("total is not \(n) | have: \(dump())", file: file, line: line)
        }
    }

    private func tap(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let b = app.buttons[label].firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 10), "missing button \(label)", file: file, line: line)
        b.tap()
    }

    private func clear() {
        let del = app.buttons["מחיקה"].firstMatch
        XCTAssertTrue(del.waitForExistence(timeout: 10))
        del.press(forDuration: 1.2)
        total(0)
    }

    private func type(_ word: String) {
        for c in word { tap(c == " " ? "רווח" : String(c)) }
    }

    // MARK: בדיקות

    func testGuide() {
        app.launchEnvironment = ["UITEST_RESET": "1"]
        app.launch()
        see("כותבים ורואים")
        audit("0-guide")
        tap("המשך")
        see("שש שיטות")
        tap("המשך")
        see("כל התנ״ך בטלפון")
        tap("להתחיל לחשב")
        total(376)
        app.terminate()
        app.launchEnvironment = [:]
        app.launch()
        total(376)
        XCTAssertFalse(app.buttons["דלג"].exists, "guide shown again")
        tap("הדרכה")
        tap("דלג")
        total(376)
    }

    func testEverythingFitsOnScreen() {
        launch()
        total(376)
        audit("1-board")
        let letters = "אבגדהוזחטיכלמנסעפצקרשתךםןףץ".map { String($0) }
        let others = ["רווח", "מחיקה", "בתנ״ך", "לשמור", "השמורים", "לשתף", "הדרכה", "אודות",
                      "הכרחי", "סופיות גדולות", "קטן", "סידורי", "אתבש", "מילוי"]
        let window = app.windows.firstMatch.frame
        var bad: [String] = []
        for label in letters + others {
            let b = app.buttons[label].firstMatch
            if !b.exists || !b.isHittable || !window.contains(b.frame) { bad.append("\(label) \(b.exists ? "\(b.frame)" : "missing")") }
        }
        XCTAssertTrue(bad.isEmpty, "off screen in \(window): \(bad)")
    }

    func testAllMethods() {
        launch()
        total(376)
        for (method, value) in [("סופיות גדולות", 936), ("קטן", 16), ("סידורי", 52), ("אתבש", 112), ("מילוי", 527), ("הכרחי", 376)] {
            tap(method)
            total(value)
        }
    }

    func testTypeDeleteAndPersist() {
        launch()
        clear()
        see("כתבו מילה במקלדת")
        XCTAssertFalse(app.buttons["בתנ״ך"].isEnabled)
        XCTAssertFalse(app.buttons["לשמור"].isEnabled)
        type("אחד")
        total(13)
        tap("רווח")
        type("ם")
        total(53)
        tap("סופיות גדולות")
        total(613)
        tap("מחיקה")
        total(13)
        launch(reset: false)
        total(13)
        see("ך=500")
    }

    func testSaveCompareLoadDelete() {
        launch()
        clear()
        type("אחד")
        tap("לשמור")
        tap("לשמור")
        clear()
        type("אהבה")
        total(13)
        tap("לשמור")
        clear()
        type("גד")
        tap("לשמור")
        tap("השמורים")
        see("שמורים והשוואה")
        let rows = app.collectionViews.firstMatch.cells
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(rows.count, 3, "duplicate save")
        see("אהבה")
        shot("2-saved")
        rows.containing(NSPredicate(format: "label CONTAINS %@", "אחד")).firstMatch.tap()
        total(13)

        launch(reset: false)
        tap("השמורים")
        let row = app.collectionViews.firstMatch.cells.containing(NSPredicate(format: "label CONTAINS %@", "אהבה")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "saved words lost after relaunch")
        row.swipeRight()
        let delete = app.collectionViews.buttons.matching(NSPredicate(format: "label IN %@", ["Delete", "מחק", "מחיקה"])).firstMatch
        if delete.waitForExistence(timeout: 3) { delete.tap() }
        XCTAssertTrue(row.waitForNonExistence(timeout: 5), "swipe delete failed")
        tap("סגור")
        launch(reset: false)
        tap("השמורים")
        see("אחד")
        XCTAssertFalse(any("אהבה").exists, "deleted word came back")
    }

    func testTanachSearch() {
        launch()
        tap("סופיות גדולות")
        total(936)
        // החיפוש בתנ״ך הוא תמיד בשיטת הכרחי
        tap("בתנ״ך")
        see("בתנ״ך, בערך 376")
        see("78 מילים", 40)
        see("שלום")
        see("135 פעמים")
        see("בראשונה: בראשית 29:6")
        audit("3-tanach")
        tap("פסוקים שלמים")
        see("1 פסוקים")
        see("שמות 15:18")
        see("יהוה ימלך לעלם ועד")
        tap("סגור")
        total(936)
    }

    func testTanachNoResults() {
        launch()
        clear()
        type(String(repeating: "ת", count: 10))
        total(4000)
        tap("בתנ״ך")
        see("אין מילה בערך הזה", 40)
        tap("פסוקים שלמים")
        see("3 פסוקים")
    }

    private func paste(_ text: String) {
        UIPasteboard.general.string = text
        let b = app.buttons.matching(NSPredicate(format: "label IN %@", ["Paste", "הדבקה", "הדבק"])).firstMatch
        if !b.waitForExistence(timeout: 5) { print("TREE \(app.debugDescription)") }
        XCTAssertTrue(b.exists, "no paste button")
        b.tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow Paste"]
        if allow.waitForExistence(timeout: 2) { allow.tap() }
    }

    func testPasteWithNikudAndSaveMultiline() {
        launch()
        paste("בְּרֵאשִׁ֖ית")
        total(913)
        paste("אחד\nאהבה")
        total(26)
        tap("לשמור")
        tap("השמורים")
        let rows = app.collectionViews.firstMatch.cells
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(rows.count, 1, "a pasted two-line text was saved as separate words")
        see("26")
    }

    func testAbout() {
        launch()
        tap("אודות")
        see("איך מחשבים")
        see("מקום האות בסדר האלף בית.")
        audit("4-about")
        tap("סגור")
        total(376)
    }
}
