import SwiftUI

enum Palette {
    static let text = Color(red: 0x58/255, green: 0x58/255, blue: 0x58/255)
    static let muted = Color(red: 0xD6/255, green: 0xD6/255, blue: 0xD6/255)
    static let card = Color(red: 0xF5/255, green: 0xF6/255, blue: 1)
    static let top = Color(red: 168/255, green: 182/255, blue: 1)
    static let bottom = Color(red: 32/255, green: 56/255, blue: 184/255)
    static let blue = Color(red: 68/255, green: 84/255, blue: 186/255)
    static let green = Color(red: 0, green: 179/255, blue: 131/255)
    static let cyan = Color(red: 0, green: 149/255, blue: 1)
    static let violet = Color(red: 115/255, green: 91/255, blue: 242/255)
}

extension Font {
    static func slab(_ size: CGFloat, medium: Bool = false) -> Font {
        .custom(medium ? "RobotoSlab-Medium" : "RobotoSlab-Regular", size: size)
    }
    static func poppins(_ size: CGFloat, medium: Bool = false) -> Font {
        .custom(medium ? "Poppins-Medium" : "Poppins-Regular", size: size)
    }
}

struct CardModifier: ViewModifier {
    var radius: CGFloat = 16
    func body(content: Content) -> some View {
        content.background(Palette.card).clipShape(RoundedRectangle(cornerRadius: radius))
            .shadow(color: Color(red: 0, green: 14/255, blue: 204/255).opacity(0.24), radius: 5, y: 1)
    }
}

extension View {
    func studyCard(radius: CGFloat = 16) -> some View { modifier(CardModifier(radius: radius)) }
}

struct GradientButtonStyle: ButtonStyle {
    var enabled = true
    var radius: CGFloat = 16
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(enabled ? .white : Palette.text)
            .background(enabled ? AnyShapeStyle(LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Palette.muted))
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

struct AppBackground<Content: View>: View {
    let title: String
    var notificationIcon = true
    @ViewBuilder var content: Content
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack {
                        Text(title).font(.slab(20)).foregroundStyle(.white)
                        Spacer()
                        if notificationIcon { Image("icon notifications").resizable().scaledToFit().frame(width: 28, height: 28) }
                    }.frame(height: max(87, geo.size.height * 0.17)).padding(.horizontal, 16).offset(y: -23)
                    Color.white.clipShape(.rect(topLeadingRadius: 10, topTrailingRadius: 10))
                }
                content.padding(.top, max(87, geo.size.height * 0.17))
            }
        }
    }
}

struct FloatingPlus: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) { Text("+").font(.system(size: 25, weight: .light)).frame(width: 60, height: 60) }
            .buttonStyle(GradientButtonStyle(radius: 10)).shadow(color: Palette.blue.opacity(0.25), radius: 5, y: 1)
    }
}

func minutesString(_ value: Int) -> String { String(format: "%02d:%02d", value / 60, value % 60) }

func dateString(_ date: Date, style: DateFormatter.Style = .short) -> String {
    let f = DateFormatter(); f.dateStyle = style; return f.string(from: date)
}
