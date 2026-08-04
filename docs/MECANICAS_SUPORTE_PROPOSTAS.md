# Suportes — kit salvo e famílias de mecânica a adaptar

Status: **nada implementado.** Documento de trabalho.

Contexto medido que orienta tudo aqui:

- **Suporte é a classe mais forte do elenco** (51,9% de força média contra 48,0%
  de `atk`). Somar mais um curandeiro empurra o topo; o espaço está em suporte
  que dá poder aos outros.
- **30 dos 96 kits curam.** Cura é a mecânica mais repetida e a mais forte.
- **Não existe sinergia mensurável entre personagens** — teste de permutação com
  4.556 duplas deu `z = −1,38`. A força de um time é a soma dos indivíduos.
  Único caso conhecido que quebra isso: o Crocodile Mafioso 2, que vai de 48,2%
  sem curandeiros a 86,2% com três.
- **Entre as classes de dano, dano prediz vitória com +0,677 e a fatia do dano
  com +0,753**, mas `atk` desperdiça 15,2% do que causa e usa 1,45 ultimates por
  batalha contra 2,11 do tank. Eles não produzem pouco: perdem o que produzem e
  morrem antes de repetir.
- **Roubo de vida só paga para quem já sobrevive.** Medido quando existiu por
  classe: os ganhos se concentraram em Goku Instinto Superior (+6,5), Naruto Seis
  Caminhos (+6,5) e Naruto Carnaval (+6,2), todos duradouros. Quem morre cedo não
  acumulou nada.

Restrições de design do projeto, que descartam boa parte do repertório dos jogos
de referência: **nada que mova personagem de fileira** e **nada que coloque corpo
novo em campo** (sem invocações, clones-unidade ou pets).

---

## 1. O kit salvo: "Leitura de Abertura"

Suporte que converte a própria ação em crítico alheio. Todos os efeitos que o
usuário pediu — crítico garantido, chance de crítico, dano crítico e roubo de
vida — vivem **dentro do kit**, valem só para os aliados dele e só existem
enquanto ele estiver em campo.

| ação | efeito |
|---|---|
| básico | 80% do ATK e marca o alvo com **Abertura**: o próximo golpe de qualquer aliado nele é crítico garantido |
| carregado | não ataca. O aliado de maior ATK recebe por 2 turnos **+25% de crítico, +30% de dano crítico e 10% de roubo de vida** |
| ultimate | por 2 rodadas, todo crítico de qualquer aliado **aplica uma Abertura nova** no alvo, e cada crítico aliado devolve **8% do dano como vida ao autor** |
| passiva | cada crítico causado por um aliado devolve **6 SP** a ele |

Por que funciona pelo conceito:

- A Abertura é uma moeda que **só existe se o time atacar**. Um time de
  curandeiros não aproveita nada; um time de `atk`/`assassino` a consome toda
  rodada. É a primeira peça que **exige** composição ofensiva.
- O laço da passiva é o coração: crítico do aliado → SP para ele → mais Aberturas
  → mais críticos. Ele acelera junto com o time sem escalar sozinho.
- Multiplica exatamente quem tem `CLASS_CRIT_BONUS` (assassino +15%, atk +8%).

Cuidado: **o crítico garantido não deve valer para o Sasuke Valentine**, cuja
passiva já dá crítico garantido no Alvo do Ódio. Os dois empilham sem ganho e só
inflam o 3º colocado do jogo.

Falta decidir **em quem**. Candidatos: um dos 14 suportes da metade de baixo
(Luffy Ano Novo Chinês 45,2%, Naruto Doceria 44,9%), ou um dos 29 personagens sem
kit — estes custam zero em balanceamento, porque hoje jogam com ataque genérico
e nem entram nas simulações.

---

## 2. Famílias que o jogo NÃO tem e que valem adaptar

Levantei o vocabulário inteiro do `KitCatalog`. Estas famílias não existem em
kit nenhum, e cada uma resolveria um problema medido.

### A. Manipulação de ordem de turno — a maior lacuna

Nos gachas de turno, o arquétipo de suporte mais valioso não cura nem buffa: ele
**adianta o turno do carregador** ou atrasa o do inimigo. Nosso jogo tem ordem de
turno e **zero manipulação dela**.

