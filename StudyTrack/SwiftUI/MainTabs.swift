import SwiftUI

struct MainTabs: View {
    @State private var selection = 0
    private let icons = ["schedule", "notes", "events", "alarm", "calculator"]
    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch selection {
                case 0: ScheduleView()
                case 1: NotesView()
                case 2: EventsView()
                case 3: AlarmsView()
                default: CalculatorView()
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack(spacing: 0) {
                ForEach(0..<icons.count, id: \.self) { index in
                    Button { selection = index } label: {
                        Image("icon \(icons[index])\(selection == index ? " pressed" : "")")
                            .resizable().scaledToFit().frame(width: 34, height: 34).frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }.frame(height: 79).background(Color.white).overlay(alignment: .top) { Rectangle().fill(Palette.muted).frame(height: 1) }
        }.ignoresSafeArea(edges: .bottom)
    }
}

