import SwiftUI

/// מסך אחד: המספר הענק, אריחי האותיות, ומקלדת שמראה את ערך כל אות
struct BoardView: View {
    @AppStorage("text") private var text = "שלום"
    @AppStorage("method") private var methodRaw = "reg"
    @AppStorage("saved") private var savedRaw = ""
    @AppStorage("seenGuide") private var seenGuide = false
    @State private var sheet: Sheet?
    @State private var taps = 0
    @State private var justSaved = false

    enum Sheet: String, Identifiable { case tanach, saved, about; var id: String { rawValue } }

    private var method: Method { Method(rawValue: methodRaw) ?? .reg }
    private var total: Int { Gematria.total(text, method) }
    private var saved: [String] { savedRaw.split(separator: "\n").map(String.init) }

    private let rows = ["אבגדהוזח", "טיכלמנסע", "פצקרשת", "ךםןףץ"]

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 10) {
                topBar
                Text("\(total)")
                    .font(.system(size: min(120, geo.size.height * 0.14), weight: .black, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(total)))
                    .lineLimit(1).minimumScaleFactor(0.4)
                    .accessibilityLabel("ערך: \(total)")
                tiles
                methodBar
                Spacer(minLength: 0)
                actions
                keyboard(height: min(54, geo.size.height * 0.064))
            }
            .padding(.horizontal, 12).padding(.bottom, 8)
        }
        .foregroundStyle(Color.ink)
        .background(Color.page.ignoresSafeArea())
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        .animation(.snappy, value: total)
        .sheet(item: $sheet) { kind in
            Group {
                switch kind {
                case .tanach: TanachSheet(number: Gematria.total(text))
                case .saved: SavedSheet(savedRaw: $savedRaw, text: $text)
                case .about: AboutSheet()
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
        .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
            GuideView { seenGuide = true }.environment(\.layoutDirection, .rightToLeft)
        }
        .onAppear {
            // לצילום האוטומטי בסימולטור בלבד
            let shot = UserDefaults.standard.string(forKey: "shot")
            if shot == "tanach" { sheet = .tanach }
            if shot == "saved" { sheet = .saved }
        }
    }

    private var topBar: some View {
        HStack {
            Button { seenGuide = false } label: { Image(systemName: "questionmark").font(.headline).frame(width: 40, height: 40) }
                .block(radius: 20).accessibilityLabel("הדרכה")
            Spacer()
            Text("גימטריה").font(.system(.title2, design: .serif).weight(.black))
            Spacer()
            Button { sheet = .about } label: { Image(systemName: "info").font(.headline).frame(width: 40, height: 40) }
                .block(radius: 20).accessibilityLabel("אודות")
        }
        .padding(.top, 4)
    }

    /// כל האותיות נכנסות למסך: קודם אריחים גדולים, אחר כך קטנים, ורק טקסט ארוך נגלל
    private var tiles: some View {
        let chars = Gematria.clean(text)
        return Group {
            if chars.isEmpty {
                Text("כתבו מילה במקלדת").font(.title3.bold())
            } else {
                ViewThatFits(in: .horizontal) {
                    row(chars, width: 46, font: 34)
                    row(chars, width: 32, font: 25)
                    ScrollView(.horizontal, showsIndicators: false) { row(chars, width: 32, font: 25) }
                        .defaultScrollAnchor(.trailing)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 82)
    }

    private func row(_ chars: [Character], width: CGFloat, font: CGFloat) -> some View {
        HStack(spacing: 7) {
            ForEach(Array(chars.enumerated()), id: \.offset) { _, c in
                if Gematria.value(c, method) > 0 {
                    VStack(spacing: 0) {
                        Text(String(c)).font(.system(size: font, weight: .bold, design: .serif))
                        Text("\(Gematria.value(c, method))").font(.caption2.bold()).monospacedDigit()
                    }
                    .frame(minWidth: width).padding(.vertical, 6).padding(.horizontal, 2)
                    .block()
                } else {
                    Color.clear.frame(width: 10, height: 1)
                }
            }
        }
        .padding(6)
    }

    private var methodBar: some View {
        VStack(spacing: 6) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(Method.allCases) { m in
                    Button { methodRaw = m.rawValue; taps += 1 } label: {
                        Text(m.title).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.55)
                            .frame(maxWidth: .infinity).padding(.vertical, 7)
                            .foregroundStyle(m == method ? Color.page : Color.ink)
                            .background(m == method ? Color.ink : Color.clear, in: Capsule())
                            .overlay(Capsule().stroke(Color.ink, lineWidth: 2))
                    }
                }
            }
            .padding(.horizontal, 2)
            Text(method.explain).font(.footnote)
        }
    }

    private var actions: some View {
        let empty = total == 0
        return HStack(spacing: 10) {
            Button { sheet = .tanach } label: {
                Label("בתנ״ך", systemImage: "book.fill").font(.headline).frame(maxWidth: .infinity, minHeight: 42)
            }
            .foregroundStyle(Color.page)
            .background(Color.ink, in: RoundedRectangle(cornerRadius: 10))
            .disabled(empty)
            Button(action: save) { Image(systemName: justSaved ? "checkmark" : "plus.square.on.square").frame(width: 46, height: 42) }
                .block().disabled(empty).accessibilityLabel("לשמור")
            Button { sheet = .saved } label: { Image(systemName: "tray.full").frame(width: 46, height: 42) }
                .block().accessibilityLabel("השמורים")
            ShareLink(item: "\(text) = \(total) בגימטריה (\(method.title))") { Image(systemName: "square.and.arrow.up").frame(width: 46, height: 42) }
                .block().disabled(empty).accessibilityLabel("לשתף")
        }
    }

    private func keyboard(height: CGFloat) -> some View {
        VStack(spacing: 7) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 5) {
                    ForEach(Array(row), id: \.self) { c in
                        Button { type(String(c)) } label: {
                            VStack(spacing: -2) {
                                Text(String(c)).font(.system(size: 23, weight: .semibold))
                                Text("\(Gematria.value(c, method))").font(.system(size: 10, weight: .bold)).opacity(0.65)
                            }
                            .frame(maxWidth: .infinity, minHeight: height)
                        }
                        .block(radius: 8)
                        .accessibilityLabel(String(c))
                    }
                }
            }
            HStack(spacing: 8) {
                Button { type(" ") } label: { Text("רווח").font(.headline).frame(maxWidth: .infinity, minHeight: height) }.block(radius: 8)
                PasteButton(payloadType: String.self) { items in
                    if let s = items.first { DispatchQueue.main.async { text = String(s.prefix(200)) } }
                }
                .labelStyle(.iconOnly)
                Button { if !text.isEmpty { text.removeLast(); taps += 1 } } label: { Image(systemName: "delete.backward").frame(width: 70, height: height) }
                    .block(radius: 8).accessibilityLabel("מחיקה")
                    .simultaneousGesture(LongPressGesture().onEnded { _ in text = "" })
            }
        }
    }

    private func type(_ s: String) {
        guard text.count < 200 else { return }
        text += s
        taps += 1
    }

    private func save() {
        // הדבקה של כמה שורות נשמרת כביטוי אחד, כי הרשימה השמורה מופרדת בשורות
        let word = text.components(separatedBy: .newlines).filter { !$0.isEmpty }.joined(separator: " ").trimmingCharacters(in: .whitespaces)
        guard !word.isEmpty else { return }
        savedRaw = ([word] + saved.filter { $0 != word }).prefix(100).joined(separator: "\n")
        taps += 1
        justSaved = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { justSaved = false }
    }
}
