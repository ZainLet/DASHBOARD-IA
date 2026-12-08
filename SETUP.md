# Como abrir e rodar no Xcode

## 1. Criar o projeto

1. Abra o Xcode.
2. Escolha **File → New → Project**.
3. Selecione **macOS → App**, clique em **Next**.
4. Configure:
   - **Product Name:** `AI Usage Widget`
   - **Team:** sua conta Apple Developer (ou `None` para testes locais)
   - **Organization Identifier:** `com.zainlet`
   - **Interface:** SwiftUI
   - **Language:** Swift
   - **Use Core Data:** desmarcado
   - **Include Tests:** opcional
5. Salve na pasta `AI Usage Widget`.

## 2. Adicionar a extensão de Widget

1. No Xcode, selecione o projeto (navegador esquerdo).
2. Clique no botão **+** (Target) → **Widget Extension**.
3. Configure:
   - **Product Name:** `AI Usage Widget Extension`
   - **Bundle Identifier:** `com.zainlet.aiusagewidget.AIUsageWidgetExtension`
   - **Include Configuration App Intent:** desmarcado
4. Clique em **Finish** e depois **Activate**.

## 3. Adicionar os arquivos Swift

Arraste todas as pastas (`AIUsageWidgetApp/`, `AIUsageWidgetExtension/`) para o projeto no Xcode e adicione os arquivos aos respectivos targets:
- `AIUsageWidgetApp/` → target do app principal
- `AIUsageWidgetExtension/` → target da extensão de widget

## 4. Configurar App Group e Entitlements

1. Selecione o projeto → **Signing & Capabilities**.
2. Adicione **App Groups** ao app principal e à extensão.
3. Crie o grupo: `group.com.zainlet.aiusagewidget` (use o mesmo em ambos).
4. Adicione os arquivos `.entitlements` aos respectivos targets:
   - `AIUsageWidgetApp/AIUsageWidgetApp.entitlements` → app principal
   - `AIUsageWidgetExtension/AIUsageWidgetExtension.entitlements` → extensão

## 5. Configurar o Keychain

O app armazena chaves de API no Keychain do macOS. Isso requer que o app seja assinado (mesmo que localmente).

## 6. Compilar e rodar

1. Selecione o scheme **AI Usage Widget**.
2. Pressione **Cmd + R** para rodar.
3. Nas **Configurações**, adicione suas chaves de API para Claude, Codex, Gemini e/ou Muse.
4. Configure os limites manuais (tokens por período) se desejar.
5. Para testar o widget: abra o **Notification Center** → **Edit Widgets** → adicione "Uso de IA".

## Observações

- O widget atualiza a cada 15 minutos via polling automático.
- Os endpoints de uso da Anthropic e OpenAI são consultados diretamente via API.
- Google e Muse não expõem quota restante nativamente; usam limite manual.
- Para distribuir, você precisará assinar o app com sua conta Apple Developer.