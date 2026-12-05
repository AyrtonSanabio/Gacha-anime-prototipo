# Refatoracao de arquitetura

Escopo autorizado: transacoes atomicas; factory/controlador da batalha; maquina
de estados; registro de comportamentos; estrategias de resultado por modo;
injecao de dependencias e repository; eventos estruturados do combate.

Ataque direto preservado. Sem abrir o jogo, alterar assets ou backend. Cada
tarefa recebe validacao publica, revisao do diff, commit e push em master.

## Entregas

- Transacoes: UnitOfWork restaura tabelas, aliases e referencias em recusa,
  excecao ou falha de persistencia; saves intermediarios ficam retidos. Nao
  executar I/O externo dentro dos callbacks. Testes incluem aninhamento.

- Factory: BattleSessionFactory monta atributos/equipes, aplica escala por modo
  e SP inicial sem conhecer cenas. Recebe modulos e relogio por construcao.

- Controlador/FSM: BattleTurnController controla ordem, rodadas, unidades usadas
  e transicoes explicitas. A cena consulta fases e apresenta; pausa e independente.

- Modos: seis estrategias explicitas no BattleModeRegistry, inclusive hooks de
  preparacao da Torre. Resultado atomico/estruturado; textos ficam no presenter.
  Servico recebe estrategias, relogio, RNG e servicos por construcao.

- Repository: schema persistente extraido; storage/relogio injetaveis, formato e
  caminho de save mantidos. Selecao/navegacao em state.session com ponte para
  consumidores antigos. state.save propaga falhas para a transacao.

- RNG: cada batalha recebe sua funcao random; criticos, defesas e kits consultam
  a porta da partida, sem trocar math.random global. Factory e simulate propagam
  a dependencia. Relogios dos modos/repository continuam injetaveis.

- Behaviors: 63 blocos de regras migrados para 43 modulos por personagem,
  registrados explicitamente. Inicializacao, defesa, pos-golpe, turno e reacoes
  preservam pontos/ordem do executor anterior. Hooks canonicos onPrepare,
  beforeIncoming, afterHit, onTurn e afterAction permitem adicionar personagens
  sem editar o executor. Fases numeradas preservam intercalacao com efeitos
  genericos legados; sinergias compartilhadas continuam no motor de regras.

  Prova adicional: `python tools/check_behavior_equivalence.py` compara 40
  partidas contra 349f9d2, cobrindo os IDs registrados. Eventos, atributos e
  estados finais identicos. Validacao publica: 72 grupos aprovados.

- Command/eventos: Combat.execute recebe referencias por equipe/slot. O motor
  produz domainEvents com deltas atomicos de vida, escudo, SP, estados, mortes,
  revives e autoria do dano indireto. Eventos contem dados, nunca unidades/nos
  vivos. Tela e BattleReport consomem o mesmo resultado; removida reconstrucao
  de dano na cena. Eventos representam deltas da acao, nao timestamps por frame.
- Revisao: conclusao de acao invalida e rejeitada antes de alterar a rodada. Limite padrao vem do BattleConfig. Teste integrado sem renderer percorre selecao direta, FSM, comandos e compara relatorio por eventos ao contrato anterior.

## Validacao e limites finais

- Todas as frentes autorizadas possuem implementacao integrada: UnitOfWork,
  factory/controlador, FSM, behaviors, estrategias, DI/repository e comandos/eventos.
- `python tools/validate_game.py`: 74 grupos aprovados, 300 Lua compilados,
  254 personagens e 2116 visuais verificados. Inclui boot de shared_state com
  save temporario isolado e validacao do contrato do caminho de persistencia.
- `python tools/check_behavior_equivalence.py`: 40 partidas equivalentes em
  eventos, atributos e estados finais, inclusive apos integrar domainEvents.
- Teste integrado sem renderer percorre ataque direto, FSM e comandos e compara
  as estatisticas do relatorio com o contrato anterior.
- Revisao dos modulos alterados e das integracoes e `git diff --check` aprovados.
- Nenhuma instancia do jogo foi aberta. Aparencia, toque e temporizacao no
  renderer nao foram validados em execucao nesta tarefa.
- O registro migra 63 blocos/43 personagens e preserva fases legadas ordenadas.
  Regras genericas e sinergias compartilhadas continuam no executor; migracoes
  futuras devem preservar os testes de comportamento e os hooks publicados.
- Transacoes cobrem o estado em tabelas e a persistencia pelo commit. Nao devem
  conter chamadas externas com efeitos irreversiveis nos callbacks.

## Commits das tarefas

- `3086e4a` fix(estado): garante rollback atomico nas transacoes
- `bf1fe0a` refactor(combate): extrai factory de preparacao da partida
- `4ab3961` refactor(combate): controla turnos com maquina de estados explicita
- `25e2da7` refactor(modos): separa estrategias de resultado e apresentacao
- `4a49d50` refactor(estado): separa repository persistente e estado de sessao
- `349f9d2` refactor(combate): injeta RNG por partida sem estado global
- `e51496c` refactor(personagens): registra comportamentos por personagem
- `b69dd2d` refactor(combate): publica comandos e eventos para tela e relatorio
- `7bb5dd2` test(arquitetura): verifica fluxo direto e equivalencia dos relatorios

- `96e1848` docs: contratos e provas consolidados.
- Conferencia final do diff completo removeu uma linha vazia excedente no schema, sem alterar suas chaves.
