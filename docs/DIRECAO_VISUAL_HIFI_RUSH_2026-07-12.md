# Direcao visual baseada nos menus de Hi-Fi RUSH

Data: 2026-07-12

## Escopo

O projeto e pessoal e de estudo. A referencia de Hi-Fi RUSH sera combinada
com referencias de outros jogos; ela nao substitui a identidade multi-anime.
Neste passe foram aplicadas somente as cores. Formas, molduras e animacoes
descritas abaixo ficam para uma etapa futura.

Nenhuma imagem ou asset de Hi-Fi RUSH foi incorporado ao jogo. As screenshots
publicas foram usadas temporariamente apenas para amostragem de cor.

## Fontes visuais analisadas

- Main Menu:
  https://interfaceingame.com/screenshots/hi-fi-rush-main-menu/
- Pause Menu:
  https://interfaceingame.com/screenshots/hi-fi-rush-in-game/
- Skill Store:
  https://interfaceingame.com/screenshots/hi-fi-rush-skill-store-3/

## Paleta original amostrada

As cores abaixo sao os agrupamentos dominantes recorrentes em recortes planos
das tres screenshots 1920x1080. Nao sao uma paleta inventada por aproximacao.

| Token | HEX | RGB | Uso no prototipo |
|---|---:|---:|---|
| Vermelho | `#D43937` | `212, 57, 55` | alerta, urgencia, painel de destaque |
| Amarelo | `#FFD000` | `255, 208, 0` | selecao, titulo, acao primaria |
| Preto | `#000000` | `0, 0, 0` | contorno, fundo forte, trilho |
| Branco | `#FFFFFF` | `255, 255, 255` | painel neutro e texto inverso |
| Grafite | `#333234` | `51, 50, 52` | texto sobre branco, painel secundario |
| Azul-ardosia | `#496282` | `73, 98, 130` | area secundaria e contraste frio |

O vermelho apareceu de forma recorrente como `#D43937`; o amarelo selecionado
como `#FFD000`/`#FFD100`. Foi adotado `#FFD000` como token unico.

## Aplicado agora

- `app/ui.lua` e a fonte unica dos tokens `HIFI_*`.
- Paineis neutros passaram do creme aproximado para branco original.
- Bordas usam preto puro e texto sobre branco usa grafite.
- Titulos e selecoes usam amarelo original.
- Alertas principais usam vermelho original.
- Recruit recebeu azul-ardosia/vermelho nas duas metades, preto no trilho e
  amarelo na barra de pity.
- Crew, Mochila e Missoes usam os mesmos tokens de selecao e painel.
- Cores semanticas de vida, raridade, sucesso e erro foram preservadas quando
  necessarias para leitura de estado.

## Futuro documentado, nao implementado neste passe

### Geometria

- Botoes principais trapezoidais ou com cantos cortados.
- Paineis grandes com inclinacao; texto e numeros permanecem horizontais.
- Sombras pretas deslocadas entre 5 e 8 px.
- Contorno externo preto forte e linha interna fina de acento.
- Personagem ou ilustracao pode ultrapassar a moldura apenas em banners e
  destaques, nunca em grids densos.

### Textura

- Reticula/halftone discreta em grandes areas de cor.
- Raios, riscos e recortes graficos apenas em selecao ou transicao.
- Nao aplicar textura atras de textos pequenos.

### Movimento

- Selecao: deslocamento curto de 4 a 6 px e escala de 1.03 a 1.05.
- Pulso ritmico apenas em acao primaria, notificacao ou barra especial.
- Evitar que todos os elementos animem ao mesmo tempo.

### Aplicacao por tela

- HUD Main: manter icones monocromaticos; usar base preta e amarelo somente no
  destino ativo ou com recompensa.
- Recruit: futuramente substituir a moldura roxa ornamental por cards de
  contorno preto, amarelo/vermelho e faixas por anime.
- Crew: selecao amarela, cards brancos, texto grafite e status semantico.
- Adventure/Arena: paineis de opcao inclinados, com arte escapando apenas no
  destaque principal.
- Market: banner vermelho/amarelo, oferta em branco e acao primaria amarela.

## Regra de consistencia

Uma tela deve ter no maximo uma cor de acao dominante. Vermelho e amarelo nao
devem disputar a mesma acao; amarelo indica selecao/continuar, vermelho indica
alerta, evento agressivo ou informacao de alta prioridade.
