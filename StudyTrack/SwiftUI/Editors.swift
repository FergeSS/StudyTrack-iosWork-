import SwiftUI
import PhotosUI

struct EditorShell<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    @ViewBuilder var content: Content
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                HStack {
                    Button { dismiss() } label: { Image("icon back").resizable().scaledToFit().frame(width: 28, height: 28) }
                    Spacer(); Text(title).font(.slab(20)).foregroundStyle(.white); Spacer(); Color.clear.frame(width: 28)
                }.padding(.horizontal, 16).frame(height: max(80, geo.size.height * 0.16))
                Color.white.clipShape(.rect(topLeadingRadius: 10, topTrailingRadius: 10)).padding(.top, max(80, geo.size.height * 0.16)).ignoresSafeArea(edges: .bottom)
                content.padding(.top, max(80, geo.size.height * 0.16))
            }
        }
    }
}

private struct FieldCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View { content.padding(.horizontal, 10).frame(height: 50).frame(maxWidth: .infinity).studyCard() }
}

struct SubjectEditor: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let original: SubjectItem?
    @State private var name: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var slots: [ScheduleSlot]
    @State private var grades: [GradeItem]
    @State private var alert = ""
    @State private var deleting = false

    init(subject: SubjectItem? = nil) {
        original = subject
        _name = State(initialValue: subject?.name ?? "")
        _startDate = State(initialValue: subject?.startDate ?? Date())
        _endDate = State(initialValue: subject?.endDate ?? Calendar.current.date(byAdding: .month, value: 4, to: Date())!)
        _slots = State(initialValue: subject?.slots ?? [])
        _grades = State(initialValue: subject?.grades ?? [])
    }

    var body: some View {
        EditorShell(title: store.text(original == nil ? "Add Schedule" : "Edit Schedule")) {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 20) {
                        Text(store.text("subject_info_header")).font(.slab(15, medium: true)).foregroundStyle(Palette.text).padding(.top, 20)
                        FieldCard { TextField(store.text("subject_name_placeholder"), text: $name).font(.slab(14)).foregroundStyle(Palette.text) }.padding(.horizontal, 12)
                        HStack(spacing: 20) {
                            dateCard(store.text("start_date_placeholder"), $startDate)
                            dateCard(store.text("end_date_placeholder"), $endDate)
                        }.padding(.horizontal, 18)
                        HStack(spacing: 6) {
                            ForEach(0..<7) { day in
                                Button { toggle(day) } label: {
                                    Text(dayName(day)).font(.system(size: 14)).frame(width: 44, height: 44)
                                        .foregroundStyle(slots.contains { $0.weekday == day } ? .white : Palette.muted)
                                        .background(slots.contains { $0.weekday == day } ? AnyShapeStyle(LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Palette.card))
                                        .clipShape(RoundedRectangle(cornerRadius: 16)).shadow(color: Palette.blue.opacity(0.2), radius: 4, y: 1)
                                }
                            }
                        }
                        ForEach($slots) { $slot in SlotRow(slot: $slot, label: dayName(slot.weekday)) }
                        VStack(alignment: .leading, spacing: 10) {
                            Text(store.text("grades")).font(.slab(15, medium: true)).foregroundStyle(Palette.text)
                            HStack {
                                Menu { ForEach(0...5, id: \.self) { value in Button("\(value)") { grades.append(GradeItem(value: value, date: Date())) } } } label: {
                                    Text("+").frame(width: 50, height: 50)
                                }.buttonStyle(GradientButtonStyle())
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 20) { ForEach($grades) { $grade in GradeCard(grade: $grade) { grades.removeAll { $0.id == grade.id } } } }
                                }
                            }
                        }.padding(.horizontal, 20)
                    }.padding(.bottom, 20)
                }
                HStack(spacing: 10) {
                    if original != nil { Button(store.text("delete")) { deleting = true }.frame(maxWidth: .infinity, minHeight: 50).buttonStyle(GradientButtonStyle()) }
                    Button(store.text("save")) { save() }.frame(maxWidth: .infinity, minHeight: 50).buttonStyle(GradientButtonStyle(enabled: canSave)).disabled(!canSave)
                }.padding(.horizontal, 12).padding(.vertical, 20)
            }
        }
        .alert(alert, isPresented: Binding(get: { !alert.isEmpty }, set: { if !$0 { alert = "" } })) { Button("OK") {} }
        .alert(store.text("delete_confirmation_title"), isPresented: $deleting) {
            Button(store.text("cancel"), role: .cancel) {}; Button(store.text("delete"), role: .destructive) { if let original { store.deleteSubject(original.id); dismiss() } }
        } message: { Text(store.text("delete_schedule_confirmation")) }
    }

    private var canSave: Bool { !name.isEmpty && !slots.isEmpty && startDate < endDate }
    private func toggle(_ day: Int) {
        if slots.contains(where: { $0.weekday == day }) { slots.removeAll { $0.weekday == day } }
        else { slots.append(ScheduleSlot(weekday: day, startMinutes: 9*60, endMinutes: 10*60)); slots.sort { $0.weekday < $1.weekday } }
    }
    private func save() {
        if store.data.subjects.contains(where: { $0.name == name && $0.id != original?.id }) { alert = store.text("subject_already_exists"); return }
        guard startDate < endDate else { alert = store.text("invalid_date_range"); return }
        guard slots.allSatisfy({ $0.startMinutes < $0.endMinutes }) else { alert = store.text("invalid_time_range"); return }
        let item = SubjectItem(id: original?.id ?? UUID(), name: name, startDate: startDate, endDate: endDate, slots: slots, grades: grades)
        store.upsertSubject(item); dismiss()
    }
    private func dayName(_ i: Int) -> String { store.text(["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][i]) }
    private func dateCard(_ title: String, _ value: Binding<Date>) -> some View {
        FieldCard { DatePicker(title, selection: value, displayedComponents: .date).labelsHidden().font(.slab(14)) }
    }
}

private struct SlotRow: View {
    @Binding var slot: ScheduleSlot
    let label: String
    var body: some View {
        HStack(spacing: 10) {
            Text(label).font(.system(size: 14)).foregroundStyle(.white).frame(width: 44, height: 44)
                .background(LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom)).clipShape(RoundedRectangle(cornerRadius: 16))
            HStack {
                VStack(alignment: .leading, spacing: 0) { Text("Lesson\nstarts").font(.system(size: 10)).foregroundStyle(Palette.muted); TimeMenu(value: $slot.startMinutes) }
                Divider().padding(.vertical, 4)
                VStack(alignment: .leading, spacing: 0) { Text("Lesson\nends").font(.system(size: 10)).foregroundStyle(Palette.muted); TimeMenu(value: $slot.endMinutes) }
            }.padding(.horizontal, 10).frame(width: 296, height: 50).studyCard()
        }
    }
}

private struct TimeMenu: View {
    @Binding var value: Int
    var body: some View {
        Menu { ForEach(stride(from: 0, through: 23*60+45, by: 15).map { $0 }, id: \.self) { minute in Button(minutesString(minute)) { value = minute } } }
        label: { Text(minutesString(value)).font(.slab(14)).foregroundStyle(Palette.text) }
    }
}

private struct GradeCard: View {
    @Binding var grade: GradeItem
    let delete: () -> Void
    var body: some View {
        HStack(spacing: 4) {
            DatePicker("", selection: $grade.date, displayedComponents: .date).labelsHidden().scaleEffect(0.75).frame(width: 105)
            Menu { ForEach(0...5, id: \.self) { v in Button("\(v)") { grade.value = v } }; Button("Delete", role: .destructive, action: delete) }
            label: { Text("\(grade.value)").foregroundStyle(.white).frame(width: 40, height: 40).background(LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom)).clipShape(RoundedRectangle(cornerRadius: 10)) }
        }.frame(width: 160, height: 50).studyCard()
    }
}

