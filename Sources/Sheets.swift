import SwiftUI

/// טוענים את התנ״ך פעם אחת, ברקע
actor TanachStore {
    static let shared = TanachStore()
    private var cached: Tanach?
    func get() -> Tanach {
        if let cached { return cached }
        let url = Bundle.main.url(forResource: "tanach", withExtension: "txt")
        let text = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        let t = Tanach(text)
        cached = t
        return t
    }
}

struct TanachSheet: View {
    let number: Int
    @Environment(\.dismiss) private var dismiss
    @State private var tanach: Tanach?
    @State private var verses = false
    @State private var picked: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("מה לחפש", selection: $verses) {
                    Text("מילים").tag(false)
                    Text("פסוקים שלמים").tag(true)
                }
                .pickerStyle(.segmented)
                .padding()
                if let tanach {
                    if verses { verseList(tanach.verses[number] ?? []) } else { wordList(tanach.words[number] ?? []) }
                } else {
                    Spacer()
                    ProgressView("פותחים את התנ״ך…")
                    Spacer()
                }
            }
            .navigationTitle("בתנ״ך, בערך \(number)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("סגור") { dismiss() } } }
            .task { tanach = await TanachStore.shared.get() }
        }
    }

    private func wordList(_ list: [Tanach.Word]) -> some View {
        List {
            Section(list.isEmpty ? "אין מילה בערך הזה" : "\(list.count) מילים, מהנפוצה לנדירה (שיטה: הכרחי)") {
                ForEach(list.prefix(300), id: \.text) { w in
                    HStack(alignment: .firstTextBaseline) {
                        Text(w.text).font(.system(.title3, design: .serif).bold())
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(w.count == 1 ? "פעם אחת" : "\(w.count) פעמים")
                            Text("בראשונה: \(w.ref)")
                        }
                        .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func verseList(_ list: [Tanach.Verse]) -> some View {
        List {
            Section(list.isEmpty ? "אין פסוק שלם בערך הזה" : "\(list.count) פסוקים") {
                ForEach(list.prefix(100)) { v in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(v.text).font(.system(.body, design: .serif))
                        Text(v.ref).font(.caption).foregroundStyle(.secondary)
                    }
                    .textSelection(.enabled)
                }
            }
        }
    }
}

struct SavedSheet: View {
    @Binding var savedRaw: String
    @Binding var text: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let list = savedRaw.split(separator: "\n").map(String.init)
        let counts = Dictionary(grouping: list, by: { Gematria.total($0) }).mapValues(\.count)
        NavigationStack {
            List {
                if list.isEmpty {
                    Text("עוד לא שמרתם מילים. שומרים שתי מילים, ואם הערך שלהן שווה הן נצבעות.").foregroundStyle(.secondary)
                }
                ForEach(list, id: \.self) { word in
                    let n = Gematria.total(word)
                    Button { text = word; dismiss() } label: {
                        HStack {
                            Text(word).font(.system(.title3, design: .serif))
                            Spacer()
                            Text("\(n)").font(.title3.bold()).monospacedDigit()
                        }
                        .foregroundStyle((counts[n] ?? 0) > 1 ? Color.black : Color.primary)
                    }
                    .listRowBackground((counts[n] ?? 0) > 1 ? Color.lemon : nil)
                }
                .onDelete { offsets in
                    var l = list
                    l.remove(atOffsets: offsets)
                    savedRaw = l.joined(separator: "\n")
                }
            }
            .navigationTitle("שמורים והשוואה")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("סגור") { dismiss() } } }
        }
    }
}

struct AboutSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("איך מחשבים") {
                    ForEach(Method.allCases) { m in
                        VStack(alignment: .leading) {
                            Text(m.title).bold()
                            Text(m.explain).font(.footnote)
                        }
                    }
                }
                Section("אודות") {
                    Text("הכול מחושב בטלפון, בלי אינטרנט. בחינם, בלי פרסומות ובלי הרשמה. מיזם חסד, בלי כוונת רווח: מיזם הכלים של גילעד רחמים.")
                    Link("לכל הכלים בחינם", destination: URL(string: "https://hakelim.com/kelim/")!)
                }
            }
            .navigationTitle("אודות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("סגור") { dismiss() } } }
        }
    }
}

struct GuideView: View {
    let done: () -> Void
    @State private var page = 0

    private let pages = [
        ("א", "כותבים ורואים", "כל מקש מראה את הערך שלו, והסכום גדל מול העיניים. אפשר גם להדביק טקסט."),
        ("ב", "שש שיטות", "הכרחי, סופיות גדולות, קטן, סידורי, אתבש ומילוי. מחליפים בלחיצה."),
        ("ג", "כל התנ״ך בטלפון", "מילים ופסוקים באותו ערך, בלי אינטרנט. בחינם ובלי פרסומות.")
    ]

    var body: some View {
        VStack {
            HStack {
                Button("דלג", action: done).font(.headline)
                Spacer()
            }
            .padding()
            Spacer()
            Text(pages[page].0).font(.system(size: 110, weight: .black, design: .serif))
                .frame(width: 180, height: 180).block(radius: 24)
            Text(pages[page].1).font(.system(.largeTitle, design: .serif).weight(.black)).padding(.top, 30)
            Text(pages[page].2).font(.title3).multilineTextAlignment(.center).padding(.horizontal, 30)
            Spacer()
            Button {
                if page < pages.count - 1 { withAnimation(.snappy) { page += 1 } } else { done() }
            } label: {
                Text(page < pages.count - 1 ? "המשך" : "להתחיל לחשב").font(.headline).frame(maxWidth: .infinity, minHeight: 50)
            }
            .foregroundStyle(Color.page)
            .background(Color.ink, in: RoundedRectangle(cornerRadius: 14))
            .padding(24)
        }
        .foregroundStyle(Color.ink)
        .background(Color.page.ignoresSafeArea())
    }
}
