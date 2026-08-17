import SwiftUI

struct EventsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var month = Date().startOfDay
    @State private var selected = Date().startOfDay
    @State private var adding = false
    @State private var edited: EventItem?

    private var events: [EventItem] { store.data.events.filter { Calendar.current.isDate($0.date, inSameDayAs: selected) }.sorted { $0.startMinutes < $1.startMinutes } }

    var body: some View {
        AppBackground(title: store.text("Events")) {
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 8) {
                    CalendarGrid(month: $month, selected: $selected)
                        .environmentObject(store).frame(height: 380).padding(.horizontal, 10).padding(.top, 10)
                    Capsule().fill(Palette.bottom.opacity(0.5)).frame(width: 26, height: 2)
                    if events.isEmpty {
                        Text(store.text("no_events")).font(.slab(14)).foregroundStyle(Palette.muted).frame(maxWidth: .infinity, minHeight: 50)
                    } else {
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(events) { event in
                                    Button { edited = event } label: {
                                        EventRow(event: event).environmentObject(store)
                                    }.buttonStyle(.plain)
                                }
                            }.padding(.bottom, 80)
                        }
                    }
                    Spacer(minLength: 0)
                }
                FloatingPlus { adding = true }.padding(10)
            }
        }
        .fullScreenCover(isPresented: $adding) { EventEditor(initialDate: selected) }
        .fullScreenCover(item: $edited) { EventEditor(event: $0) }
    }
}

private struct EventRow: View {
    @EnvironmentObject var store: AppStore
    let event: EventItem
    private var color: Color { [Palette.green, Palette.cyan, Palette.violet][max(0, min(2, event.type))] }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Circle().stroke(color, lineWidth: 1).frame(width: 10, height: 10)
                Text(store.subjectName(event.subjectID)).font(.slab(12)).foregroundStyle(color)
                Spacer()
                Text("\(minutesString(event.startMinutes)) - \(minutesString(event.endMinutes))").font(.custom("Roboto-Regular", size: 12)).foregroundStyle(Palette.text)
            }
            Text(event.details).font(.slab(14)).foregroundStyle(Palette.text)
        }.padding(.horizontal, 10).frame(width: 350, height: 50, alignment: .leading).studyCard().padding(.vertical, 5)
    }
}

struct CalendarGrid: View {
    @EnvironmentObject private var store: AppStore
    @Binding var month: Date
    @Binding var selected: Date
    private var calendar: Calendar { var c = Calendar.current; c.firstWeekday = 2; return c }
    private var days: [Date] {
        let parts = calendar.dateComponents([.year, .month], from: month)
        let first = calendar.date(from: parts)!
        let offset = (calendar.component(.weekday, from: first) + 5) % 7
        let count = calendar.range(of: .day, in: .month, for: first)!.count
        let cells = offset + count + (7 - ((offset + count) % 7)) % 7
        let start = calendar.date(byAdding: .day, value: -offset, to: first)!
        return (0..<cells).map { calendar.date(byAdding: .day, value: $0, to: start)! }
    }
    var body: some View {
        VStack(spacing: 18) {
            HStack {
                arrow("chevron.left") { month = calendar.date(byAdding: .month, value: -1, to: month)! }
                Spacer()
                VStack(spacing: 2) {
                    Text(monthName).font(.custom("Roboto-Regular", size: 20)).foregroundStyle(Palette.text)
                    Text(year).font(.custom("Roboto-Regular", size: 12)).foregroundStyle(Palette.muted)
                }
                Spacer()
                arrow("chevron.right") { month = calendar.date(byAdding: .month, value: 1, to: month)! }
            }.padding(.horizontal, 20).frame(height: 50)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 18) {
                ForEach(["day_monday", "day_tuesday", "day_wednesday", "day_thursday", "day_friday", "day_saturday", "day_sunday"], id: \.self) {
                    Text(store.text($0)).font(.custom("Roboto-Regular", size: 13)).foregroundStyle(Palette.muted)
                }
                ForEach(days, id: \.self) { day in
                    Button { selected = day } label: {
                        ZStack {
                            Circle().fill(calendar.isDate(day, inSameDayAs: selected) ? Palette.blue : .clear)
                            Circle().stroke(calendar.isDateInToday(day) ? Palette.blue : .clear, lineWidth: 1)
                            Text("\(calendar.component(.day, from: day))").font(.custom("Roboto-Regular", size: 13))
                                .foregroundStyle(calendar.isDate(day, inSameDayAs: selected) ? .white : (calendar.isDate(day, equalTo: month, toGranularity: .month) ? Palette.text : Palette.muted))
                        }.frame(width: 30, height: 30).overlay(alignment: .bottom) { eventDots(day) }
                    }.buttonStyle(.plain)
                }
            }
        }
    }
    private func arrow(_ name: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: name).frame(width: 34, height: 34).foregroundStyle(Palette.text).overlay(RoundedRectangle(cornerRadius: 10).stroke(Palette.muted)) }
    }
    private var monthName: String { let f = DateFormatter(); f.locale = Locale(identifier: store.language); f.dateFormat = "LLLL"; return f.string(from: month).capitalized }
    private var year: String { let f = DateFormatter(); f.dateFormat = "yyyy"; return f.string(from: month) }
    @ViewBuilder private func eventDots(_ day: Date) -> some View {
        let values = store.data.events.filter { calendar.isDate($0.date, inSameDayAs: day) }.prefix(3)
        HStack(spacing: 2) { ForEach(Array(values), id: \.id) { event in Circle().stroke([Palette.green, Palette.cyan, Palette.violet][max(0, min(2, event.type))], lineWidth: 1).frame(width: 5, height: 5) } }.offset(y: 1)
    }
}

