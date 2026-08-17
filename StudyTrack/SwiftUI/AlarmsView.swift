import SwiftUI

struct AlarmsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var adding = false
    @State private var edited: AlarmItem?
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottomTrailing) {
                LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack { Text(store.text("Alarms")).font(.slab(20)).foregroundStyle(.white); Spacer(); Image("icon notifications").resizable().frame(width: 28, height: 28) }
                        .padding(.horizontal, 16).frame(height: max(80, geo.size.height * 0.16))
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(store.data.alarms) { alarm in
                                Button { edited = alarm } label: { alarmRow(alarm) }.buttonStyle(.plain)
                            }
                        }.padding(.bottom, 90)
                    }
                }
                FloatingPlus { adding = true }.padding(10)
            }
        }
        .fullScreenCover(isPresented: $adding) { AlarmEditor() }
        .fullScreenCover(item: $edited) { AlarmEditor(alarm: $0) }
    }

    private func alarmRow(_ alarm: AlarmItem) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(alarm.name).font(.slab(20, medium: true))
                Text(displayTime(alarm)).font(.slab(32, medium: true))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 14) {
                Toggle("", isOn: Binding(get: { alarm.enabled }, set: { value in var copy = alarm; copy.enabled = value; store.upsertAlarm(copy) }))
                    .labelsHidden().tint(Color(red: 0.73, green: 0.82, blue: 1))
                HStack(spacing: 7) {
                    ForEach(0..<7) { day in Text(dayName(day)).font(.custom("Roboto-Regular", size: 14)).foregroundStyle(alarm.weekdays.contains(day) ? Palette.cyan : .white) }
                }
            }
        }.foregroundStyle(.white).padding(12).frame(width: 350, height: 100)
            .background(Color.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius: 20)).padding(.vertical, 10)
    }

    private func displayTime(_ alarm: AlarmItem) -> String {
        alarm.beforeFirstLesson ? "--:--" : minutesString(alarm.timeMinutes)
    }
    private func dayName(_ index: Int) -> String { store.text(["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][index]) }
}
