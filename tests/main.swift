import Foundation

struct Item: Decodable {
    let text: String, method: String, total: Int
    init(from d: Decoder) throws {
        var c = try d.unkeyedContainer()
        text = try c.decode(String.self); method = try c.decode(String.self); total = try c.decode(Int.self)
    }
}
struct Ref: Decodable { let totals: [Item]; let counts: [[Int]]; let words: Int }

let ref = try JSONDecoder().decode(Ref.self, from: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])))
let tanach = Tanach(try String(contentsOfFile: CommandLine.arguments[2], encoding: .utf8))
var bad = 0
for i in ref.totals {
    let got = Gematria.total(i.text, Method(rawValue: i.method)!)
    if got != i.total { bad += 1; print("\(i.text) \(i.method): \(got) != \(i.total)") }
}
for c in ref.counts {
    let w = tanach.words[c[0]]?.count ?? 0, v = tanach.verses[c[0]]?.count ?? 0
    if w != c[1] || v != c[2] { bad += 1; print("value \(c[0]): words \(w)/\(c[1]) verses \(v)/\(c[2])") }
}
if tanach.wordCount != ref.words { bad += 1; print("words \(tanach.wordCount) != \(ref.words)") }
print("checked \(ref.totals.count) totals, mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
