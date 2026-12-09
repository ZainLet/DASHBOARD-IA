import Cocoa
import Foundation
import Security

// MARK: - Modelos

enum AIProvider: String, CaseIterable {
    case gemini = "gemini"
    case groq = "groq"

    var displayName: String {
        switch self {
        case .gemini: return "Gemini (Google)"
        case .groq: return "Groq"
        }
    }

    var accentColor: NSColor {
        switch self {
        case .gemini: return NSColor.systemBlue
        case .groq: return NSColor(red: 0.2, green: 0.7, blue: 0.4, alpha: 1)
        }
    }
}

enum UsageSource: String {
    case api
    case manual
}

struct AIUsage {
    let provider: AIProvider
    var used: Int
    var limit: Int
    var unit: String
    var updatedAt: Date
    var source: UsageSource

    var fraction: Double {
        guard limit > 0 else { return 0 }
        return min(Double(used) / Double(limit), 1.0)
    }

    var remaining: Int {
        max(limit - used, 0)
    }
}

// MARK: - Keychain

final class KeychainStore {
    static let shared = KeychainStore()
    private let service = "com.zainlet.aiusage.apikeys"

    private init() {}

    func setAPIKey(_ key: String, for provider: AIProvider) -> Bool {
        guard let data = key.data(using: .utf8) else { return false }
        _ = delete(for: provider)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.rawValue,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked
        ]
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    func apiKey(for provider: AIProvider) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else { return nil }
        return value
    }

    func delete(for provider: AIProvider) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.rawValue
        ]
        return SecItemDelete(query as CFDictionary) == errSecSuccess
    }

    func configuredProviders() -> [AIProvider] {
        AIProvider.allCases.filter { apiKey(for: $0) != nil }
    }
}

// MARK: - Limites manuais

final class ManualLimitsStore {
    static let shared = ManualLimitsStore()
    private let defaults = UserDefaults.standard
    private let prefix = "manual_limit_"

    private init() {}

    func limit(for provider: AIProvider) -> Int? {
        let key = prefix + provider.rawValue
        let value = defaults.integer(forKey: key)
        return value > 0 ? value : nil
    }

    func setLimit(_ limit: Int, for provider: AIProvider) {
        defaults.set(limit, forKey: prefix + provider.rawValue)
    }

    func removeLimit(for provider: AIProvider) {
        defaults.removeObject(forKey: prefix + provider.rawValue)
    }
}

// MARK: - Provedores de uso

struct APIUsageProvider {
    let provider: AIProvider

    func fetchUsage(apiKey: String) async throws -> Int {
        switch provider {
        case .gemini:
            return try await fetchGeminiUsage(key: apiKey)
        case .groq:
            return try await fetchGroqUsage(key: apiKey)
        }
    }

    private func fetchGeminiUsage(key: String) async throws -> Int {
        throw URLError(.unknown)
    }

    private func fetchGroqUsage(key: String) async throws -> Int {
        guard let url = URL(string: "https://api.groq.com/openai/v1/models") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.unknown)
        }
        if http.statusCode == 401 || http.statusCode == 403 {
            throw URLError(.userAuthenticationRequired)
        }
        return 0
    }
}

// MARK: - Barra de progresso customizada

final class ProgressBarView: NSView {
    var progress: Double = 0 {
        didSet { needsDisplay = true }
    }
    var progressColor: NSColor = .systemGreen {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        let bgPath = NSBezierPath(roundedRect: bounds, xRadius: 4, yRadius: 4)
        NSColor.gray.withAlphaComponent(0.2).setFill()
        bgPath.fill()

        if progress > 0 {
            let fillWidth = bounds.width * CGFloat(progress)
            let fillRect = NSRect(x: 0, y: 0, width: fillWidth, height: bounds.height)
            let fillPath = NSBezierPath(roundedRect: fillRect, xRadius: 4, yRadius: 4)
            progressColor.setFill()
            fillPath.fill()
        }
    }
}

// MARK: - Serviço principal

class UsageService: ObservableObject {
    static let shared = UsageService()

    @Published var entries: [AIUsage] = []
    @Published var errors: [String] = []
    @Published var isChecking = false

    init() {
        loadEntries()
    }

    func loadEntries() {
        entries = []
        for provider in AIProvider.allCases {
            let limit = ManualLimitsStore.shared.limit(for: provider) ?? 0
            entries.append(AIUsage(
                provider: provider,
                used: 0,
                limit: limit,
                unit: provider == .groq ? "cents" : "tokens",
                updatedAt: Date(),
                source: limit > 0 ? .manual : .api
            ))
        }
    }

