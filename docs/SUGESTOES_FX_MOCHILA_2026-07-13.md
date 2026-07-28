# Sugestoes de FX para itens da Mochila

## Ordem recomendada

1. **Item selecionado - pulso de borda**
   - Halo fino na cor da raridade, oscilando entre 35% e 85% de opacidade.
   - Ciclo de 1,4 s com `EaseSineInOut`, sem alterar o tamanho do card.
   - Somente um item por vez.

2. **Item novo - brilho diagonal**
   - Faixa estreita branca atravessa o item da esquerda inferior para direita superior.
   - Uma passagem de 0,55 s a cada 4 s; interrompe depois que o item e aberto.
   - Badge `NOVO` continua estatico para nao depender apenas da animacao.

3. **Raridade alta - particulas contidas**
   - S/SS: 2 a 4 pontos de luz lentos dentro da moldura, sem escapar para cards vizinhos.
   - Abaixo de S: nenhuma particula continua; apenas cor da borda.
   - Nunca animar mais de quatro cards raros visiveis ao mesmo tempo.

4. **Consumivel disponivel - respiracao do icone**
   - Escala do icone entre 1,00 e 1,035 em 1,2 s; a moldura permanece fixa.
   - Usar apenas quando o item pode ser consumido naquela tela.

5. **Uso do item - feedback curto**
   - Flash creme de 100 ms, pequena onda circular de 280 ms e contador `xN` atualizando com salto de 4 px.
   - Som curto diferente por categoria: comida, pedra, XP e artefato.

6. **Sem estoque ou bloqueado**
   - Dessaturacao para 45%, opacidade em 60% e cadeado estatico.
   - Nada pulsando: ausencia de movimento comunica indisponibilidade.

## Regras visuais

- Nao animar todos os itens simultaneamente.
- Nao deslocar nem redimensionar o card; animacoes ficam no icone ou em uma camada interna recortada.
- O pulso nao deve passar de 3,5% de escala no icone e 85% de opacidade no halo.
- Prioridade simultanea: selecionado > novo > raridade > utilizavel.
- Respeitar a cor de raridade, mantendo branco/creme e preto como base da interface.
- Reavaliar em captura `960 x 640`: nenhum brilho pode invadir o texto, contador ou card adjacente.

## Primeira implementacao sugerida

Comecar apenas com pulso no item selecionado, brilho de item novo e feedback curto ao usar. Esses tres efeitos cobrem selecao, descoberta e confirmacao sem poluir o grid.
