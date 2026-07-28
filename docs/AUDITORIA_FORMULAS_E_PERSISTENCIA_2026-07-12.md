# Auditoria de formulas e persistencia - 2026-07-12

## Fontes locais consultadas

- `A:/Projetos/gacha-engenharia-reversa/SESSAO_COMPLETA_ENGENHARIA_REVERSA.md`
- `A:/Projetos/gacha-engenharia-reversa/RELATORIO_FINAL.md`
- `A:/Projetos/gacha-engenharia-reversa/decrypted/assets/src/client/battle/report/FightUtil.lua`
- `A:/Projetos/gacha-engenharia-reversa/decrypted/assets/src/client/battle/FightModule.lua`
- `cliente/src/app/logic/DamageFormula.lua`
- `cliente/src/app/logic/CharacterData.lua`

## Confirmado na fonte estudada

1. A formula-mae usa poder de ataque P1, poder de defesa P2, quebra de defesa,
   dois blocos de bonus/reducao, fator aleatorio global, critico e bloqueio.
2. O fator aleatorio de dano usa a faixa global `frF1..frF2`, documentada como
   tipicamente 0,95 a 1,05.
3. Queimadura percentual tem teto de `ataque_do_lancador * 0.4`.
4. Scaling trial tem a forma `ceil(A * poder^B + C)`, com coeficientes externos.
5. Scaling avancado usa a forma polinomial documentada e piso `max(poder, 200)`.
6. A formacao de combate tem seis posicoes por lado.
7. `totalRound=10` e o default de instancia; a UI original aceita ate 30 como
   limite de seguranca/apresentacao.
8. A mini-skill original nao trata critico nem bloqueio.

## Adaptacoes deliberadas do prototipo

- O jogo estudado usa um ciclo principal de tres tipos. O prototipo usa cinco
  classes em pentagono, com +25% na vantagem e -20% na desvantagem.
- O critico exibido usa os tiers de `Economy.rollCritical`; ele nao e uma copia
  direta dos coeficientes `frB/frC` da formula original.
- Skills, SP, combo e magnitudes dos 13 efeitos em `Effects.lua` sao design do
  prototipo. A lista de categorias veio da referencia, os numeros nao.
- World Boss, Torre, Campanha, eventos, custos e recompensas sao calibracao
  local. Nao devem ser citados como economia extraida.

## Coeficientes ainda placeholders

- `DamageFormula.defaultConfig`: `coefA..coefE` e `floorMin`.
- `CharacterData.TRIAL_SCALING` e `PURIFICATION_SCALING`.
- Curva base de XP `100 + nivel^2 * 8`; apenas o fator final 0,7 tem referencia.
- Curvas de equipamento, World Boss, Torre e recompensas de campanha/eventos.

Enquanto as tabelas externas nao forem extraidas, manter os comentarios de
placeholder e validar por simulacao. Nao substituir por numeros supostamente
"reais" sem apontar arquivo e campo de origem.

## Correcoes aplicadas nesta auditoria

- Critico maior nao pode reduzir o multiplicador final.
- Ataque manual, magia e cura agora consomem uma rodada e recebem resposta do
  inimigo; cura tem intervalo de tres rodadas.
- Stun de uma rodada bloqueia uma acao antes de expirar.
- Silencio de uma rodada converte skill/ultimate em ataque basico.
- Queimadura carrega o ataque da fonte e respeita o teto confirmado de 40%.
- Filtro de classe da Recruit nunca entrega outra classe e nao cobra quando o
  anime nao possui candidatos.
- World Boss e Torre creditam progresso e recompensa na mesma transacao salva.
- Save tem escrita temporaria, backup e recuperacao de corrupcao exercitados por
  teste automatizado em diretorio isolado.

## Provas automatizadas

O comando `python tools/validate_game.py` cobre sintaxe, assets, schema,
inventario, progressao, formacao, recruit, dano, critico, ordem de efeitos,
combate, eventos, loja, torre, boss, campanha e round-trip do save.

O comando `python tools/validate_game.py --runtime --scene-seconds 2.2` abre
todas as cenas com save isolado e confirma que o hash do save real nao mudou.

## Correcoes adicionais - 2026-07-14

- Formacao 6x6 passou a ser obrigatoria; a batalha nao injeta personagens
  possuidos fora da equipe nem personagens ainda nao recrutados.
- Campanha usa o `power` absoluto de cada fase e nao espelha os atributos do
  jogador. Repetir uma fase limpa nao concede moedas nem XP genericos.
- Arena PvP agora abre o combate manual e resolve tentativa, rank e premio ao
  final da luta.
- Progressao foi limitada a 6 estrelas, inclusive para saves antigos.
- Tentativas e premios de todos os minijogos sao gravados juntos; sair durante
  a animacao cancela a reserva sem consumir recursos.
- Codigos de resgate com varios premios sao validados e gravados uma unica vez.
- Desmontagem ganhou confirmacao e cadeado persistente; avatar removido deixa
  de apontar para personagem inexistente.
- Poder mostrado na Crew usa a mesma formula canonica dos detalhes e ranking.
- Prova estatica: 162 arquivos Lua, 312 personagens, 174 itens, 850 visuais e
  21 grupos de logica aprovados por `python tools/validate_game.py`.