    func refresh() async {
        await MainActor.run {
            isChecking = true
            errors = []
        }

        for provider in AIProvider.allCases {
            guard let apiKey = KeychainStore.shared.apiKey(for: provider) else {
                await MainActor.run {
                    errors.append("\(provider.displayName): chave não configurada")
                }
                continue
            }

            do {
                let used = try await APIUsageProvider(provider: provider).fetchUsage(apiKey: apiKey)
                let limit = ManualLimitsStore.shared.limit(for: provider) ?? 0

                await MainActor.run {
                    if let idx = entries.firstIndex(where: { $0.provider == provider }) {
                        entries[idx] = AIUsage(
                            provider: provider,
                            used: used,
                            limit: limit,
                            unit: provider == .groq ? "cents" : "tokens",
                            updatedAt: Date(),
                            source: .api
                        )
                    }
                }
            } catch {
                await MainActor.run {
                    errors.append("\(provider.displayName): \(error.localizedDescription)")
                    if let idx = entries.firstIndex(where: { $0.provider == provider }) {
                        let limit = ManualLimitsStore.shared.limit(for: provider) ?? 0
                        if limit > 0 {
                            entries[idx] = AIUsage(
                                provider: provider,
                                used: entries[idx].used,
                                limit: limit,
                                unit: entries[idx].unit,
                                updatedAt: entries[idx].updatedAt,
                                source: .manual
                            )
                        }
                    }
                }
            }
        }

        await MainActor.run {
            isChecking = false
        }
    }
}

// MARK: - Card de uso

final class UsageCardView: NSView {
    var entry: AIUsage {
        didSet { updateUI() }
    }

    private let providerLabel: NSTextField
    private let progressBar: ProgressBarView
    private let percentLabel: NSTextField
    private let usageLabel: NSTextField
    private let sourceLabel: NSTextField
    private let statusIcon: NSImageView

    init(entry: AIUsage) {
        self.entry = entry
        providerLabel = NSTextField(labelWithString: entry.provider.displayName)
        progressBar = ProgressBarView()
        percentLabel = NSTextField(labelWithString: "")
        usageLabel = NSTextField(labelWithString: "")
        sourceLabel = NSTextField(labelWithString: "")
        statusIcon = NSImageView()
        super.init(frame: .zero)
        setupUI()
        updateUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        layer?.cornerRadius = 10
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.gray.withAlphaComponent(0.3).cgColor

        providerLabel.font = .boldSystemFont(ofSize: 14)
        providerLabel.textColor = .labelColor

        statusIcon.translatesAutoresizingMaskIntoConstraints = false
        statusIcon.widthAnchor.constraint(equalToConstant: 16).isActive = true
        statusIcon.heightAnchor.constraint(equalToConstant: 16).isActive = true

        let headerStack = NSStackView()
        headerStack.orientation = .horizontal
        headerStack.spacing = 8
        headerStack.translatesAutoresizingMaskIntoConstraints = false
        headerStack.addArrangedSubview(providerLabel)
        headerStack.addArrangedSubview(NSView())
        headerStack.addArrangedSubview(statusIcon)

        progressBar.translatesAutoresizingMaskIntoConstraints = false
        progressBar.heightAnchor.constraint(equalToConstant: 8).isActive = true

        percentLabel.font = .systemFont(ofSize: 12)
        percentLabel.textColor = .secondaryLabelColor

        usageLabel.font = .systemFont(ofSize: 12)
        usageLabel.textColor = .secondaryLabelColor

        sourceLabel.font = .systemFont(ofSize: 10)
        sourceLabel.textColor = .systemOrange

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(headerStack)
        stack.addArrangedSubview(progressBar)
        stack.addArrangedSubview(percentLabel)
        stack.addArrangedSubview(usageLabel)
        stack.addArrangedSubview(sourceLabel)

        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])
    }

    func updateUI() {
        providerLabel.stringValue = entry.provider.displayName

        if entry.limit > 0 {
            progressBar.progress = entry.fraction
            let color: NSColor
            if entry.fraction > 0.9 { color = .systemRed }
            else if entry.fraction > 0.7 { color = .systemOrange }
            else { color = .systemGreen }
            progressBar.progressColor = color

            percentLabel.stringValue = "\(Int(entry.fraction * 100))%"
            percentLabel.textColor = .systemGreen
        } else {
            progressBar.progress = 0
            progressBar.progressColor = .systemGreen
            percentLabel.stringValue = "Sem limite configurado"
            percentLabel.textColor = .secondaryLabelColor
        }

        usageLabel.stringValue = "\(format(entry.used)) / \(format(entry.limit)) \(entry.unit)"

        if entry.source == .api {
            sourceLabel.stringValue = "Dados via API"
            sourceLabel.textColor = .systemGreen
            statusIcon.image = NSImage(systemSymbolName: "checkmark.circle.fill", accessibilityDescription: nil)
            statusIcon.contentTintColor = .systemGreen
        } else {
            sourceLabel.stringValue = "Limite configurado manualmente"
            sourceLabel.textColor = .systemOrange
            statusIcon.image = NSImage(systemSymbolName: "pencil.circle", accessibilityDescription: nil)
            statusIcon.contentTintColor = .systemOrange
        }
    }

    private func format(_ n: Int) -> String {
        if n >= 1_000_000 { return "\(n / 1_000_000)M" }
        if n >= 1_000 { return "\(n / 1_000)k" }
        return "\(n)"
    }
}

