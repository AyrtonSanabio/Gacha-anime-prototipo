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
