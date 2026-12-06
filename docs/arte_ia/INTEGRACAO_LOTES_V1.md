# Integracao incremental das artes externas

Pasta observada: `A:/Projetos/gacha-materiais/PACOTE_UI_IA_2026-12-05_V1/outputs`.
O pedido autoriza integrar os PNGs conforme chegam. A revisao tecnica nao
substitui a avaliacao artistica do usuario.

## Estado em 05/12/2026

- Pilotos: cenario, painel, moeda e mochila aplicados; prancha e colecao usadas
  somente como referencias. Registro anterior em `APLICACAO_PILOTOS_V1.md`.
- Componentes: 42 imagens inspecionadas integralmente. 38 importadas. Botoes
  primarios, secundarios e de perigo usam os estados normal, pressionado,
  selecionado e desabilitado. Paineis primarios usam a nova familia.
- Quatro estados de TAB aguardam correcao: o estado normal tem uma mancha/vazio
  no centro, e o pressionado tambem compromete a area do texto. A familia foi
  retida para evitar estados visuais inconsistentes.
- Navegacao: 38 icones inspecionados integralmente e importados. Os aliases de
  Crew, mochila, recrutamento, loja, herois, missoes, combate, arena, aventura,
  amigos, ranking, correio, perfil, configuracoes, chat e guilda estao mapeados
  para os pontos que passam por `PilotTheme`/`ui.icon`. Os icones de campanha,
  equipamento, formacao e galeria ficam disponiveis para composicoes dedicadas.
- Outros componentes importados aguardam encaixe por tela. Importacao nao
  significa aplicacao automatica: rodape com seis espacos e resultado com cinco
  espacos, por exemplo, exigem composicao que respeite o conteudo dinamico.
- Barra superior compartilhada e modal de confirmacao usam seus paineis
  dedicados. O botao de voltar usa o novo simbolo com a mesma area clicavel
  e callback. Eventos, mercado e login diario usam os novos icones na home.
- Colecao: moldura de retrato aplicada sobre a imagem recortada, com fundo
  branco separado. Nome e estrelas ocupam as faixas inferiores da moldura.
  Estrelas geradas preservam a cor; unidades bloqueadas continuam esmaecidas.
  Letra de raridade, selecao e equipe continuam sendo dados desenhados pelo jogo.
- Classes: Tank, Suporte e Assassino usam os novos simbolos no adaptador e nos
  filtros da Colecao, preservando suas cores. Moeda usa o lote de recursos, com
  o piloto como fallback. SP, defesa magica e esquiva aguardam pontos proprios
  de exibicao. Vida (`CLASS_HP`) aguarda correcao: ha um buraco/mancha dentro do
  coracao, e essa versao nao foi importada.

## Importacao e fallback

`tools/import_generated_ui.py` considera apenas arquivos estaveis, PNGs inteiros
e registros `REVISAO_*.json` com SHA256 identico ao arquivo visto. Novos arquivos
sem revisao permanecem fora do catalogo. A copia e byte a byte, sem alteracao do
original. Dimensoes, transparencia e origem ficam registradas.

`ARQUIVOS_IMPORTADOS.json` e o inventario cumulativo atual; o antigo
`COMPONENTES_IMPORTADOS_01.json` preserva a fotografia da primeira importacao.
Os arquivos do jogo ficam em `cliente/res/hud/generated_ui` (acervo local
ignorado pelo Git). Catalogo, revisoes e codigo ficam versionados.

Recortes retiram so as margens transparentes na exibicao. Estados de um mesmo
botao compartilham o retangulo para nao saltarem ao pressionar. O tamanho
clicavel permanece no wrapper do botao. Icones preservam o tamanho de referencia
dos arquivos anteriores. Desativar `PilotThemeConfig.enabled` ou faltar uma
imagem restaura o fallback anterior.

O processo aberto carrega os modulos na inicializacao. Alteracoes posteriores
entram na proxima abertura; nao ha recarga automatica nem abertura repetitiva
de janelas. Em 05/12, uma captura da instancia solicitada foi conferida em
`_test_output/componentes_01/RosterScene.png` (1136x640), antes dos novos aliases
de navegacao. A validacao de logica nao equivale a aceite visual de todas as telas.

A pedido do usuario, a unica instancia foi atualizada apos as integracoes e
permaneceu aberta na Colecao. A captura atual
`_test_output/componentes_01/RosterScene_atual.png` (1136x640) foi conferida: barra
superior, voltar, molduras, nomes, estrelas e filtros aparecem sem erro de Lua.
Os demais menus ainda exigem conferencia visual individual; nao foi aberta uma
bateria de cenas. Neste ponto, 84 arquivos dos lotes estao importados e cinco
retidos por defeitos visuais (quatro TAB e CLASS_HP). Arquivos que chegaram depois
da revisao continuam aguardando inspecao e nao entram automaticamente.

## Continuacao dos lotes

Ataque e Skill receberam os simbolos de classe revisados. Diamante, stamina,
comida e presente passaram a usar o lote de recursos nos pontos atendidos pelo
adaptador. Precisao, critico, velocidade e demais recursos foram importados para
encaixe dedicado. A arte generica de fragmento nao substitui a identidade dos
fragmentos de cada personagem. Os tamanhos de referencia seguem as medidas dos
arquivos anteriores, e a economia nao foi alterada.

O primeiro bloco de 21 estados foi conectado aos chips e marcas de combate.
Os emblemas cabem em 22x22 nos chips e 34x34 nas marcas, sem esticar a imagem.
Contadores mantem o valor/duracao e ganham fundo escuro sobre as novas artes.
As siglas das marcas ficam abaixo do emblema. Prioridade, avisos de controle e
calculo dos efeitos continuam nos componentes existentes. Sem arte disponivel,
permanece o icone/chip anterior; o buff de defesa conserva seu escudo especifico.

Um segundo bloco de 20 estados ampliou dano, cura, protecao e esquiva. A
validacao completa passou com 346 arquivos Lua e 86 grupos de testes. Os quatro
simbolos de familia de habilidade aparecem como pequenos identificadores nos
cabecalhos da ficha do personagem. As ilustracoes especificas de cada habilidade
e a acao de inspecionar permanecem presentes.

Estados seguintes sao incorporados ao mesmo adaptador apos revisao individual.
`STATUS_GUARDIANFORTRESS` foi retido por mascara ruidosa acima das torres. O
marcador de alvo e o trilho da barra de sorte tambem usam seus componentes
dedicados. O preenchimento e a regra de garantia continuam dinamicos.

Para os lotes seguintes, o importador aceita RGB/sem alfa somente quando o
prompt nao pede transparencia, preservando o canvas inteiro dos fundos e
banners. Icones continuam exigindo alfa. Arquivos recentes ou sem IEND completo
nao entram no catalogo. A copia usa o conteudo cujo hash foi revisado, gravacao
atomica e recuperacao de copia local danificada. Quatro testes Python verificam
formato opaco, alfa obrigatorio, dimensoes e PNG incompleto.

O lote 02 terminou com os 150 PNGs inspecionados, 148 importados e dois retidos
(vida e fortaleza). Somados aos componentes, sao 186 arquivos importados e seis
retidos. Ataque, defesa fisica, defesa magica e critico tambem aparecem nas
linhas de atributos da ficha, ao lado dos nomes e valores originais. HP continua
identificado por texto enquanto sua arte aguarda correcao.
