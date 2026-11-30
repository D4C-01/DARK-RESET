import SwiftUI

enum DRTheme {
    static var blue: Color { Color("DarkResetBlue") }
    static var blueDeep: Color { Color("DarkResetBlueDeep") }
    static var text: Color { .white }
    static var muted: Color { Color.white.opacity(0.55) }
    static var success: Color { Color(red: 0.24, green: 0.81, blue: 0.56) }
    static var danger: Color { Color(red: 1.0, green: 0.36, blue: 0.45) }

    static var background: some View {
        LinearGradient(colors: [blueDeep, blue],
                       startPoint: .top, endPoint: .bottom)
        .ignoresSafeArea()
    }
}