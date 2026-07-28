# Animacoes completas de personagens - 2026-07-16

## Luffy Box: soco direto

- Personagem: ID `20044`.
- Origem: folha 3x2 gerada no Gemini a partir da arte do Luffy Box.
- Quadros ativos: `cliente/res/hud/animations/luffy_box/punch/frame_01.png` ate `frame_06.png`.
- Canvas de runtime: 768x640 RGBA.
- Altura visivel normalizada: 550 px.
- Corpo alinhado em X=270 e pes alinhados em Y=610.
- Importador: `tools/import_character_animation.py`.
- Original, contato e manifesto: `A:/Projetos/gacha-materiais/one_piece/personagens/animacoes/luffy_box_punch_2026-07-16`.

A sequencia reproduz `1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1`. O quinto quadro
coincide com o impacto em aproximadamente 0,7 segundo. Os seis quadros sao
pre-carregados quando a batalha abre para impedir travamento durante o soco.

O processamento removeu o fundo verde irregular e a estrela branca isolada do
sexto quadro. A animacao substitui apenas a arte cinematografica temporaria; o
card, retrato e corpo inteiro original do personagem continuam inalterados.

## Validacao

`python tools/validate_game.py` confirma a associacao exclusiva ao ID 20044,
todos os seis arquivos, a ordem do quadro de contato e a decodificacao RGBA.
Na primeira validacao deste fluxo havia 6 quadros de personagem. O resultado
consolidado do lote completo esta registrado no fim deste documento.

## Lote Luffy, Zoro e Nami

Treze folhas 3x2 geradas no Gemini foram verificadas visualmente, recortadas e
associadas exclusivamente aos IDs abaixo. Os originais, contatos e manifestos
ficam em `A:/Projetos/gacha-materiais/one_piece/personagens/animacoes`.

| ID | Skin | Animacao | Pasta de runtime |
|---:|---|---|---|
| 20067 | Luffy Parkour | chute giratorio | `animations/luffy_parkour/spinning_kick` |
| 20049 | Luffy Egghead | soco de propulsao, ataques comuns | `animations/luffy_egghead/propulsion_punch` |
| 20049 | Luffy Egghead | chute aereo, ultimate | `animations/luffy_egghead/kizaru_kick` |
| 20050 | Luffy Elbaf | soco do gigante | `animations/luffy_elbaf/giant_punch` |
| 20057 | Luffy Monge | golpe de palma aberta | `animations/luffy_monge/open_palm` |
| 20124 | Zoro Ano Novo | contra-ataque iai | `animations/zoro_ano_novo/iai_counter` |
| 20125 | Zoro Carnaval | corte carnavalesco | `animations/zoro_carnaval/carnival_slash` |
| 20126 | Zoro Cavaleiro Sombrio | execucao do cacador | `animations/zoro_cavaleiro_sombrio/hunter_execution` |
| 20128 | Zoro Natal | corte triplo | `animations/zoro_natal/triple_slash` |
| 20078 | Nami Alice | controle do Pais das Maravilhas | `animations/nami_alice/wonderland_control` |
| 20079 | Nami Bruxa | fortalecimento magico | `animations/nami_bruxa/witch_buff` |
| 20080 | Nami Cantora | eco musical | `animations/nami_cantora/echo_song` |
| 20081 | Nami Devil | contrato demoniaco | `animations/nami_devil/demonic_contract` |
| 20083 | Nami Halloween | confusao de morcegos | `animations/nami_halloween/bat_confusion` |
| 20085 | Nami Hora do Cha | suporte de cha | `animations/nami_hora_do_cha/tea_support` |
| 20088 | Nami Praia | saque de volei | `animations/nami_praia/volleyball` |
| 20089 | Nami Professora | magia academica | `animations/nami_professora/academic_spell` |
| 20090 | Nami Verao | magia climatica solar | `animations/nami_verao/solar_weather` |

O importador `tools/import_character_animations_batch.py` detecta chroma verde
ou magenta, elimina as divisorias e a marca do gerador, preserva componentes
separados como cartas, morcegos, bolas e magia, e aplica a mesma escala aos seis
quadros. Isso evita mudancas de tamanho e mantem saltos e poses horizontais.

Os quadros dedicados sao pre-carregados somente para as doze unidades presentes
na batalha. O catalogo inteiro nao e mais carregado indiscriminadamente ao abrir
`BattleScene`.

Personagens com sequencia dedicada tambem usam o primeiro quadro novo nos
rastros de velocidade. Antes dessa correcao, o Parkour carregava os seis quadros
corretos no corpo principal, mas seus tres rastros ainda exibiam o `fullbody`
estatico antigo e dominavam visualmente a cinematica.

### Pendente

Nami Magaa, ID `20087`, continua sem animacao completa. Nenhuma folha com a
armadura branca, azul e dourada da referencia foi encontrada em Downloads. A
folha do Luffy Elbaf foi gerada posteriormente e associada ao ID correto
`20050`.

## Auditoria de Downloads

A varredura de todas as imagens em `C:/Users/admin/Downloads` encontrou 44
arquivos grandes com chroma: 20 folhas 3x2 de personagem, 15 folhas de FX e 7
artes estaticas, alem de outros arquivos fora dessas categorias. As 19 folhas
3x2 unicas estao integradas; o arquivo restante e uma copia identica do Zoro
Ano Novo. Os FX e as artes estaticas ja estavam no runtime.

## Validacao atualizada

`python tools/validate_game.py` confirma 164 arquivos Lua, 310 personagens, 177
itens, 1084 visuais, 120 quadros de FX, 114 quadros de personagem e 23 grupos de
logica. O catalogo possui 18 skins com sequencia padrao e 19 movimentos completos
porque o Egghead alterna entre soco e chute conforme a acao. Uma execucao isolada
de `BattleScene` tambem carregou o catalogo sem erro e foi encerrada
automaticamente.

## Correcao do Luffy Parkour - 2026-07-17

Os seis quadros do ID `20067` ja desenham toda a rotacao do chute. O movimento
generico de Parkour ainda aplicava uma segunda rotacao de ate 185 graus ao
sprite completo, causando uma composicao visual quebrada.

Spritesheets dedicadas de Parkour agora recebem apenas o deslocamento em salto.
A rotacao programatica permanece somente no fallback usado por personagens sem
quadros exclusivos.