struct NoteEditor: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let original: NoteItem?
    @State private var subjectID: UUID?
    @State private var topic: String
    @State private var homework: String
    @State private var date: Date
    @State private var imageData: Data?
    @State private var photo: PhotosPickerItem?
    @State private var deleting = false

    init(note: NoteItem? = nil) {
        original = note; _subjectID = State(initialValue: note?.subjectID); _topic = State(initialValue: note?.topic ?? "")
        _homework = State(initialValue: note?.homework ?? ""); _date = State(initialValue: note?.date ?? Date()); _imageData = State(initialValue: note?.imageData)
    }
    var body: some View {
        EditorShell(title: store.text(original == nil ? "Add note" : "Edit note")) {
            VStack {
                ScrollView {
                    VStack(spacing: 20) {
                        FieldCard { Menu { ForEach(store.data.subjects) { s in Button(s.name) { subjectID = s.id } } } label: { HStack { Text(subjectID.map(store.subjectName) ?? store.text("Select a lesson")); Spacer() }.foregroundStyle(subjectID == nil ? Palette.muted : Palette.text).font(.slab(14)) } }
                        FieldCard { TextField(store.text("Topic of the note"), text: $topic).font(.slab(14)) }
                        FieldCard { TextField(store.text("Homework"), text: $homework).font(.slab(14)) }
                        FieldCard { DatePicker(store.text("Date"), selection: $date, displayedComponents: .date).labelsHidden() }
                        PhotosPicker(selection: $photo, matching: .images) {
                            if let imageData, let image = UIImage(data: imageData) { Image(uiImage: image).resizable().scaledToFill().frame(width: 350, height: 190).clipShape(RoundedRectangle(cornerRadius: 16)) }
                            else { Image("add photo frame").resizable().scaledToFit().frame(width: 350) }
                        }.onChange(of: photo) { item in Task { imageData = try? await item?.loadTransferable(type: Data.self) } }
                    }.padding(20)
                }
                HStack(spacing: 10) {
                    if original != nil { Button(store.text("delete")) { deleting = true }.frame(maxWidth: .infinity, minHeight: 50).buttonStyle(GradientButtonStyle()) }
                    Button(store.text("save")) { save() }.frame(maxWidth: .infinity, minHeight: 50).buttonStyle(GradientButtonStyle(enabled: canSave)).disabled(!canSave)
                }.padding(20)
            }
        }.alert(store.text("Delete Note"), isPresented: $deleting) {
            Button(store.text("cancel"), role: .cancel) {}; Button(store.text("delete"), role: .destructive) { if let original { store.deleteNote(original.id); dismiss() } }
        } message: { Text(store.text("Are you sure you want to delete this note?")) }
    }
    private var canSave: Bool { subjectID != nil && !topic.isEmpty && !homework.isEmpty }
    private func save() { guard let subjectID else { return }; store.upsertNote(NoteItem(id: original?.id ?? UUID(), subjectID: subjectID, topic: topic, homework: homework, date: date, imageData: imageData)); dismiss() }
}

