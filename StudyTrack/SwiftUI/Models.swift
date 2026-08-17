import Foundation

struct ScheduleSlot: Codable, Identifiable, Hashable {
    var id = UUID()
    var weekday: Int
    var startMinutes: Int
    var endMinutes: Int
}

struct GradeItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var value: Int
    var date: Date
}

struct SubjectItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var startDate: Date
    var endDate: Date
    var slots: [ScheduleSlot]
    var grades: [GradeItem]
}

struct NoteItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var subjectID: UUID
    var topic: String
    var homework: String
    var date: Date
    var imageData: Data?
}

struct EventItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var subjectID: UUID
    var type: Int
    var date: Date
    var startMinutes: Int
    var endMinutes: Int
    var details: String
    var reminderDaysBefore: Int
}

struct AlarmItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var timeMinutes: Int
    var weekdays: Set<Int>
    var beforeFirstLesson: Bool
    var enabled: Bool
}

struct StudyData: Codable {
    var subjects: [SubjectItem] = []
    var notes: [NoteItem] = []
    var events: [EventItem] = []
    var alarms: [AlarmItem] = []
}

extension Calendar {
    func mondayIndex(for date: Date) -> Int {
        (component(.weekday, from: date) + 5) % 7
    }
}

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }
}

