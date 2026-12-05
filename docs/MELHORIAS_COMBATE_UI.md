# Melhorias de combate, interface e manutencao

Escopo autorizado em 2026-12-05: prioridades 1, 2, 7 e 8 da revisao.
Cada minitarefa recebe validacao, commit e push proprios em master.

## Entregas

1. Regra testavel para guardar a ultimate, preservando IA e efeitos dos kits.
2. Selecao explicita da acao, cancelamento e confirmacao antes de executar.
3. Previa honesta da habilidade, alvos validos e consulta dos estados/duracoes.
4. Tema compartilhado para botoes, tipografia, espacamento e estados visuais.
5. Aplicacao do tema aos controles comuns e ao fluxo do combate.
6. Extracao do resultado da batalha e da selecao para modulos dedicados.
7. Separacao incremental dos ganchos de kits, preservando APIs e comportamento.
8. Revisao final dos fluxos, documentacao e verificacao de regressao.

## Criterios

- Guardar a ultimate nao consome SP nem a acao antes da confirmacao.
- Cancelar ou trocar atacante/alvo nao gasta turno nem recurso.
- Previa nao executa simulacao, RNG ou mutacoes de estado. Efeitos condicionais
  nao devem ser apresentados como dano garantido.
- IA, autoplay de teste, custos especiais e reacoes continuam funcionando.
- Manter o estilo manga aprovado, o palco e os assets existentes.
- Validacao publica: `python tools/validate_game.py`, sem `--runtime`.
- Conferencia manual, quando necessaria: uma instancia e uma cena por vez,
  com save isolado e processo encerrado ao terminar; sem bateria do simulador.
- Backend e contrato do caminho de save permanecem intactos.

## Registro

- Planejamento: regras, arquitetura, Git e modulos atuais conferidos.
- Regra de guardar ultimate: consulta pura `Combat.playerActions`; IA preservada.
  Contrato cobre SP, carga, uso posterior, silencio, ataque forcado e unidade morta.
- Escolha e confirmacao: `BattleSelection` concentra validacao e cancelamento;
  `BattleChoicePanel` mostra opcoes e exige confirmacao inclusive para suporte.
  Nenhum gasto acontece na selecao. Autoplay e ensaio de coreografia preservados.
- Previa: nome/descricao da habilidade, recursos e alvo antes da confirmacao.
  Consulta rolavel de ambas as equipes, habilidades, passivas e estados com prazo
  e consequencias dos controles. Consulta pausa o fluxo; fechar restaura a pausa.
  Nao calcula dano prometido nem chama RNG; teste de pureza incluido.

- Tema: tokens de espacamento/tipografia/contraste e componente ActionButton
  compartilhado, preservando a fachada ui.actionButton e assets explicitamente pedidos.
  Estados primario, secundario, pressionado, perigo e desabilitado.
- Pedido adicional: nao abrir mais o jogo na tela do usuario. Instancia isolada
  encerrada; daqui em diante somente validacoes sem interface nesta sessao.

- Controles comuns migrados: confirmacoes globais, rodape e relatorio de batalha
  usam o mesmo botao, area clicavel inteira e altura de 44px. Desistir tem estado
  de perigo; textos longos dos modais indicam a rolagem.
- Regressao de controles: ativar/desativar restaura cores corretas e bloqueia o clique; contrato da UI testado com adaptador da engine sem janela.

- Menus de personagens: Formacao, acoes do Crew e evolucao de nivel/estrela
  usam os mesmos botoes e tipografia. Geometria das telas preservada para nao
  sobrepor controles compactos; novos botoes amplos mantem 44px por padrao.

- Resultado extraido para BattleResultService: recompensas por modo, estatisticas
  e commit fora da tela. Protecao contra aplicacao duplicada. Recompensas da
  batalha rapida movidas para BattleConfig sem alterar os valores.

- Kits, etapa 1: custos, regeneracao, transformacoes e expiracao extraidos
  integralmente para CharacterTurnHooks. API CharacterKits.tickUnit preservada,
  inclusive o callback de dano indireto que credita o causador no relatorio.

- Kits, etapa 2: reacoes de equipe e ordem de queda extraidas integralmente
  para CharacterTeamReactions, mantendo a ordem de chamadas do executor.

- Fluxo de escolha extraido para BattleChoiceController, sem dependencia da
  engine. A cena apenas conecta realces, callbacks e execucao do plano validado.

- Alvos e restricoes: previa consulta a politica real dos kits, informa alvos
  impostos e confusao sem consumir RNG. Nao pede escolher um alvo que sera
  ignorado por provocacao/redirecionamento. Estados comuns exibem intensidade,
  atributo e escudo alem da duracao.

- Revisao: consulta individual e consulta das equipes agora compartilham
  BattleInspection. Ambas pausam o fluxo, impedem modais duplicados e retomam
  uma unica vez; pausa manual e preservada. Testes sem janela incluidos.

## Verificacao do primeiro lote e limites

- Prioridades 1, 2, 7 e 8 implementadas em etapas pequenas.
- `python tools/validate_game.py`: 61 grupos aprovados, 237 Lua compilados,
  254 personagens e 2116 visuais verificados. Sem `--runtime`.
- Contratos novos: guardar SP/carga, cancelar/confirmar, alvos impostos e
  confusao sem RNG, previa somente leitura, manual/autoplay/suporte,
  estados de botoes e contraste, resultado unico, ganchos dos kits e pausa.
