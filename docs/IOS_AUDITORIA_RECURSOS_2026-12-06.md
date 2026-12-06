# Auditoria dos recursos enviados ao iPhone

Conferencia executada em 06/12/2026, sem abrir o jogo nem alterar arquivos no
aparelho. Revisao local auditada: c17c8651b5ed655fd83dacca539942dac8527cb1.

## Resultado

| Conferencia | Resultado |
| --- | --- |
| Conteudo real do ZIP versus SHA256 do manifesto | 4.217 arquivos corretos |
| Conteudo real do ZIP versus cliente/res atual | 4.217 arquivos identicos; zero ausentes, extras ou alterados |
| Catalogo GeneratedArtCatalog atual versus ZIP | 186 artes presentes com os hashes esperados |
| Pilotos ativos no PilotThemeConfig versus ZIP | 4 presentes |
| Manifesto importado no iPhone versus manifesto do ZIP | Identicos, incluindo todos os caminhos, tamanhos e hashes |
| Leitura direta das artes no iPhone | 190 PNGs completos conferidos por tamanho e SHA256; zero divergencias |
| Lua do primeiro IPA versus codigo atual | 343 scripts correspondentes |
| Lua do IPA local mais recente versus codigo atual | 343 scripts correspondentes |

Na comparacao Lua, somente finais de linha CRLF/LF foram normalizados.
Os PNGs foram comparados por SHA256 dos bytes originais, sem transformacao.
A entrada temporaria de diagnostico em Documents/src/main.lua foi lida e
confirmada como a instrumentacao do main.lua atual, sem alteracoes da interface.

O manifesto do ZIP registra a revisao de exportacao a4857579c744b8660eab41bc31ee228e2b2a059f.
A revisao e anterior aos ajustes nativos de iOS; o conteudo das artes e dos
scripts de interface continuou identico, conforme as comparacoes acima.

## Onde estao as artes novas

O jogo mantem os arquivos legados para fallback e usa aliases do PilotTheme
para carregar as artes novas em res/hud/generated_ui. Encontrar op_coin.png
antigo no pacote nao indica que a substituicao atual foi omitida.

| Componente atual | Arquivo conferido no ZIP e no iPhone |
| --- | --- |
| Moeda | hud/generated_ui/resource_coin_ddb0e74ce5fe.png |
| Mochila | hud/generated_ui/nav_backpack_c17ba7ce99c8.png |
| Loja | hud/generated_ui/nav_shop_9b23df69d24d.png |
| Moldura dos itens | hud/generated_ui/ui_card_item_392a0ff7d244.png |
| Ataque | hud/generated_ui/class_atk_777f60e4d6af.png |

PilotThemeConfig.enabled esta true. InventoryScene e ShopScene usam
ItemCardFrame, cuja arte e UI_CARD_ITEM. O runtime Windows aponta por juncoes
diretamente para cliente/res e cliente/src; nao ha uma copia divergente dessas
pastas no runtime.

## Evidencia e limite

Os relatorios detalhados locais estao em tmp/mobile-ios/resource-audit-current.json,
tmp/mobile-ios/ui-audit-current.json e tmp/mobile-ios/iphone-art-audit-current.json.
Nenhuma arte, chave ou identificador pessoal foi adicionado ao Git.

Essa auditoria confirma a correspondencia dos recursos e scripts entregues.
O executavel assinado do aparelho nao foi extraido e a renderizacao nao foi
validada. A causa da tela preta permanece sem confirmacao; nenhuma mudanca na
inicializacao foi aplicada durante esta auditoria.
