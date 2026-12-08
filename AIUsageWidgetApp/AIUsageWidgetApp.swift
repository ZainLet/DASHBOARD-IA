import SwiftUI

@main
struct AIUsageWidgetApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)
            Text("AI Usage Widget")
                .font(.title2)
                .fontWeight(.semibold)
            Text("Adicione o widget à sua área de trabalho ou ao Centro de Notificações.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
        .frame(minWidth: 420, minHeight: 300)
    }
}