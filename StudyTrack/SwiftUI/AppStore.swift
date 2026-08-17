import Foundation
import UserNotifications

@MainActor
final class AppStore: ObservableObject {
    @Published var data = StudyData() { didSet { save() } }
    @Published var language: String { didSet { UserDefaults.standard.set(language, forKey: "appLang") } }

    private let fileURL: URL

    init() {
        let selectedLanguage = UserDefaults.standard.string(forKey: "appLang") ?? "en"
        let selectedFileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("StudyTrack.json")
        _language = Published(initialValue: selectedLanguage)
        fileURL = selectedFileURL
        UserDefaults.standard.set(selectedLanguage, forKey: "appLang")
        if let bytes = try? Data(contentsOf: selectedFileURL), let decoded = try? JSONDecoder.study.decode(StudyData.self, from: bytes) {
            data = decoded
        }
    }

    func text(_ key: String) -> String {
        guard let path = Bundle.main.path(forResource: language, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return key }
        return NSLocalizedString(key, bundle: bundle, comment: "")
    }

    func subject(_ id: UUID) -> SubjectItem? { data.subjects.first { $0.id == id } }
    func subjectName(_ id: UUID) -> String { subject(id)?.name ?? "" }

    func upsertSubject(_ subject: SubjectItem) {
        if let i = data.subjects.firstIndex(where: { $0.id == subject.id }) { data.subjects[i] = subject }
        else { data.subjects.append(subject) }
    }

    func deleteSubject(_ id: UUID) {
        data.subjects.removeAll { $0.id == id }
        data.notes.removeAll { $0.subjectID == id }
        data.events.removeAll { $0.subjectID == id }
    }

    func upsertNote(_ note: NoteItem) {
        if let i = data.notes.firstIndex(where: { $0.id == note.id }) { data.notes[i] = note }
        else { data.notes.append(note) }
    }

    func deleteNote(_ id: UUID) { data.notes.removeAll { $0.id == id } }

    func upsertEvent(_ event: EventItem) {
        if let i = data.events.firstIndex(where: { $0.id == event.id }) { data.events[i] = event }
        else { data.events.append(event) }
        schedule(event)
    }

    func deleteEvent(_ id: UUID) {
        data.events.removeAll { $0.id == id }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["event-\(id)"])
    }

    func upsertAlarm(_ alarm: AlarmItem) {
        if let i = data.alarms.firstIndex(where: { $0.id == alarm.id }) { data.alarms[i] = alarm }
        else { data.alarms.append(alarm) }
        schedule(alarm)
    }

    func deleteAlarm(_ id: UUID) {
        data.alarms.removeAll { $0.id == id }
        removeAlarmNotifications(id)
    }

    func firstLessonMinutes(weekday: Int) -> Int? {
        data.subjects.flatMap(\.slots).filter { $0.weekday == weekday }.map(\.startMinutes).min()
    }

    private func save() {
        guard let bytes = try? JSONEncoder.study.encode(data) else { return }
        try? bytes.write(to: fileURL, options: .atomic)
    }

    private func schedule(_ event: EventItem) {
        let center = UNUserNotificationCenter.current()
        let identifier = "event-\(event.id)"
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard event.reminderDaysBefore > 0,
              let reminderDate = Calendar.current.date(byAdding: .day, value: -event.reminderDaysBefore, to: event.date) else { return }
        let content = UNMutableNotificationContent()
        content.title = subjectName(event.subjectID)
        content.body = event.details
        content.sound = .default
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminderDate)
        center.add(UNNotificationRequest(identifier: identifier, content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)))
    }

    private func removeAlarmNotifications(_ id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: (0..<7).map { "alarm-\(id)-\($0)" })
    }

    private func schedule(_ alarm: AlarmItem) {
        removeAlarmNotifications(alarm.id)
        guard alarm.enabled else { return }
        for weekday in alarm.weekdays {
            let minutes = alarm.timeMinutes
            var components = DateComponents()
            components.weekday = ((weekday + 1) % 7) + 1
            components.hour = minutes / 60
            components.minute = minutes % 60
            let content = UNMutableNotificationContent()
            content.title = alarm.name
            content.body = alarm.beforeFirstLesson ? text("Reminder: 30 minutes before first lesson") : text("Alarm notification")
            content.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "alarm-\(alarm.id)-\(weekday)", content: content,
                                                                           trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)))
        }
    }
}

private extension JSONEncoder {
    static var study: JSONEncoder { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e }
}

private extension JSONDecoder {
    static var study: JSONDecoder { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }
}
