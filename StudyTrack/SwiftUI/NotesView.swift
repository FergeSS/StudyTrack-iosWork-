import SwiftUI

struct NotesView: View {
    @EnvironmentObject private var store: AppStore
    @State private var search = ""
    @State private var adding = false
    @State private var edited: NoteItem?

    private var notes: [NoteItem] {
        store.data.notes.filter { note in
            search.isEmpty || store.subjectName(note.subjectID).localizedCaseInsensitiveContains(search) || note.topic.localizedCaseInsensitiveContains(search)
        }.sorted { $0.date < $1.date }
    }

    private var groups: [(Date, [NoteItem])] {
        Dictionary(grouping: notes, by: { $0.date.startOfDay }).map { ($0.key, $0.value) }.sorted { $0.0 < $1.0 }
    }

    var body: some View {
        AppBackground(title: store.text("Notes")) {
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 10) {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(Palette.muted)
                        TextField("", text: $search).font(.slab(14)).foregroundStyle(Palette.text)
                    }.padding(.horizontal, 12).frame(height: 44).background(.white).clipShape(RoundedRectangle(cornerRadius: 10))
                        .padding(.horizontal, 20).offset(y: -54)
                    if groups.isEmpty {
                        Spacer(); Text(store.text("No notes yet")).font(.slab(14)).foregroundStyle(Palette.muted); Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 10) {
                                ForEach(groups, id: \.0) { date, items in
                                    Text("  \(dateString(date))").font(.slab(16)).foregroundStyle(Palette.muted)
                                    ForEach(items) { note in
                                        Button { edited = note } label: {
                                            VStack(alignment: .leading, spacing: 5) {
                                                Text(store.subjectName(note.subjectID)).foregroundStyle(Palette.blue)
                                                Text(note.topic).foregroundStyle(Palette.text)
                                            }.font(.slab(14)).padding(10).frame(maxWidth: .infinity, minHeight: 60, alignment: .leading).studyCard()
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }.padding(.horizontal, 12).padding(.bottom, 90)
                        }.offset(y: -44)
                    }
                }
                FloatingPlus { adding = true }.padding(10)
            }
        }
        .fullScreenCover(isPresented: $adding) { NoteEditor() }
        .fullScreenCover(item: $edited) { NoteEditor(note: $0) }
    }
}