Adaptação: *"Chamada"* — o suporte cede a própria posição na ordem para um
aliado, que age imediatamente. Ou *"Atraso"*, que joga o inimigo mais rápido para
o fim da rodada.

Por que encaixa aqui: `atk` usa **1,45 ultimates por batalha** contra 2,11 do
tank. Dar turnos é literalmente dar ultimates, que é o recurso que falta a eles.
Não move ninguém de fileira nem cria corpo novo, então passa nas duas restrições.

### B. Ataque de acompanhamento

Um aliado ataca de novo, imediatamente, disparado pela ação de outro. É o
arquétipo de "ataque duplo" dos gachas de time.

Adaptação: *"Deixa"* — quando o aliado marcado abate um inimigo, ele ataca outra
vez de graça. Ou: o primeiro crítico de cada rodada dispara um golpe extra do
aliado de maior ATK.

Por que encaixa: ataque extra é a coisa mais valiosa do jogo e **não tem número
associado** — não infla coeficiente, cria tempo.

### C. Marca de um, detonação de outro

Dos MOBAs: um personagem empilha marcas com ataques normais e **outro
personagem** as detona. É a mecânica de sinergia mais limpa que existe, porque o
valor só aparece com dois em campo.

Adaptação: uma família *"Estilhaço"* — um grupo aplica, outro consome. Casa com o
que já existe em embrião no jogo: `hateMark`, `ember`, `debt`, `graceMark` são
marcas sem detonador.

Por que encaixa: é a resposta direta ao `z = −1,38`. Sem uma mecânica assim,
montar time continua sendo "pegue os 6 de maior rating".

### D. Janela de invulnerabilidade

Suporte que torna o time imune por um instante curto. Existe só em embrião
(`deathWard`, `undying` da Fúria 5 do Zoro), sempre atrelado a um personagem.

Adaptação: *"Guarda"* — por 1 rodada, nenhum aliado pode cair abaixo de 1 de
vida. Curto, caro e decisivo.

Por que encaixa: taxa de morte prediz vitória com **−0,847**. Uma rodada de
imunidade vale mais que qualquer cura percentual, e é mais interessante de usar
porque exige leitura do momento.

### E. Escala permanente a partir da ação alheia

Personagem que acumula um recurso quando **aliados** fazem algo (abater, critar,
cair) e converte em poder permanente para si ou para o time.

Adaptação: *"Colheita"* — cada inimigo abatido por qualquer aliado dá +4% de ATK
ao time inteiro, sem teto, pelo resto da batalha.

Por que encaixa: cria uma segunda razão para montar time em torno de alguém, e
recompensa fechar a batalha rápido em vez de arrastar.

### F. Virar o inimigo contra o próprio time

Existe espalhado e sem nome: Ino possui, Orochimaru reanima, Law troca status,
Crocodile obriga a atacá-lo, Nami Magaa inverte classe, Zoro Natal rouba bônus,
Tashigi rouba ATK, Luffy Jiu Jitsu devolve dano. **São oito kits sem nenhuma
interação entre si**, todos entre 30% e 55% de força.

Adaptação: nomear como facção **Infiltração** e dar recurso compartilhado —
cada efeito de roubo/controle gera 1 Infiltração no time, e qualquer membro pode
gastá-las para potencializar a própria habilidade.

Por que encaixa: é um grupo inteiro na metade de baixo, então dá para dar poder
sem risco de estourar o topo, e o efeito é **falsificável** pelo teste de
permutação — do mesmo jeito que o counter do Instinto Superior saiu de `z = +1,67`
para `z = +5,49` com uma única mecânica condicional.

---

## 3. O que eu faria primeiro

1. **Leitura de Abertura** num suporte fraco ou num sem kit — é o pedido do
   usuário e já está desenhado.
2. **Manipulação de ordem de turno** (família A) — é a maior lacuna e ataca o
   número mais concreto que medi (1,45 ultimates por batalha do `atk`).
3. **Marca e detonação** (família C) — o único caminho conhecido para o jogo
   deixar de ser estritamente aditivo.

As famílias B, D, E e F ficam registradas para depois.
