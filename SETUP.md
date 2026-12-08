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
5. Salve na pasta `AI Usage Widget` (a que já existe).

## 2. Adicionar a extensão de Widget

1. No Xcode, selecione o projeto (navegador esquerdo).
2. Clique no botão **+** (Target) → **Widget Extension**.
3. Configure:
   - **Product Name:** `AI Usage Widget Extension`
   - **Bundle Identifier:** `com.zainlet.aiusagewidget.AIUsageWidgetExtension`
   - **Include Configuration App Intent:** desmarcado
4. Clique em **Finish** e depois **Activate**.

## 3. Copiar os arquivos Swift

1. No navegador de arquivos do Xcode, clique com o botão direito na pasta do app principal e escolha **Add Files to "AI Usage Widget"**.
2. Selecione os arquivos em `AIUsageWidgetApp/` e adicione-os ao target do app.
3. Faça o mesmo para os arquivos em `AIUsageWidgetExtension/`, mas adicione-os ao target da extensão.

## 4. Configurar o App Group (compartilhamento de dados)

1. Selecione o projeto → **Signing & Capabilities**.
2. Adicione **App Groups** ao app principal e à extensão.
3. Use o mesmo grupo nas duas, por exemplo: `group.com.zainlet.aiusagewidget`.

## 5. Implementar as APIs reais

Atualmente o widget usa dados vazios. Para mostrar uso real:

- Crie um serviço `AIUsageProvider` que consulte as APIs de cada provedor.
- Use o Keychain para guardar chaves de API.
- Compartilhe os dados via App Group (`UserDefaults(suiteName:)`).

## 6. Compilar e rodar

1. Selecione o scheme **AI Usage Widget**.
2. Pressione **Cmd + R** para rodar.
3. Para testar o widget: abra o **Notification Center** (canto superior direito) → **Edit Widgets** → adicione "Uso de IA".

## Observações

- O widget precisa de um build real para aparecer no Notification Center.
- Sem chaves de API reais, o widget mostrará "Sem dados ainda".
- Para testar em macOS real, é necessário assinar o app com sua conta Apple Developer.