- Corpos extraidos de CharacterTurnHooks e CharacterTeamReactions comparados
  com a revisao inicial: regras identicas, exceto nomes/parametros de integracao.
- `git diff --check` aprovado. Revisao dos modulos novos e das integracoes feita.
- Uma unica instancia com save isolado foi usada antes do pedido de parar.
  Escolha de atacante/acao, realces de alvos e previa de confirmacao observados.
  A instancia foi encerrada assim que solicitado; nao houve novas aberturas.
- A aparencia final do tema e das telas migradas nao foi validada visualmente.
  As verificacoes posteriores usam logica, sintaxe, contratos e adaptador da UI
  sem janela. Isso nao equivale a um teste completo do renderer ou das animacoes.
- Capturas locais e logs estao em `_test_output/improvements_20261205` e `tmp`;
  nao fazem parte do pacote versionado.
- O estilo de manga, assets e contratos de save existentes foram preservados.
  Nenhum backend novo foi introduzido.

## Commits das minitarefas

- `4bd9fb8` docs: divide melhorias de combate e interface em minitarefas
- `4c663ab` feat(combate): permite guardar ultimate sem consumir SP
- `fb7d0f9` feat(combate): adiciona escolha de acao com confirmacao e cancelamento
- `8acc5b4` feat(combate): exibe previa e consulta de habilidades e estados
- `78c728f` refactor(ui): centraliza tema e botoes com estados e contraste
- `aeef25b` style(ui): padroniza confirmacoes e controles de combate
- `11aaedd` fix(ui): restaura estado visual ao reativar botoes
- `a2ea261` style(personagens): unifica controles de formacao e evolucao
- `0cb0d99` refactor(combate): extrai resultado e protege recompensas duplicadas
- `e58d834` refactor(kits): separa ciclo de turno e expiracao dos personagens
- `fbcf757` refactor(kits): isola reacoes de equipe e ordem de queda
- `da8e534` refactor(combate): extrai controlador de escolha com testes sem janela
- `1d1dfb3` fix(combate): informa alvos impostos e consulta confusao sem sorteio
- `029bad5` fix(combate): preserva pausa em todas as consultas de personagens

## Continuacao autorizada

Manter prioridades 1, 2, 7 e 8, commits/pushes por minitarefa e nenhuma abertura
do jogo na tela do usuario.

- Estados no retrato: todos os efeitos contam para os avisos e a polaridade;
  controles e negativos tem prioridade nos quatro chips. Excedentes mostram +N.
  Contrato cobre atordoamento/silencio depois de cinco reforcos, limites e pureza.

- Estados, extracao: BattleStatusRenderer concentra marcas, chips, polaridade
  e avisos. Icones e contagem ficam no modelo puro; BattleScene apenas delega.
  Contratos de arquitetura acompanham a nova fronteira.
- Modais de acao: geometria compartilhada e testada para titulo, texto rolavel e botoes sem sobreposicao; titulos longos quebram linha dentro do painel. Tamanhos logicos de 320x240 a 1136x640 cobertos sem janela.
- Previa: controles, exaustao e custos de vida aparecem antes da descricao. Contrato/Embrulho compartilham coeficientes com a execucao via BattleConfig; consultas nao gastam vida. Estados booleanos nao imprimem true/false e prazos longos aparecem como persistentes sujeitos ao kit.

### Verificacao da continuacao

- `python tools/validate_game.py`: 65 grupos aprovados, 240 Lua compilados,
  254 personagens, 177 itens e 2116 visuais verificados.
- Nenhuma instancia do jogo foi iniciada nesta continuacao. Testes de layout
  verificam geometria logica; a aparencia no renderer continua sem nova inspecao.
- Modelo de estados cobre prioridade de controles, todos os negativos,
  excedentes, icones e contagem; a bateria de batalhas usa a funcao real.
- Geometria de titulo/corpo/botoes coberta em cinco tamanhos, com zero a duas
  acoes; textos longos sao rolaveis e o titulo fica delimitado.
- Previa cobre booleanos, persistencia, custos de vida e avisos de bloqueio,
  inclusive a ordem em que atordoamento/possessao impedem a cobranca de efeitos.
- Leitura dos modulos modificados e integracoes revisada; diff sem erros.
- BattleScene passou de 1824 para 1684 linhas nesta continuacao, com a
  apresentacao dos estados concentrada no renderer e no modelo puro.

### Commits da continuacao

- `76deaec` fix(combate): prioriza controles e sinaliza estados excedentes
- `a4f5e22` refactor(combate): extrai apresentacao dos estados e usa contrato real
- `bbb0da6` style(combate): delimita titulos e separa areas dos modais
- `bb8eed1` feat(combate): explica restricoes e custos antes de confirmar

## Correcao solicitada pelo usuario: ataque direto

Pedido posterior substitui o fluxo de confirmacao descrito no historico acima.
Removidos os popups de escolha, descricao e confirmacao ao atacar. Tocar no
personagem escolhe a acao automaticamente (ultimate/carregado/basico); tocar no
alvo executa imediatamente. Suporte executa no toque do personagem. Consultas
continuam disponiveis apenas quando pedidas explicitamente. Validacao sem abrir
o jogo; contrato cobre ataque direto, suporte, autoplay, pausa e cancelamento.

Toques no campo fora da selecao de ataque voltam ao aviso breve original, sem
abrir modal ou pausar a batalha. O botao Inspecionar continua sendo uma consulta
explicita. O fluxo de ataque nao chama showPanel nem depende de BattlePreview.
