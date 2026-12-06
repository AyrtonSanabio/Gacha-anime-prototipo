# Molduras de itens: mochila e lojas

Decisao do usuario em 06/12/2026: manter as ilustracoes dos itens e substituir
as molduras que as envolvem. Gerar novamente os 177 itens opcionais nao e
requisito desta integracao.

## Aplicado

- Componente `ui/ItemCardFrame.lua`, medidas em `ItemCardFrameStyle.lua` e arte
  `UI_CARD_ITEM` ja revisada. A ilustracao e criada pela tela com o arquivo
  original; o componente desenha somente a moldura e organiza suas areas.
- Mochila: grade 4x5 e hitboxes preservadas. Quantidade no selo inferior,
  selecao amarela com cantos cortados e animacao dentro da janela da moldura.
  A escala base e restaurada ao selecionar, evitando crescimento acumulado.
- Loja/MERCADO: grade 5x2, nome, raridade, moeda e preco preservados. O nome
  fica acima da faixa inferior e o preco ocupa o selo branco. Estoque,
  descontos, concessao do item e callback de compra nao foram alterados.
- Belly Market: mesma familia de moldura nas ofertas, com o total de moedas
  no selo inferior. As imagens `offer.icon`, tints, animacoes e botoes de
  compra continuam sendo os originais.
- Sem a arte local ou com o tema desativado, as telas usam a moldura anterior.

Ilustracoes, catalogo de itens, precos, inventario, persistencia e backend nao
foram modificados. Nenhum PNG foi gerado ou alterado nesta tarefa.

## Validacao

`python tools/validate_game.py`: 348 arquivos Lua compilados, assets verificados
e 87 grupos de testes aprovados. O contrato de molduras verifica os tamanhos
de grade, a separacao entre imagem/nome/numeros, contagens longas e fallback.
`git diff --check` passou. Cada minitarefa foi commitada e enviada ao remoto.

Nao foi aberto o simulador. A composicao final nas tres telas ainda precisa de
conferencia visual em uma execucao solicitada pelo usuario.

## Consulta sobre celular

Foram localizados `frameworks/runtime-src/proj.android` e
`frameworks/runtime-src/proj.ios_mac`. A existencia desses projetos antigos nao
comprova compilacao com SDKs atuais. Nenhum APK ou pacote iOS foi produzido.
O caminho fixo de save do Windows foi preservado.
