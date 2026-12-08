import SwiftUI

struct DashboardView: View {
    @StateObject private var usageService = UsageService.shared
    @State private var showingSettings = false

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Dashboard de Uso")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                if usageService.lastSnapshot?.entries.isEmpty ?? true {
                    VStack(spacing: 12) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 64))
                            .foregroundColor(.secondary)

                        Text("Configure suas chaves de API")
                            .font(.headline)

                        Text("Adicione as chaves de API das IAs que você usa nas Configurações para começar a monitorar o uso.")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(40)
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(usageService.lastSnapshot!.entries) { usage in
                                UsageCard(usage: usage)
                            }

                            if !usageService.errors.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Avisos")
                                        .font(.headline)
                                        .foregroundColor(.orange)

                                    ForEach(usageService.errors, id: \.self) { error in
                                        Text(error)
                                            .font(.caption)
                                            .foregroundColor(.orange)
                                    }
                                }
                                .padding()
                                .background(Color.orange.opacity(0.1))
                                .cornerRadius(8)
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                Spacer(minLength: 20)

                HStack(spacing: 20) {
                    Button(action: { Task { await usageService.refresh() } }) {
                        Image(systemName: "arrow.clockwise")
                        Text("Atualizar")
                    }
                    .buttonStyle(.bordered)
                    .disabled(usageService.checkingKeys)

                    Button(action: { showingSettings = true }) {
                        Image(systemName: "gear")
                        Text("Configurações")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .frame(minWidth: 500, minHeight: 400)
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .task {
                await usageService.refresh()
            }
        }
    }
}

struct UsageCard: View {
    let usage: AIUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(usage.provider.displayName)
                    .font(.headline)

                Spacer()

                Image(systemName: usage.source == .manual ? "pencil.circle" : "checkmark.circle")
                    .foregroundColor(usage.source == .manual ? .orange : .green)
                    .font(.title2)
            }

            ProgressView(value: usage.fraction)
                .progressViewStyle(UsageProgressStyle(usage: usage))

            HStack {
                Text("\(formatNumber(usage.used)) / \(formatNumber(usage.limit)) \(usage.unit)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                if usage.limit > 0 {
                    let pct = Int(usage.fraction * 100)
                    Text("\(pct)%")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(colorForPercentage(usage.fraction))
                }
            }
        }
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }

    private func formatNumber(_ n: Int) -> String {
        if n >= 1_000_000 { return "\(n / 1_000_000)M" }
        if n >= 1_000 { return "\(n / 1_000)k" }
        return "\(n)"
    }

    private func colorForPercentage(_ fraction: Double) -> Color {
        if fraction > 0.9 { return .red }
        if fraction > 0.7 { return .orange }
        return .green
    }
}

struct UsageProgressStyle: ProgressViewStyle {
    let usage: AIUsage

    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 8)

                RoundedRectangle(cornerRadius: 4)
                    .fill(colorForPercentage(usage.fraction))
                    .frame(width: geometry.size.width * CGFloat(usage.fraction), height: 8)
            }
        }
        .frame(height: 8)
    }

    private func colorForPercentage(_ fraction: Double) -> Color {
        if fraction > 0.9 { return .red }
        if fraction > 0.7 { return .orange }
        return .green
    }
}