struct EventEditor: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let original: EventItem?
    @State private var type: Int
    @State private var subjectID: UUID?
    @State private var date: Date
    @State private var start: Int
    @State private var end: Int
    @State private var details: String
    @State private var reminder: Int
    @State private var deleting = false

    init(event: EventItem? = nil, initialDate: Date = Date()) {
        original = event; _type = State(initialValue: event?.type ?? 0); _subjectID = State(initialValue: event?.subjectID)
        _date = State(initialValue: event?.date ?? initialDate); _start = State(initialValue: event?.startMinutes ?? 9*60)
        _end = State(initialValue: event?.endMinutes ?? 10*60); _details = State(initialValue: event?.details ?? ""); _reminder = State(initialValue: event?.reminderDaysBefore ?? 0)
    }
    var body: some View {
        EditorShell(title: store.text(original == nil ? "add_event_title" : "edit_event_title")) {
            VStack {
                ScrollView {
                    VStack(spacing: 20) {
                        HStack(spacing: 30) {
                            ForEach(0..<3) { index in
                                Button { type = index } label: {
                                    VStack(spacing: 7) {
                                        Circle().stroke(categoryColor(index), lineWidth: 2).background(Circle().fill(type == index ? categoryColor(index) : .clear)).frame(width: 22, height: 22)
                                        Text(store.text(["other", "test", "exam"][index])).font(.slab(13)).foregroundStyle(categoryColor(index))
                                    }
                                }.buttonStyle(.plain)
                            }
                        }.padding(.top, 24)
                        FieldCard { Menu { ForEach(store.data.subjects) { s in Button(s.name) { subjectID = s.id } } } label: { HStack { Text(subjectID.map(store.subjectName) ?? store.text("select_subject")); Spacer(); Image(systemName: "chevron.down") }.font(.slab(14)).foregroundStyle(subjectID == nil ? Palette.muted : Palette.text) } }
                        HStack(spacing: 20) {
                            FieldCard { DatePicker(store.text("date"), selection: $date, displayedComponents: .date).labelsHidden() }
                            FieldCard { HStack { TimeMenu(value: $start); Text("–"); TimeMenu(value: $end) } }
                        }
                        ZStack(alignment: .topLeading) {
                            if details.isEmpty { Text(store.text("enter_description")).font(.slab(14)).foregroundStyle(Palette.muted).padding(14) }
                            TextEditor(text: $details).font(.slab(14)).foregroundStyle(Palette.text).scrollContentBackground(.hidden).padding(6)
                        }.frame(height: 120).studyCard()
                        FieldCard {
                            HStack { Text(store.text("reminder")); Spacer(); Menu { ForEach(0...3, id: \.self) { days in Button(reminderText(days)) { reminder = days } } } label: { HStack { Text(reminderText(reminder)); Image(systemName: "chevron.down") } } }
                                .font(.slab(14)).foregroundStyle(Palette.text)
                        }
                    }.padding(.horizontal, 12).padding(.bottom, 20)
                }
                HStack(spacing: 10) {
                    if original != nil { Button(store.text("delete")) { deleting = true }.frame(maxWidth: .infinity, minHeight: 50).buttonStyle(GradientButtonStyle()) }
                    Button(store.text("save")) { save() }.frame(maxWidth: .infinity, minHeight: 50).buttonStyle(GradientButtonStyle(enabled: canSave)).disabled(!canSave)
                }.padding(20)
            }
        }.alert(store.text("delete_event_title"), isPresented: $deleting) {
            Button(store.text("cancel"), role: .cancel) {}; Button(store.text("delete"), role: .destructive) { if let original { store.deleteEvent(original.id); dismiss() } }
        } message: { Text(store.text("delete_event_message")) }
    }
    private var canSave: Bool { subjectID != nil && !details.isEmpty && start < end }
    private func save() { guard let subjectID else { return }; store.upsertEvent(EventItem(id: original?.id ?? UUID(), subjectID: subjectID, type: type, date: date, startMinutes: start, endMinutes: end, details: details, reminderDaysBefore: reminder)); dismiss() }
    private func categoryColor(_ i: Int) -> Color { [Palette.green, Palette.cyan, Palette.violet][i] }
    private func reminderText(_ days: Int) -> String { store.text(days == 0 ? "reminder_none" : "reminder_\(days)_day\(days == 1 ? "" : "s")") }
}

