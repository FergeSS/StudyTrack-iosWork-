import SwiftUI
import UserNotifications

@main
struct StudyTrackApp: App {
    @StateObject private var store = AppStore()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store).preferredColorScheme(.light)
                .task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @State private var started = false
    @State private var policy = false
    var body: some View {
        NavigationStack {
            Group {
                if started { MainTabs() }
                else { StartView(started: $started, policy: $policy) }
            }.toolbar(.hidden, for: .navigationBar)
                .navigationDestination(isPresented: $policy) { PolicyView() }
        }
    }
}

struct StartView: View {
    @EnvironmentObject private var store: AppStore
    @Binding var started: Bool
    @Binding var policy: Bool
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Image("startScreen").resizable().scaledToFill().frame(width: geo.size.width, height: geo.size.height).clipped().ignoresSafeArea()
                Button { store.language = store.language == "ru" ? "en" : "ru" } label: {
                    Image(store.language).resizable().frame(width: 34, height: 34)
                }.position(x: geo.size.width - 47, y: 107)
                Button { started = true } label: {
                    Image("start_\(store.language)").resizable().scaledToFit().frame(width: 317, height: 60)
                }.position(x: geo.size.width / 2, y: geo.size.height * 0.81 + 30)
                Button { policy = true } label: {
                    Image("privacy_\(store.language)").resizable().scaledToFit().frame(width: 98, height: 32)
                }.position(x: geo.size.width / 2, y: geo.size.height * 0.91 + 12)
            }
        }.ignoresSafeArea()
    }
}

struct PolicyView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            HStack { Button { dismiss() } label: { Image("icon back") }; Spacer() }.padding(.horizontal, 18).frame(height: 54)
            if let url = Bundle.main.url(forResource: "terms", withExtension: "html"), let html = try? String(contentsOf: url) {
                ScrollView { Text(html.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)).font(.slab(14)).foregroundStyle(Palette.text).padding(20) }
            }
        }.background(LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }
}
