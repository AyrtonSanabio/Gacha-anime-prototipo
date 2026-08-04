# Mecânicas Valentine — propostas registradas

Status: **nada implementado.** Documento de trabalho para uma sessão futura.

Todas nascem do mesmo tema — **vínculo e perda** — e todas são fortes pelo
conceito, não por valor alto. O maquinário parcial já existe no código
(`bondSlot`, `bondLost`, `avenge`, `healBond`, `pairBuff`, `pairLink`), hoje
usado só pelo Sabo Valentine.

---

## O sistema base: PAR

Todo personagem Valentine escolhe um **Par** no início da batalha (o aliado de
maior ATK, ou o de menor vida, conforme o kit). Enquanto os dois estiverem vivos,
o vínculo tem três camadas:

1. **Partilha** — 20% do dano que o Par sofre é transferido para o Valentine.
   Nos kits defensivos, o sentido se inverte.
2. **Ressonância** — quando o Par age, o Valentine ganha 8 SP; quando o Valentine
   age, o Par ganha 8 SP.
3. **Luto** — se o Par cair, o Valentine entra em Luto pelo resto da batalha:
   **+60% de ATK, imune a controle, e não pode mais ser curado.**

O Luto é irmão da **Canção Fúnebre** do Brook (aprovada, não implementada): cada
aliado que cai cura 20% da vida máxima de todo o resto. Um time com Brook e um
Valentine transforma a queda de um aliado em recurso para dois personagens.

**Cuidado de balanceamento:** Sasuke Valentine está em 80,0% de força isolada, o
2º do jogo. Ele deve receber Partilha e Ressonância, mas **não** o Luto — ou uma
versão reduzida. Os fracos do grupo levam a versão completa.

---

## As três mecânicas fortes por conceito

### 1. Voto de Sangue

O Valentine e o Par dividem **uma única barra de vida**: dano em qualquer um dos
dois desconta do total comum, e cura em qualquer um enche o total comum.

**Por que é forte sem número alto:** dois personagens de 20 mil viram uma unidade
de 40 mil. Dano espalhado entre os dois deixa de matar qualquer um — não é buff
de atributo, é mudança de topologia. E o preço é embutido: dano concentrado mata
os dois de uma vez.

**Quem pode herdar**

| personagem | força | encaixe |
|---|---|---|
| Sabo (Valentine) | 44,9% | dono original do `bondSlot`, é dele que a mecânica sai |
| Naruto (Valentine) | 56,9% | o vínculo Naruto/Sasuke é o mais forte da franquia |
| Boa Hancock (Maga Batalha) | 54,5% | apaixonada — o Voto unilateral com o Luffy é o personagem |
| Trafalgar Law (Drácula) | 42,8% | já troca status; compartilhar vida é o passo natural |
| Sasuke (Valentine) | 80,0% | cabe tematicamente, **não recomendado** — já é o #2 |

Fora das Valentine, **Barba Branca (Guardião)** é o encaixe mecânico perfeito
(já transfere dano de aliados), mas está em 76,6% e não precisa.

### 2. Última Dança

Quando o Par cai, o Valentine **age imediatamente**, fora da ordem de turno, e
essa ação não gasta recurso nenhum.

**Por que é forte sem número alto:** ação extra é a coisa mais valiosa do jogo e
não tem valor associado. O gatilho é uma perda, então o jogador nunca escolhe
provocá-lo — não vira exploit.

**Quem pode herdar**

| personagem | força | encaixe |
|---|---|---|
| Sabo (Boxe) | 52,8% | uma ação extra na cadeia de Brasas pode encadear indefinidamente |
| Zoro (Gutts) | 56,6% | combina com a Fúria: aliado que cai vira turno para ele abater |
| Gohan (Original) | 38,4% | a escada dele por apanhar precisa de tempo; ação extra compensa |
| Itachi (Anbu) | 55,3% | o irmão que morre pelo outro é o personagem inteiro |
| Luffy (Muay Thaii) | 75,0% | ação extra dobra a escada — **evitar** |

### 3. Promessa

No início da batalha o Valentine declara um alvo inimigo. **Enquanto esse alvo
estiver vivo, o Valentine não pode morrer** (fica com 1 de vida). Quando o alvo
morre, a promessa acaba.

**Por que é forte sem número alto:** imortalidade condicionada com uma saída
óbvia para o oponente — matar o alvo prometido. É decisão dos dois lados, o que
quase nenhuma mecânica do jogo tem. E o preço é embutido: se o Valentine não
derrubar o alvo, fica preso protegendo um inimigo vivo.

**Condição de ativação** (pedido do usuário — sem condição ela é forte demais).
Três formas, da mais restritiva à mais permissiva:

1. **Promessa cobrada** — só ativa depois que o Valentine sofrer o primeiro golpe
   do alvo prometido. Ele precisa entrar no alcance para valer.
2. **Promessa selada** — ativa quando ele acerta o alvo prometido pela primeira
   vez, e dura enquanto continuar atacando esse alvo. Se bater em outro inimigo,
   quebra e não volta. Força foco; o preço é abrir mão de escolher alvo.
   **← recomendada**
3. **Promessa de luto** — só ativa quando um aliado cai. Amarra com a Canção
   Fúnebre e o Luto; a imortalidade nasce da perda.

---

## Por que isso importa além dos personagens

O teste de permutação sobre 20.000 batalhas mostrou que **não existe sinergia
detectável no jogo** (4.551 duplas, `z = −1,38`): a força de um time é a soma dos
indivíduos, então montar time é só "pegue os 6 de maior rating".

Uma mecânica que liga dois personagens cria a primeira razão mensurável para
escolher companheiros — e o efeito é **falsificável**: basta rodar o mesmo teste
depois e ver se o `z` sai do ruído, exatamente como aconteceu com o counter do
Instinto Superior, que foi de `z = +1,67` para `z = +5,49` com uma única mecânica
condicional.

O outro grupo candidato ao mesmo tratamento é a família de **Infiltração**
(Ino, Law, Orochimaru, Tashigi, Nami Magaa, Zoro Natal, Luffy Jiu Jitsu, Sasuke
Praia) — oito kits que "usam o inimigo contra ele" e não conversam entre si.

---

## Ainda pendente desta linha de trabalho

- 3 mecânicas de esquiva fortes
- 3 mecânicas de dano na vida (% da vida máxima)
- 3 mecânicas Valentine adicionais
- Prompts de arte: Brasa do Sabo, Fúria Berserker do Zoro
- Prompt dos multiplicadores que escalam sem teto — **precisa de decisão de
  design antes**: contador com número não serve quando o valor vai a 2³⁰
  (Muay Thaii). Opções: aura de 4 estágios por intensidade, ou moldura que muda
  de cor.