struct AlarmEditor: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let original: AlarmItem?
    @State private var name: String
    @State private var weekdays: Set<Int>
    @State private var beforeLesson: Bool
    @State private var time: Int
    @State private var enabled: Bool
    @State private var deleting = false

    init(alarm: AlarmItem? = nil) {
        original = alarm; _name = State(initialValue: alarm?.name ?? ""); _weekdays = State(initialValue: alarm?.weekdays ?? [])
        _beforeLesson = State(initialValue: alarm?.beforeFirstLesson ?? false); _time = State(initialValue: alarm?.timeMinutes ?? 8*60); _enabled = State(initialValue: alarm?.enabled ?? true)
    }
    var body: some View {
        EditorShell(title: store.text(original == nil ? "add_alarm_title" : "edit_alarm_title")) {
            VStack {
                ScrollView {
                    VStack(spacing: 20) {
                        FieldCard { TextField(store.text("alarm_name_placeholder"), text: $name).font(.slab(14)) }.padding(.top, 24)
                        HStack(spacing: 6) {
                            ForEach(0..<7) { day in
                                Button { if weekdays.contains(day) { weekdays.remove(day) } else { weekdays.insert(day) } } label: {
                                    Text(dayName(day)).font(.system(size: 14)).frame(width: 44, height: 44).foregroundStyle(weekdays.contains(day) ? .white : Palette.muted)
                                        .background(weekdays.contains(day) ? AnyShapeStyle(LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Palette.card))
                                        .clipShape(RoundedRectangle(cornerRadius: 16)).shadow(color: Palette.blue.opacity(0.2), radius: 4, y: 1)
                                }
                            }
                        }
                        FieldCard { Toggle(store.text("1m_before_first_lesson"), isOn: $beforeLesson).font(.slab(14)).tint(Palette.top) }
                        FieldCard {
                            HStack { Text(beforeLesson ? store.text("disabled_custom_time") : store.text("custom_time_placeholder")).font(.slab(14)).foregroundStyle(beforeLesson ? Palette.muted : Palette.text); Spacer(); TimeMenu(value: $time).disabled(beforeLesson).opacity(beforeLesson ? 0.35 : 1) }
                        }
                        FieldCard { Toggle(store.text("notifications"), isOn: $enabled).font(.slab(14)).tint(Palette.top) }
                    }.padding(.horizontal, 12)
                }
                HStack(spacing: 10) {
                    if original != nil { Button(store.text("delete")) { deleting = true }.frame(maxWidth: .infinity, minHeight: 50).buttonStyle(GradientButtonStyle()) }
                    Button(store.text("save")) { save() }.frame(maxWidth: .infinity, minHeight: 50).buttonStyle(GradientButtonStyle(enabled: canSave)).disabled(!canSave)
                }.padding(20)
            }
        }.alert(store.text("confirm_delete"), isPresented: $deleting) {
            Button(store.text("cancel"), role: .cancel) {}; Button(store.text("delete"), role: .destructive) { if let original { store.deleteAlarm(original.id); dismiss() } }
        } message: { Text(store.text("delete_alarm_confirmation")) }
    }
    private var canSave: Bool { !name.isEmpty && !weekdays.isEmpty }
    private func save() {
        let now = Date()
        let currentMinutes = Calendar.current.component(.hour, from: now) * 60 + Calendar.current.component(.minute, from: now)
        store.upsertAlarm(AlarmItem(id: original?.id ?? UUID(), name: name, timeMinutes: beforeLesson ? currentMinutes : time, weekdays: weekdays, beforeFirstLesson: beforeLesson, enabled: enabled))
        dismiss()
    }
    private func dayName(_ i: Int) -> String { store.text(["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][i]) }
}
