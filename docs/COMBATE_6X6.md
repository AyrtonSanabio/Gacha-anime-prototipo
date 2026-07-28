# Contrato do combate 6x6

## Equipes e turnos

- Cada lado usa exatamente 6 personagens: 3 na frente e 3 atras.
- A batalha so inicia quando os 6 slots do jogador contem personagens
  possuidos; o jogo nunca completa vagas com personagens nao selecionados.
- A fila intercala oportunidades do jogador e turnos inimigos.
- Em cada oportunidade, o jogador escolhe qual personagem vivo ainda nao agiu
  naquela rodada e depois escolhe um alvo permitido; a IA continua controlando
  o time inimigo.
- Enquanto houver alguem vivo na frente, ataques comuns priorizam essa linha.
- Assassinos podem buscar o alvo mais fragil na retaguarda.

## Acoes dos personagens

Cada personagem possui somente:

- ataque basico;
- ataque basico carregado, disparado automaticamente ao completar 100 de carga;
- ultimate, disparada automaticamente com SP cheio;
- passiva.

Dois ataques basicos completam a carga. A habilidade ativa normal nao faz parte
do contrato de combate; `normalSkillId` permanece apenas para compatibilidade
com os catalogos e importadores antigos.

## Dano e IA

- Dano fisico usa `defPhysical`.
- Dano magico usa `defMagical`.
- Cura e escudo escolhem o aliado com menor percentual de vida.
- Buff ofensivo escolhe o aliado vivo com maior ATK.
- Ultimate tem prioridade sobre ataque carregado; silencio impede ultimate.
- O jogador escolhe o atacante e o alvo. A acao continua automatica pelas
  regras de carga e SP; a selecao de alvo respeita classe e linha de frente.
- Chefes seguem as mesmas formulas e regras de habilidades dos personagens
  comuns. Sua dificuldade vem de atributos maiores, principalmente vida e dano,
  e nao de tetos, imunidades ou excecoes especiais.
- Campanha e Arena montam os inimigos pelos atributos proprios de cada
  personagem e pelo poder-alvo do modo. Evoluir o jogador nao fortalece o
  inimigo automaticamente.
- A Arena usa esta mesma BattleScene manual; rank, tentativa e premio so sao
  alterados quando a batalha termina.

## Chefe

- O chefe muda para a fase 2 com 60% de vida e para a fase 3 com 30%.
- As fases fortalecem ATK, critico e SP do proprio chefe.
- Nao existem invocacoes de aliados nem golpe anunciado.
- Os cinco companheiros do chefe fazem parte da equipe inicial.

O perfil de balanceamento fica em `cliente/src/app/logic/BattleConfig.lua`.
A regressao automatica usa o chefe final de dificuldade 1.65 e exige uma taxa
de vitoria jogavel, sem tornar o resultado automatico.

## HUD

- Mostra HP numerico, SP, carga e passiva em cada carta.
- Estados exibem sigla e duracao restante.
- O chefe exibe a fase atual.
- A tela inclui fila dos proximos turnos, historico e detalhes por toque.
- Na vez do jogador, os personagens disponiveis recebem uma borda dourada e o
  combate aguarda o toque antes de continuar.
- Ultimate pronta troca a borda do personagem para vermelho. Depois da escolha
  do atacante, os inimigos que podem ser atacados recebem borda laranja.
