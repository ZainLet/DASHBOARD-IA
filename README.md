# AI Usage Widget (macOS)

Projeto inicial de um app nativo macOS + WidgetKit para reunir limites e uso de Claude, Codex, Gemini e Muse.

## Status atual

Este diretório contém apenas o esqueleto inicial. Nenhuma integração com os provedores foi implementada, então o widget ainda não pode exibir dados reais. A disponibilidade de dados depende das APIs e do tipo de assinatura de cada serviço.

## Próximos passos

1. Definir os serviços exatos e os tipos de conta (por exemplo, assinatura ou API).
2. Confirmar quais limites cada provedor expõe oficialmente.
3. Criar o projeto Xcode com app macOS e extensão WidgetKit, incluindo App Group.
4. Implementar e validar cada integração com credenciais guardadas no Keychain.

## Requisitos

- macOS Sonoma ou posterior para colocar widgets na mesa; o Notification Center é suportado em versões compatíveis com WidgetKit.
- Xcode para compilar e assinar o app.
