import SwiftUI

struct SettingsView: View {
    @StateObject private var usageService = UsageService.shared
    @State private var apiKeys: [AIProvider: String] = [:]
    @State private var manualLimits: [AIProvider: String] = [:]
    @State private var showAPIKey: [AIProvider: Bool] = [:]
    @State private var saving: Bool = false
    @State private var statusMessage: String = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Chaves de API")) {
                    ForEach(AIProvider.allCases) { provider in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(provider.displayName)
                                    .font(.headline)
                                Spacer()
                                if KeychainStore.shared.apiKey(for: provider) != nil {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                } else {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.red)
                                }
                            }

                            HStack {
                                if showAPIKey[provider] == true {
                                    TextField("API Key", text: bindingForAPIKey(provider))
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                } else {
                                    SecureField("API Key", text: bindingForAPIKey(provider))
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                }
                                Button(action: { showAPIKey[provider] = !(showAPIKey[provider] ?? false) }) {
                                    Image(systemName: showAPIKey[provider] == true ? "eye.slash" : "eye")
                                }
                            }

                            HStack {
                                Button("Salvar") {
                                    saveAPIKey(provider)
                                }
                                .disabled(apiKeys[provider]?.isEmpty ?? true)

                                Button("Remover") {
                                    removeAPIKey(provider)
                                }
                                .disabled(KeychainStore.shared.apiKey(for: provider) == nil)
                                .foregroundColor(.red)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section(header: Text("Limites manuais")) {
                    Text("Configure o limite esperado para cada provedor (tokens por período).")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    ForEach(AIProvider.allCases) { provider in
                        HStack {
                            Text(provider.displayName)
                            Spacer()
                            TextField("Limite", text: bindingForLimit(provider))
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .frame(width: 120)
                                .keyboardType(.numberPad)
                        }
                    }
                }

                Section {
                    Button(action: { Task { await usageService.refresh() } }) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("Atualizar agora")
                        }
                    }
                    .disabled(usageService.checkingKeys)

                    if !statusMessage.isEmpty {
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Configurações")
            .onAppear {
                loadCurrentKeys()
            }
        }
    }

    private func bindingForAPIKey(_ provider: AIProvider) -> Binding<String> {
        Binding(
            get: { apiKeys[provider] ?? KeychainStore.shared.apiKey(for: provider) ?? "" },
            set: { apiKeys[provider] = $0 }
        )
    }

    private func bindingForLimit(_ provider: AIProvider) -> Binding<String> {
        Binding(
            get: {
                if let limit = ManualLimitsStore.shared.limit(for: provider) {
                    return String(limit)
                }
                return ""
            },
            set: { newValue in
                if let value = Int(newValue), value > 0 {
                    ManualLimitsStore.shared.setLimit(value, for: provider)
                } else if newValue.isEmpty {
                    ManualLimitsStore.shared.removeLimit(for: provider)
                }
            }
        )
    }

    private func loadCurrentKeys() {
        for provider in AIProvider.allCases {
            apiKeys[provider] = KeychainStore.shared.apiKey(for: provider) ?? ""
        }
    }

    private func saveAPIKey(_ provider: AIProvider) {
        guard let key = apiKeys[provider], !key.isEmpty else { return }
        if KeychainStore.shared.setAPIKey(key, for: provider) {
            statusMessage = "Chave de \(provider.displayName) salva!"
        } else {
            statusMessage = "Erro ao salvar chave de \(provider.displayName)"
        }
    }

    private func removeAPIKey(_ provider: AIProvider) {
        if KeychainStore.shared.deleteAPIKey(for: provider) {
            apiKeys[provider] = ""
            statusMessage = "Chave de \(provider.displayName) removida"
        } else {
            statusMessage = "Erro ao remover chave de \(provider.displayName)"
        }
    }
}