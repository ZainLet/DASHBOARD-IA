# AI Usage Widget & Dashboard (macOS)

Aplicativo nativo para macOS voltado ao acompanhamento de limites e uso de provedores de IA (**Claude/Anthropic**, **Codex/OpenAI**, **Gemini/Google**, **Muse** e **Groq**).

## O que há no repositório

O projeto possui duas implementações complementares:

### 1. App SwiftUI + WidgetKit (`AIUsageWidgetApp/` + `AIUsageWidgetExtension/`)
- **Dashboard e Configurações (`Views/`):** acompanhamento visual por provedor, configuração de chaves de API e limites manuais (`ManualLimitsStore`).
- **Armazenamento seguro:** chaves de API salvas no Keychain do macOS (`KeychainStore`) e compartilhadas via App Group (`group.com.zainlet.aiusagewidget`).
- **Providers e polling automático:** consulta periódica a cada 15 minutos (`AIUsageStore`, `UsageService`), integrando endpoints de uso (`AnthropicUsageProvider`, `OpenAIUsageProvider`, `GoogleUsageProvider`, `MuseUsageProvider`) e providers locais (`ClaudeLocalProvider`, `CodexLocalProvider`, `GeminiLocalProvider`, `MuseLocalProvider`).
- **Widget para macOS:** extensão WidgetKit (`AIUsageWidget.swift`, `AIUsageWidgetTimelineProvider.swift`) para Notification Center e Mesa.
- Consulte [SETUP.md](SETUP.md) para o passo a passo de configuração dos targets e entitlements no Xcode.

### 2. App AppKit sem Xcode (`AIUsageApp/`)
- Versão standalone em AppKit (`AIUsageApp/Contents/Resources/main.swift` + `Info.plist`) criada para rodar localmente sem depender de projeto Xcode ou conta Apple Developer.
- Inclui suporte a Keychain (`com.zainlet.aiusage.apikeys`), monitoramento via API e limites manuais.

## Requisitos

- macOS Sonoma (14) ou posterior para widgets na Mesa (Notification Center compatível com WidgetKit).
- Xcode para compilar e assinar o app com extensão WidgetKit (`AIUsageWidgetApp`).