// MARK: - Janela principal

final class MainWindowController: NSWindowController {
    private let service = UsageService.shared
    private var scrollView: NSScrollView!
    private var stackView: NSStackView!
    private var cards: [AIProvider: UsageCardView] = [:]
    private var errorBox: NSBox!
    private var errorLabel: NSTextField!
    private var refreshButton: NSButton!
    private var settingsButton: NSButton!
    private var statusLabel: NSTextField!

    convenience init() {
        self.init(window: NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 500),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        ))
        window?.title = "AI Usage"
        window?.center()
    }

    override func windowDidLoad() {
        super.windowDidLoad()
        setupUI()
    }

    private func setupUI() {
        guard let window = window else { return }

        let content = NSView()
        content.translatesAutoresizingMaskIntoConstraints = false
        window.contentView = content

        let titleLabel = NSTextField(labelWithString: "Uso de API")
        titleLabel.font = .boldSystemFont(ofSize: 24)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        scrollView = NSScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder

        let contentView = NSView()
        contentView.translatesAutoresizingMaskIntoConstraints = false

        stackView = NSStackView()
        stackView.orientation = .vertical
        stackView.spacing = 12
        stackView.alignment = .leading
        stackView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            stackView.topAnchor.constraint(equalTo: contentView.topAnchor),
            stackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            stackView.widthAnchor.constraint(equalTo: contentView.widthAnchor),
        ])

        scrollView.documentView = contentView

        errorBox = NSBox()
        errorBox.boxType = .custom
        errorBox.borderWidth = 1
        errorBox.cornerRadius = 6
        errorBox.fillColor = NSColor.systemOrange.withAlphaComponent(0.1)
        errorBox.borderColor = NSColor.systemOrange.withAlphaComponent(0.5)
        errorBox.translatesAutoresizingMaskIntoConstraints = false

        errorLabel = NSTextField(labelWithString: "")
        errorLabel.font = .systemFont(ofSize: 11)
        errorLabel.textColor = .systemOrange
        errorLabel.translatesAutoresizingMaskIntoConstraints = false

        errorBox.addSubview(errorLabel)
        NSLayoutConstraint.activate([
            errorLabel.leadingAnchor.constraint(equalTo: errorBox.leadingAnchor, constant: 8),
            errorLabel.trailingAnchor.constraint(equalTo: errorBox.trailingAnchor, constant: -8),
            errorLabel.topAnchor.constraint(equalTo: errorBox.topAnchor, constant: 6),
            errorLabel.bottomAnchor.constraint(equalTo: errorBox.bottomAnchor, constant: -6),
        ])

        let buttonStack = NSStackView()
        buttonStack.orientation = .horizontal
        buttonStack.spacing = 12
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        refreshButton = NSButton(title: "Atualizar", target: self, action: #selector(refreshTapped))
        refreshButton.bezelStyle = .rounded

        settingsButton = NSButton(title: "Configurações", target: self, action: #selector(settingsTapped))
        settingsButton.bezelStyle = .rounded

        buttonStack.addArrangedSubview(refreshButton)
        buttonStack.addArrangedSubview(settingsButton)
        buttonStack.addArrangedSubview(NSView())

        statusLabel = NSTextField(labelWithString: "")
        statusLabel.font = .systemFont(ofSize: 11)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        buttonStack.addArrangedSubview(statusLabel)

        let mainStack = NSStackView()
        mainStack.orientation = .vertical
        mainStack.spacing = 16
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.addArrangedSubview(titleLabel)
        mainStack.addArrangedSubview(scrollView)
        mainStack.addArrangedSubview(errorBox)
        mainStack.addArrangedSubview(buttonStack)

        content.addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 24),
            mainStack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -24),
            mainStack.topAnchor.constraint(equalTo: content.topAnchor, constant: 24),
            mainStack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -24),

            scrollView.heightAnchor.constraint(greaterThanOrEqualToConstant: 200),
            errorBox.heightAnchor.constraint(greaterThanOrEqualToConstant: 40),
        ])

        rebuildCards()
    }

    private func rebuildCards() {
        for view in stackView.arrangedSubviews {
            if view is UsageCardView {
                stackView.removeArrangedSubview(view)
                view.removeFromSuperview()
            }
        }
        cards.removeAll()

        for provider in AIProvider.allCases {
            let entry = service.entries.first { $0.provider == provider } ??
                AIUsage(provider: provider, used: 0, limit: 0, unit: "tokens", updatedAt: Date(), source: .api)
            let card = UsageCardView(entry: entry)
            stackView.addArrangedSubview(card)
            cards[provider] = card
        }

        updateErrorBox()
    }

    private func updateErrorBox() {
        if service.errors.isEmpty {
            errorBox.isHidden = true
        } else {
            errorBox.isHidden = false
            errorLabel.stringValue = service.errors.joined(separator: "\n")
        }
    }

    @objc private func refreshTapped() {
        Task {
            await service.refresh()
            rebuildCards()
            updateErrorBox()
        }
    }

    @objc private func settingsTapped() {
        let settings = SettingsWindowController()
        settings.showWindow(nil)
    }
}

