import SwiftUI

struct ScheduleView: View {
    @EnvironmentObject private var store: AppStore
    @State private var currentDate = Date()
    @State private var editedSubject: SubjectItem?
    @State private var adding = false

    private var entries: [(SubjectItem, ScheduleSlot)] {
        let day = currentDate.startOfDay
        let weekday = Calendar.current.mondayIndex(for: day)
        return store.data.subjects.flatMap { subject -> [(SubjectItem, ScheduleSlot)] in
            guard day >= subject.startDate.startOfDay, day <= subject.endDate.startOfDay else { return [] }
            return subject.slots.filter { $0.weekday == weekday }.map { (subject, $0) }
        }.sorted { $0.1.startMinutes < $1.1.startMinutes }
    }

    var body: some View {
        AppBackground(title: store.text("Schedule")) {
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 16) {
                    HStack {
                        Button { shift(-1) } label: { Image("icon back for schedule").resizable().frame(width: 24, height: 24) }
                        Spacer()
                        Text(formattedDate).font(.slab(16)).foregroundStyle(Palette.text)
                        Spacer()
                        Button { shift(1) } label: { Image("icon next schedule").resizable().frame(width: 24, height: 24) }
                    }.padding(.top, 16).padding(.horizontal, 16)
                    if entries.isEmpty {
                        Spacer(); Text(store.text("There is no schedule yet")).font(.slab(14)).foregroundStyle(Palette.muted); Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 20) {
                                ForEach(entries, id: \.1.id) { subject, slot in
                                    Button { editedSubject = subject } label: {
                                        HStack(spacing: 0) {
                                            VStack(alignment: .leading, spacing: 0) {
                                                Text(minutesString(slot.startMinutes)); Text(minutesString(slot.endMinutes))
                                            }.font(.slab(14)).foregroundStyle(Palette.text).frame(width: 60, alignment: .leading)
                                            HStack {
                                                Text(subject.name).font(.slab(14)).foregroundStyle(Palette.text)
                                                Spacer()
                                                if store.data.notes.contains(where: { $0.subjectID == subject.id }) {
                                                    Image("icon notes").resizable().scaledToFit().frame(width: 32, height: 32)
                                                }
                                                let grades = subject.grades.filter { Calendar.current.isDate($0.date, inSameDayAs: currentDate) }
                                                Text(grades.prefix(2).map { String($0.value) }.joined(separator: ", ") + (grades.count > 2 ? ", …" : ""))
                                                    .font(.slab(14)).foregroundStyle(Palette.text)
                                            }.padding(.horizontal, 25).frame(height: 50).studyCard()
                                        }.padding(.horizontal, 16)
                                    }.buttonStyle(.plain)
                                }
                            }.padding(.bottom, 90)
                        }
                    }
                }
                FloatingPlus { adding = true }.padding(10)
            }
        }
        .fullScreenCover(isPresented: $adding) { SubjectEditor() }
        .fullScreenCover(item: $editedSubject) { SubjectEditor(subject: $0) }
    }

    private var formattedDate: String { let f = DateFormatter(); f.dateFormat = "dd.MM.yyyy"; return f.string(from: currentDate) }
    private func shift(_ days: Int) { currentDate = Calendar.current.date(byAdding: .day, value: days, to: currentDate) ?? currentDate }
}
