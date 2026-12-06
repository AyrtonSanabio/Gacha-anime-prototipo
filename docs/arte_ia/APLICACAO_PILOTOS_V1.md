# Aplicação dos pilotos no cliente

Os seis PNGs fornecidos pelo usuário foram inspecionados integralmente. Painel,
moeda, mochila e cenário recebem cópias idênticas em `cliente/res/hud/pilotos_v1`.
A prancha é referência de estilo, e a coleção é referência de composição; essas
duas imagens não viram uma tela achatada ou um atlas recortado.

O manifesto [PILOTOS_IMPORTADOS_V1.json](PILOTOS_IMPORTADOS_V1.json) registra origem,
medidas, alfa e SHA256 de cada entrada. A prancha permanece em 1672 x 941; os
demais arquivos correspondem às medidas dos prompts. A transparência foi
conferida no painel, na moeda e na mochila. Nenhum pixel foi reprocessado.

As margens externas transparentes são compensadas por retângulos de textura na
engine. O painel usa a sobrecarga Cocos 3.5 `file, rect, capInsets`, com escala
uniforme dos cantos e centro redimensionável. Isso permite testar o painel
horizontal em áreas maiores sem esticar seus cantos.

## Importação local e reversão

Os PNGs seguem a convenção do repositório e ficam no acervo/local de runtime,
fora do versionamento de código. Para restaurar a importação em outra cópia com
o pacote de arte disponível:

```powershell
python tools/import_pilot_ui.py --source A:\Projetos\gacha-materiais\PACOTE_UI_IA_2026-12-05_V1\outputs\00_pilotos
```

Desativar `enabled` em `app/ui/PilotThemeConfig.lua` restaura o tema anterior sem
editar save, apagar PNGs ou alterar os arquivos originais. Onde os novos assets
não estiverem disponíveis, o adaptador mantém os assets anteriores.

## Estado de revisão

Aplicação para avaliação no jogo, autorizada pelo usuário. O aceite artístico
dos novos componentes continua com o usuário. Não iniciar o lote seguinte ou
marcar todas as referências como aprovadas automaticamente.

## Aplicação realizada

- Main: cenário do piloto, moeda e mochila com recorte de textura para tamanho
  aparente consistente. Os desenhos mantêm suas cores; a mochila não recebe a
  multiplicação dourada dos ícones legados.
- Painéis grandes compartilhados: uso da arte do piloto com nine-slice;
  superfícies pequenas ou com preenchimento especial mantêm o caminho anterior.
- Coleção: fundo novo, grade 4x2 com retratos, detalhe ampliado, filtros e cards
  com o painel piloto. A imagem de conceito orientou a composição, sem ser
  instalada como fundo com personagens e controles já pintados.
- O corpo inteiro continua no detalhe. Personagens obtidos ficam coloridos;
  bloqueio, raridade, atributos e contagens continuam vindo dos dados do jogo.

## Verificação

`python tools/validate_game.py`: 344 arquivos Lua compilados, integridade dos
assets e 84 grupos aprovados. O teste do tema cobre escala visível de ícones,
cantos, tamanho de destino e retorno aos assets legados quando indisponível.

Uma única instância foi aberta diretamente em RosterScene, conforme solicitado.
A captura real em `_test_output/pilotos_v1/RosterScene.png` foi inspecionada:
1136 x 640, cenário e componentes renderizados, sem falha de carregamento. A
primeira captura pegou a inicialização branca; foi descartada após a mesma
janela terminar de carregar, sem reiniciar o jogo. A instância ficou aberta
para o usuário. A Main recebeu as quatro integrações pertinentes no código;
sua avaliação visual pelo usuário pode ser feita voltando pela própria janela.

O aceite artístico continua pendente da avaliação do usuário. As molduras
específicas dos próximos lotes não foram geradas; os cards usam o painel piloto
adaptado na engine. Nenhum outro lote de geração foi iniciado.