// MARK: - Janela de configurações

final class SettingsWindowController: NSWindowController {
    private let keychain = KeychainStore.shared
    private let limits = ManualLimitsStore.shared
    private var keyFields: [AIProvider: NSTextField] = [:]
    private var limitFields: [AIProvider: NSTextField] = [:]
    private var saveButtons: [AIProvider: NSButton] = [:]
    private var statusLabel: NSTextField!

    override init(window: NSWindow?) {
        super.init(window: window)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    convenience init() {
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 480),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.title = "Configurações"
        self.init(window: win)
        setupUI()
    }

    private func setupUI() {
        guard let window = window else { return }

        let content = NSView()
        content.translatesAutoresizingMaskIntoConstraints = false
        window.contentView = content

        let scroll = NSScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.spacing = 16
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false

        let title = NSTextField(labelWithString: "Chaves de API")
        title.font = .boldSystemFont(ofSize: 18)
        stack.addArrangedSubview(title)

        for provider in AIProvider.allCases {
            stack.addArrangedSubview(makeProviderRow(for: provider))
        }

        let limitTitle = NSTextField(labelWithString: "Limites manuais (tokens por período)")
        limitTitle.font = .boldSystemFont(ofSize: 16)
        stack.addArrangedSubview(limitTitle)

        let limitNote = NSTextField(labelWithString: "Configure o limite esperado para cada provedor.")
        limitNote.font = .systemFont(ofSize: 11)
        limitNote.textColor = .secondaryLabelColor
        stack.addArrangedSubview(limitNote)

        for provider in AIProvider.allCases {
            stack.addArrangedSubview(makeLimitRow(for: provider))
        }

        statusLabel = NSTextField(labelWithString: "")
        statusLabel.font = .systemFont(ofSize: 11)
        statusLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(statusLabel)

        scroll.documentView = stack
        content.addSubview(scroll)

        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: content.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: content.bottomAnchor),

