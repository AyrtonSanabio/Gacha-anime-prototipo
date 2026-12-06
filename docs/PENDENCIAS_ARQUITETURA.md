# Conclusao das pendencias de arquitetura

Escopo autorizado: transacoes nos fluxos financeiros, tratamento de falha de
save, behaviors restantes, encerramento unico de batalha, eventos por efeito,
separacao da apresentacao e dos hooks de teste da cena.

Preservar ataque direto, assets, numeros e caminho do save. Nenhuma abertura do
jogo na tela do usuario. Validacao visual permanece pendente por essa restricao.
Cada tarefa recebe testes, revisao, commit e push proprios.

## Registro

- Falhas: StateService.tryTransaction distingue recusa, falha de save e excecao;
  rollback e feito antes de devolver o erro a interface. Belly Market utiliza
  essa fronteira e nao confirma oferta quando a gravacao falha.

- PlayerEconomyService aplica custo/premio/save atomicamente em compra, caixa
  misteriosa, refresh, recrutamento multiplo, equipamento, nivel, pedra e estrela.
  As quatro telas so atualizam visual/som/revelacao depois de sucesso persistido.

### Persistencia das operacoes restantes
Inventario, desmontagem, eventos, chefe, torre, exploracao, recompensas e resets diarios usam uma fronteira compativel com os retornos legados. Saves internos viram um unico commit; chamadas com deferSave continuam sob controle da transacao externa. Consultas sem mudanca nao gravam. Recusa de regra e falha de disco desfazem o grafo. As nove telas de minijogos conferem o resultado antes de anunciar recompensa e liberam os controles em falhas.

### Conclusao unica da Arena
O botao Voltar confirma a retirada e chama o mesmo resultado de derrota usado no combate. Tentativa, rank, recompensa, estatisticas e relatorio passam por BattleResultService. Falha de save deixa a conclusao repetivel; a FSM so termina apos gravar. O resultado bem-sucedido fica em cache para impedir cobranca duplicada.

### Migracao dos comportamentos restantes
Mais 47 regras de dano, armadura, barreiras, cura, preparacao e reacao foram transferidas para estrategias por personagem. Sinergias e regras pequenas consultam traits dos comportamentos; o runtime e os quatro modulos centrais nao comparam mais IDs numericos de personagem. A regra de fileira tambem pertence ao comportamento. As fases ordenadas preservam a intercalacao com efeitos genericos. O comparador contra a revisao anterior inclui agora CharacterDamageRules, alem de kits e hooks.

### Eventos por efeito
As 66 escritas de HP do motor e dos comportamentos passam por BattleHealth. Cada perda e recuperacao efetiva registra origem, alvo, ordem e valores antes/depois. Dano seguido de cura, morte seguida de reanimacao e redirecionamento preservam os efeitos intermediarios. Passivas usam o dono como autor; DoTs e golpes declaram a origem. O relatorio soma esses efeitos e usa o delta final somente para o HP restante. O diario e fechado mesmo em excecoes e nao armazena referencias vivas nos eventos.

### Apresentacao e hooks de teste
BattleActionRenderer recebe os cards e portas de apresentacao para executar coreografia, contatos e impacto. BattleFeedbackModel gera textos sem Cocos. BattleTestHarness concentra ambiente, sequencia e trace opt-in, com relogio/logger injetaveis. BattleScene caiu de 1574 para 1188 linhas. O renderer tem regressao headless para multiplos contatos que devem aplicar o impacto uma unica vez. A selecao continua por toque direto no personagem e no alvo.

## Verificacao visual
Pendente: jogar e conferir a apresentacao real no simulador. Nenhum teste desta rodada abre o jogo. Os resultados automatizados cobrem logica, integracao por portas, contratos de codigo e integridade dos assets; nao constituem aprovacao visual.

### Revisao final: formacao
As operacoes externas de colocar, retirar e trocar slots tambem delimitam a transacao, incluindo selectedIds. O save interno nao encerra a fronteira antes da alteracao dos slots. A tela mantem a selecao e informa o erro em falhas. Modelos puros sem callback de persistencia preservam o uso em fixtures sem I/O.

Na quebra de ovos, o commit tambem precede o som de premio e a alteracao visual permanente do ovo. Em falha, o ovo pode ser escolhido novamente sem gastar tentativa.

## Resultado tecnico
- python tools/validate_game.py: 342 arquivos Lua, integridade de assets e 83 grupos aprovados.
- python tools/check_behavior_equivalence.py: 40 duelos equivalentes apos a migracao dos behaviors.
- python tools/check_behavior_equivalence.py --gameplay-only: 40 duelos com estado e gameplay equivalentes apos mudar os eventos; a nova representacao de domainEvents e omitida nessa comparacao.
- Revisao local dos fluxos alterados e git diff --check sem erros.
- Jogo/simulador nao abertos. A verificacao visual continua pendente.
