import Foundation

// אותן שיטות ואותם ערכים כמו בכלי באתר (gematria.js). tests/main.swift משווה.

enum Method: String, CaseIterable, Identifiable {
    case reg, big, small, ord, atbash, mil
    var id: String { rawValue }
    var title: String {
        switch self {
        case .reg: return "הכרחי"
        case .big: return "סופיות גדולות"
        case .small: return "קטן"
        case .ord: return "סידורי"
        case .atbash: return "אתבש"
        case .mil: return "מילוי"
        }
    }
    var explain: String {
        switch self {
        case .reg: return "אבגד, וסופיות כמו אותיות רגילות."
        case .big: return "ך=500, ם=600, ן=700, ף=800, ץ=900."
        case .small: return "בלי אפסים: י=1, ק=1."
        case .ord: return "מקום האות בסדר האלף בית."
        case .atbash: return "מחליפים א בת׳, ב בש׳, ומחשבים."
        case .mil: return "ערך שם האות כולו: אלף, בית, גימל."
        }
    }
}

enum Gematria {
    static let letters: [Character] = Array("אבגדהוזחטיכלמנסעפצקרשת")
    static let values = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 200, 300, 400]
    static let finals: [Character: Character] = ["ך": "כ", "ם": "מ", "ן": "נ", "ף": "פ", "ץ": "צ"]
    private static let bigFinals: [Character: Int] = ["ך": 500, "ם": 600, "ן": 700, "ף": 800, "ץ": 900]
    private static let names = ["אלף", "בית", "גימל", "דלת", "הא", "ואו", "זין", "חית", "טית", "יוד", "כף", "למד", "מם", "נון", "סמך", "עין", "פא", "צדי", "קוף", "ריש", "שין", "תו"]

    /// בלי ניקוד, טעמים, גרשיים ומרכאות
    static func clean(_ s: String) -> [Character] {
        let drop: Set<Unicode.Scalar> = ["\u{05F3}", "\u{05F4}", "\"", "'", "`", "\u{2019}", "\u{201C}", "\u{201D}"]
        var out = String.UnicodeScalarView()
        for u in s.decomposedStringWithCompatibilityMapping.unicodeScalars where !(0x0591...0x05C7).contains(u.value) && !drop.contains(u) {
            out.append(u)
        }
        return Array(String(out))
    }

    static func regular(_ c: Character) -> Int {
        letters.firstIndex(of: finals[c] ?? c).map { values[$0] } ?? 0
    }

    static func value(_ c: Character, _ m: Method) -> Int {
        guard let i = letters.firstIndex(of: finals[c] ?? c) else { return 0 }
        switch m {
        case .reg: return values[i]
        case .big: return bigFinals[c] ?? values[i]
        case .small:
            var v = values[i]
            while v >= 10 { v /= 10 }
            return v
        case .ord: return i + 1
        case .atbash: return values[21 - i]
        case .mil: return names[i].reduce(0) { $0 + regular($1) }
        }
    }

    static func total(_ s: String, _ m: Method = .reg) -> Int { clean(s).reduce(0) { $0 + value($1, m) } }
}

/// חיפוש בתנ״ך (שיטה: הכרחי)
struct Tanach {
    struct Word { let text: String; var count: Int; let ref: String }
    struct Verse: Identifiable { let id: Int; let ref: String; let text: String; let value: Int }

    var words: [Int: [Word]] = [:]
    var verses: [Int: [Verse]] = [:]
    var wordCount = 0

    init(_ file: String) {
        var book = "", chapter = 0, verse = 0, index = 0
        var seen: [String: Word] = [:], order: [String] = []
        for raw in file.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            if line.hasPrefix("#") { book = String(line.dropFirst()); chapter = 0; continue }
            if line == "@" { chapter += 1; verse = 0; continue }
            verse += 1
            let ref = "\(book) \(chapter):\(verse)"
            var sum = 0, word = String.UnicodeScalarView()
            func flush() {
                if word.isEmpty { return }
                let w = String(word)
                word = String.UnicodeScalarView()
                sum += w.reduce(0) { $0 + Gematria.regular($1) }
                if seen[w] == nil { seen[w] = Word(text: w, count: 1, ref: ref); order.append(w) } else { seen[w]!.count += 1 }
            }
            for u in line.unicodeScalars {
                if (0x05D0...0x05EA).contains(u.value) { word.append(u) } else { flush() }
            }
            flush()
            index += 1
            verses[sum, default: []].append(Verse(id: index, ref: ref, text: line, value: sum))
        }
        for w in order {
            let item = seen[w]!
            words[Gematria.total(w), default: []].append(item)
        }
        for key in words.keys { words[key]!.sort { $0.count > $1.count } }
        wordCount = order.count
    }
}