            stack.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: scroll.contentView.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
            stack.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor, constant: -40),
        ])
    }

    private func makeProviderRow(for provider: AIProvider) -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        let header = NSStackView()
        header.orientation = .horizontal
        header.spacing = 8

        let nameLabel = NSTextField(labelWithString: provider.displayName)
        nameLabel.font = .boldSystemFont(ofSize: 13)

        let statusIcon = NSImageView()
        statusIcon.translatesAutoresizingMaskIntoConstraints = false
        statusIcon.widthAnchor.constraint(equalToConstant: 14).isActive = true
        statusIcon.heightAnchor.constraint(equalToConstant: 14).isActive = true

        if keychain.apiKey(for: provider) != nil {
            statusIcon.image = NSImage(systemSymbolName: "checkmark.circle.fill", accessibilityDescription: nil)
            statusIcon.contentTintColor = .systemGreen
        } else {
            statusIcon.image = NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: nil)
            statusIcon.contentTintColor = .systemRed
        }

        header.addArrangedSubview(nameLabel)
        header.addArrangedSubview(NSView())
        header.addArrangedSubview(statusIcon)

        let field = NSTextField()
        field.placeholderString = "API Key"
        field.isEditable = true
        field.isBordered = true
        field.translatesAutoresizingMaskIntoConstraints = false
        if let existingKey = keychain.apiKey(for: provider) {
            field.stringValue = existingKey
        }
        keyFields[provider] = field

        field.target = self
        field.action = #selector(keyFieldChanged(_:))
        field.tag = provider.hashValue

        let saveBtn = NSButton(title: "Salvar", target: self, action: #selector(saveKey(_:)))
        saveBtn.bezelStyle = .rounded
        saveBtn.tag = provider.hashValue
        saveBtn.isEnabled = false
        saveButtons[provider] = saveBtn

        let removeBtn = NSButton(title: "Remover", target: self, action: #selector(removeKey(_:)))
        removeBtn.bezelStyle = .rounded
        removeBtn.tag = provider.hashValue
        removeBtn.isEnabled = keychain.apiKey(for: provider) != nil
        removeBtn.contentTintColor = .systemRed

        let buttonStack = NSStackView()
        buttonStack.orientation = .horizontal
        buttonStack.spacing = 6
        buttonStack.addArrangedSubview(saveBtn)
        buttonStack.addArrangedSubview(removeBtn)

        stack.addArrangedSubview(header)
        stack.addArrangedSubview(field)
        stack.addArrangedSubview(buttonStack)

        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            stack.topAnchor.constraint(equalTo: container.topAnchor),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            field.heightAnchor.constraint(equalToConstant: 24),
        ])

        return container
    }

    private func makeLimitRow(for provider: AIProvider) -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        let nameLabel = NSTextField(labelWithString: provider.displayName)
        nameLabel.font = .systemFont(ofSize: 13)
        nameLabel.widthAnchor.constraint(equalToConstant: 140).isActive = true

        let field = NSTextField()
        field.placeholderString = "Limite"
        field.isEditable = true
        field.isBordered = true
        field.translatesAutoresizingMaskIntoConstraints = false
        field.widthAnchor.constraint(equalToConstant: 120).isActive = true
        if let limit = limits.limit(for: provider) {
            field.stringValue = String(limit)
        }
        limitFields[provider] = field

        stack.addArrangedSubview(nameLabel)
        stack.addArrangedSubview(field)
        stack.addArrangedSubview(NSView())

        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            stack.topAnchor.constraint(equalTo: container.topAnchor),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])

        return container
    }

    @objc private func keyFieldChanged(_ sender: NSTextField) {
        for provider in AIProvider.allCases {
            if sender.tag == provider.hashValue {
                saveButtons[provider]?.isEnabled = !sender.stringValue.isEmpty
                return
            }
        }
    }

    @objc private func saveKey(_ sender: NSButton) {
        for provider in AIProvider.allCases {
            if sender.tag == provider.hashValue {
                let key = keyFields[provider]!.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
                if key.isEmpty {
                    statusLabel.stringValue = "Chave não pode ficar vazia"
                    return
                }
                if keychain.setAPIKey(key, for: provider) {
                    statusLabel.stringValue = "Chave de \(provider.displayName) salva!"
                } else {
                    statusLabel.stringValue = "Erro ao salvar chave de \(provider.displayName)"
                }
                return
            }
        }
    }

    @objc private func removeKey(_ sender: NSButton) {
        for provider in AIProvider.allCases {
            if sender.tag == provider.hashValue {
                if keychain.delete(for: provider) {
                    keyFields[provider]?.stringValue = ""
                    statusLabel.stringValue = "Chave de \(provider.displayName) removida"
                    saveButtons[provider]?.isEnabled = false
                } else {
                    statusLabel.stringValue = "Erro ao remover chave de \(provider.displayName)"
                }
                return
            }
        }
    }
}

// MARK: - App Delegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    var mainWindow: MainWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        mainWindow = MainWindowController()
        mainWindow?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}

// MARK: - Entry point

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.finishLaunching()
app.run()
