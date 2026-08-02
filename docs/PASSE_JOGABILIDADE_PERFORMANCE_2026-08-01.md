# Passe de jogabilidade e performance - 2026-08-01

## Causas das lentidoes

- Battle carregava o catalogo inteiro de audio ao entrar em cada luta. O preload
  agora recebe somente as unidades dos dois times e carrega os sons que podem
  ser usados por elas.
- Crew reconstruia os oito cards visiveis sempre que a selecao mudava. A grade
  agora atualiza somente o card anteriormente selecionado e o card novo.
- A validacao dos alvos era refeita de forma indireta por varios hitboxes. A
  BattleScene agora mantem um conjunto de alvos vivos validos durante a escolha.

Essas mudancas reduzem trabalho de CPU, acesso a disco e criacao de nodes sem
alterar os dados do jogador.

## Combate

- Cada unidade comeca com 50% do custo da propria ultimate, nos dois times.
- Sasuke Muay Thai e espelhado para olhar para a direita no time do jogador.
- Qualquer Sasuke fica sem afterimages de assassino: o teleporte continua, mas
  nenhum clone visual executa o golpe.
- A selecao manual aceita apenas inimigos vivos e validos; retratos mortos nao
  capturam mais o toque.
- World Boss mostra os seis membros da equipe usando ultimate em sequencia antes
  de resolver o dano do ataque.

## Modos

- Torre de Desafio usa batalhas reais. Vitorias sobem o andar e entregam moedas,
  bonus periodicos e uma escolha roguelike a cada tres andares.
- Poderes atuais da Torre: ATK, critico, defesa, vida e SP inicial.
- Explorar abre uma batalha real antes de consumir a tentativa e entregar a
  recompensa.
- Adventure manteve somente Campanha e Explorar. Bau e Pedra/Papel/Tesoura foram
  removidos dali; Pedra/Papel/Tesoura permanece apenas em Eventos.
- Voltar da Campanha retorna a Adventure.
- Maior ou Menor limpa tentativas antigas e sincroniza visibilidade e estado dos
  botoes, evitando a tela sem resposta.

## Interface

- Belly Market mostra moedas, stamina e diamantes e atualiza os tres valores
  imediatamente apos uma compra.
- Missoes ganharam resumo diario, cards claros, texto escuro, barras mais
  legiveis e estados de resgate destacados.
- A revelacao de personagem abandonou o fundo branco listrado. Agora usa palco
  de invocacao, cor por raridade, flash, sigilo, luz aditiva e placa coerente.

## Verificacao manual recomendada

1. Entrar em Crew e alternar rapidamente entre cards da mesma pagina.
2. Abrir Fight e confirmar que cada barra de SP inicia na metade.
3. Usar a ultimate de qualquer Sasuke e selecionar dois inimigos vivos distintos.
4. Comprar uma oferta no Belly Market e observar o recurso diminuir no topo.
5. Atacar o World Boss e observar os seis membros usando ultimate.
6. Vencer os andares 1 a 3 da Torre e escolher um poder.
7. Jogar Explorar e confirmar que a recompensa aparece somente apos a batalha.
8. Abrir Maior ou Menor, iniciar e escolher uma opcao.
9. Obter um personagem no Recruit e conferir a nova revelacao colorida.

## Validacao automatica

`python tools/validate_game.py`

Resultado final esperado: `VALIDACAO COMPLETA: OK`, com 191 arquivos Lua e 31
grupos logicos.
