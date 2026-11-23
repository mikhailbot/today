import SwiftData
import SwiftUI

/// What you ate on a day, one pill per food in the order added, wrapping across the page, with an add
/// field that works like the tasks' one. Its suggestions sit above the keyboard, in `FoodStrip`.
struct FoodSection: View {
    let day: String
    @Binding var draft: String
    /// The day whose food field has focus, shared with the day view, which moves the Today button aside.
    let focus: FocusState<String?>.Binding
    /// Keeps the add row in view as new pills push it down under the keyboard.
    let scroll: ScrollViewProxy

    @Environment(\.modelContext) private var context
    @Query private var entries: [FoodEntry]

    private let addRowID = "foodAddRow"

    init(day: String, draft: Binding<String>, focus: FocusState<String?>.Binding, scroll: ScrollViewProxy) {
        self.day = day
        _draft = draft
        self.focus = focus
        self.scroll = scroll
        _entries = Query(filter: #Predicate<FoodEntry> { $0.day == day }, sort: \FoodEntry.createdAt)
    }

    var body: some View {
        Section {
            if !entries.isEmpty {
                PillsLayout(spacing: 8) {
                    ForEach(entries) { FoodPill(entry: $0) }
                }
                // In line with the heading, like the page's text.
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 6, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            addRow
                .id(addRowID)
                .onChange(of: entries.count) { old, new in
                    if new > old && focus.wrappedValue == day { withAnimation { scroll.scrollTo(addRowID) } }
                }
                // The suggestions come up under the field as it's focused; keep the field clear of them.
                // A moment later, once the list has made room for them.
                .onChange(of: focus.wrappedValue == day) { _, focused in
                    if focused { DispatchQueue.main.async { withAnimation { scroll.scrollTo(addRowID) } } }
                }
                .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        } header: {
            SectionHeading(title: "Food", detail: nil)
        }
    }

    private var addRow: some View {
        HStack(spacing: 4) {
            Image(systemName: "plus")
                .font(.body.weight(.semibold))
                .foregroundStyle(.tint)
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)
            // Vertical, as in the tasks' field, so Return adds the food and the keyboard stays up.
            TextField(entries.isEmpty ? "What did you eat?" : "Add food", text: $draft, axis: .vertical)
                .focused(focus, equals: day)
                .submitLabel(.done)
                // The suggestion strip stands in for the predictive bar, which would stack under it.
                .autocorrectionDisabled()
                .onChange(of: draft) { _, text in
                    if text.contains(where: \.isNewline) { add() }
                }
        }
    }

    /// Adds exactly what was typed. Return on an empty field puts the keyboard away.
    private func add() {
        let name = draft.split(whereSeparator: \.isNewline).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        draft = ""
        guard !name.isEmpty else { focus.wrappedValue = nil; return }
        withAnimation { context.insert(FoodEntry(name: name, day: day)) }
    }
}

/// One food. Tap to fix its name, long-press for Delete; clearing the name deletes it.
private struct FoodPill: View {
    @Bindable var entry: FoodEntry
    @Environment(\.modelContext) private var context
    @State private var draft = ""
    @State private var isEditing = false
    @FocusState private var focused: Bool
    /// Round ends on one line; a name long enough to wrap gets a rounded box.
    @ScaledMetric(relativeTo: .subheadline) private var radius: CGFloat = 16

    var body: some View {
        if isEditing {
            pill(TextField("Food", text: $draft))
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(commit)
                .onChange(of: focused) { _, isFocused in
                    if !isFocused { commit() }
                }
                .onAppear { DispatchQueue.main.async { focused = true } }
        } else {
            // A menu rather than a context menu: in a list row, a context menu belongs to the whole row,
            // so long-pressing any pill offered the first pill's Delete.
            Menu {
                Button("Delete", systemImage: "trash", role: .destructive) {
                    withAnimation { context.delete(entry) }
                }
            } label: {
                pill(Text(entry.name))
            } primaryAction: {
                draft = entry.name
                isEditing = true
            }
            .buttonStyle(.plain)
            .accessibilityHint("Edit name")
        }
    }

    private func pill(_ content: some View) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return content
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.past, in: shape)
            .contentShape(shape)
    }

    /// Saves the edited name; an empty name deletes the entry.
    private func commit() {
        guard isEditing else { return }
        isEditing = false
        let name = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            withAnimation { context.delete(entry) }
        } else {
            entry.name = name
        }
    }
}

/// Lays pills out along a line and wraps to the next when one won't fit. A pill wider than the line
/// gets the whole line and wraps its text.
private struct PillsLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let frames = arrange(subviews, width: proposal.width ?? .infinity)
        return CGSize(width: proposal.width ?? frames.map(\.maxX).max() ?? 0,
                      height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, arrange(subviews, width: bounds.width)) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [CGRect] {
        var frames: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0
        for subview in subviews {
            var size = subview.sizeThatFits(.unspecified)
            if size.width > width { size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
            if x > 0 && x + size.width > width {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            frames.append(CGRect(x: x, y: y, width: size.width, height: size.height))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return frames
    }
}

/// Foods to add with one tap, in a strip just above the keyboard while a food field is focused.
struct FoodStrip: View {
    let day: String
    @Binding var draft: String
    @Environment(\.modelContext) private var context
    /// Every entry, oldest first; your foods are counted from these.
    @Query(sort: \FoodEntry.createdAt) private var logged: [FoodEntry]

    var body: some View {
        let names = FoodSuggestions(logged: logged.map(\.name)).suggestions(for: draft)
        if !names.isEmpty || !draft.isEmpty {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(names, id: \.self) { name in
                        Button {
                            withAnimation { context.insert(FoodEntry(name: name, day: day)) }
                            draft = ""
                        } label: {
                            Text(name)
                                .font(.subheadline)
                                .foregroundStyle(.ink)
                        }
                        .glassButton()
                        .buttonBorderShape(.capsule)
                        .accessibilityHint("Adds it")
                        .accessibilityShowsLargeContentViewer()
                    }
                    if names.isEmpty {
                        Text("Return adds it as typed")
                            .font(.subheadline)
                            .foregroundStyle(.tertiaryInk)
                            .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
            }
            .scrollIndicators(.hidden)
            // Grows with text up to here, like the corner buttons, then the large content viewer takes over.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Suggestions")
        }
    }
}
