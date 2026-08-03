# Design de habilidades dos personagens

Este documento registra as propostas e as decisões de habilidades do elenco. Ele não substitui os dados do jogo: uma decisão só deve ser implementada depois de passar para o estado **CONFIRMADO**.

## Estados

- **PROPOSTA:** ideia apresentada, ainda sujeita a alteração.
- **CONFIRMADO:** escolha aprovada pelo usuário e pronta para implementação.
- **IMPLEMENTADO:** escolha já aplicada e validada no jogo.

## Regras gerais

- Cada personagem possui ataque básico, ataque carregado automático, ultimate e passiva.
- As skins de um mesmo personagem herdam o kit-base por padrão.
- Uma skin só terá kit próprio quando a exceção for decidida e registrada explicitamente.
- A quantidade de impactos visuais não multiplica automaticamente o dano total.
- A descrição de cada habilidade deve aparecer ao clicar nela na tela do personagem.
- As descrições da interface devem explicar alvo, efeito e condição de ativação sem exibir fórmulas internas.
- Chefes seguem as mesmas fórmulas e regras de habilidades dos personagens comuns. Eles se diferenciam somente por atributos maiores, principalmente vida e dano.

## Padrão para novas propostas

Cada proposta deve registrar, além do tema visual:

- fórmula ou multiplicador usado;
- gatilho exato e alvo;
- quantidade máxima de cargas, quando houver;
- duração e condição de reinício;
- interação com crítico, bloqueio, esquiva, cura e o teto de dano contra chefes;
- texto simplificado que aparecerá ao clicar na habilidade.

---

## One Piece

O catálogo detalhado com recomendações para todas as 28 skins ativas do Luffy
está em `docs/KITS_LUFFY_COMPLETOS.md`. Este arquivo principal continua sendo o
registro resumido das decisões aprovadas.

As decisões mais recentes ficam na seção `Decisões posteriores confirmadas` do
catálogo. Ela prevalece sobre propostas antigas que ainda apareçam no histórico.

### Monkey D. Luffy

**Estado atual:** PROPOSTA

**Identidade de combate proposta:** atacante físico agressivo, resistente e focado em manter ritmo de golpes. Não deve atuar como curandeiro nem como suporte de equipe.

#### Skins ativas: 28

Todas as skins abaixo herdam o kit-base enquanto não houver uma exceção confirmada.

- **Original (4):** Angry, Base, Egghead e Elbaf.
- **Esporte (9):** Box, Capoeira, Futebol, Futebol 2, Jiu Jitsu, Muay Thaii, Parkour, Taekwondo e Volei.
- **Praia (4):** Molhado, Praia, Praia 2 e Praiaa.
- **Fantasia (5):** Angelical, Astronauta, Miau, Monge e Oriental.
- **Festivo (3):** Ano Novo Chines, Carnaval e Natal.
- **Gastronomia (1):** Doceria.
- **Escolar (1):** Escola.
- **Casual (1):** Urbano.

#### Skins reservadas fora do catálogo: 9

As fontes abaixo foram preservadas para uma possível escolha de aparência secundária, mas não aparecem como personagens separados no jogo:

- Box 2 (`luffy_box2.png`)
- Muai (`luffy_muai.png`)
- Muay Thai (`luffy_muay_thai.png`)
- Muay Thai Manga (`luffy_muay_thai_manga.png`)
- Muay Thai 2 (`luffy_muay_thai2.png`)
- Muay Thai 3 (`luffy_muay_thai3.png`)
- Muay Thai 4 (`luffy_muay_thai4.png`)
- Praiero (`luffy_praiero.png`)
- Taekwondo 2 (`luffy_taekwondo2.png`)

#### Kit-base recomendado

| Tipo | Nome | Funcionamento proposto | Texto exibido ao clicar | Referência mecânica |
|---|---|---|---|---|
| Ataque básico | Gomu Gomu no Pistol | Ataca o inimigo escolhido com um golpe físico direto e gera carga normalmente. | Estica o braço e golpeia o inimigo escolhido, causando dano físico e gerando carga. | Poder 0001 / Arquétipo A001 |
| Ataque carregado automático | Gomu Gomu no Gatling | Ao completar a carga, desfere vários impactos visuais contra o alvo escolhido. Cada ativação acelera a obtenção do próximo ataque carregado. | Ao completar a carga, desfere uma sequência rápida de socos contra o alvo. Cada ativação acelera o próximo ataque carregado. | Poder 0086 / Arquétipo A087 |
| Ultimate | Gomu Gomu no Red Roc | Atinge os inimigos alinhados com grande dano e aplica queimadura. | Incendeia o punho e atinge os inimigos alinhados, causando grande dano e queimadura. | Poder 0147 / Arquétipo A016 |
| Passiva | Corpo de Borracha | Reduz parte do dano recebido de ataques físicos básicos e carregados. Ao ser atingido por esses ataques, recebe carga adicional. Não reduz dano de ultimate. | Seu corpo de borracha reduz o dano de ataques físicos básicos e carregados. Ao ser atingido por eles, ganha carga adicional. | Mecânica própria a implementar |

#### Alternativas ainda não escolhidas

**Ultimate alternativa: Gomu Gomu no Bajrang Gun**

- Funcionamento: golpe devastador no inimigo escolhido, com parte do impacto atingindo os inimigos próximos e baixa chance de atordoar.
- Texto da interface: `Desfere um golpe gigantesco contra o inimigo escolhido. O impacto causa dano aos inimigos próximos e pode atordoá-los.`
- Referência mecânica: Poder 0123 / Arquétipo A014 ou Poder 0519 / Arquétipo A043.

**Passiva alternativa: Vontade Inabalável**

- Funcionamento: quando estiver com pouca vida, Luffy recebe bônus ofensivo e resistência a controle. Uma vez por combate, pode sobreviver a um golpe fatal com pouca vida.
- Texto da interface: `Quando sua vida fica baixa, aumenta seu ataque e sua resistência a efeitos de controle. Uma vez por combate, sobrevive a um golpe fatal.`
- Observação: é mais dramática, mas também mais complexa e mais difícil de equilibrar que Corpo de Borracha.

#### Decisões confirmadas

##### Skin: Muay Thaii (`luffy_muay_thaii.png`, ID 20064)

**Núcleo confirmado pelo usuário:** começa causando dano baixo e dobra o próprio dano depois de cada golpe bem-sucedido.

**Regra de contagem confirmada:** cada habilidade ofensiva concluída conta como um golpe, independentemente da quantidade de impactos da animação. Um ataque com cinco impactos visuais não multiplica o dano cinco vezes.

| Tipo | Nome | Estado | Funcionamento | Texto exibido ao clicar |
|---|---|---|---|---|
| Ataque básico | Direto de Aquecimento | PROPOSTA | Golpe individual de dano inicial baixo. Se acertar, ativa o próximo nível da passiva. | Desfere um golpe de dano baixo. Cada ataque bem-sucedido dobra o dano do próximo golpe. |
| Ataque carregado automático | Cotovelada Ascendente | PROPOSTA | Golpe único que usa o multiplicador atual e possui maior precisão, reduzindo a possibilidade de perder a sequência por erro. | Usa o multiplicador atual em uma cotovelada precisa. Se acertar, dobra novamente o dano do próximo golpe. |
| Ultimate | Joelhada do Último Round | CONFIRMADO | Golpe único no inimigo escolhido. Usa o multiplicador acumulado e ignora parte da defesa. Não consome cargas nem reinicia o crescimento. | Concentra todo o ritmo acumulado em uma joelhada devastadora que ignora parte da defesa. O crescimento de dano é mantido depois do golpe. |
| Passiva | Ritmo do Nak Muay | CONFIRMADO | Começa com dano reduzido. Cada habilidade ofensiva que acerta dobra permanentemente o dano das próximas ações durante a batalha, sem limite de acúmulo. Errar não aumenta o multiplicador. Rodadas e ultimate não reiniciam a sequência. | Começa causando pouco dano. Cada golpe bem-sucedido dobra permanentemente o dano dos próximos, sem limite durante a batalha. |

**Matemática proposta:** multiplicador pessoal `M = 0,25 × 2^H`, em que `H` é a quantidade de ações ofensivas bem-sucedidas. Assim, os golpes usam 0,25x, 0,5x, 1x, 2x, 4x, 8x e assim por diante. A ultimate usa esse mesmo `M`, calcula a defesa do alvo como 65% do valor normal e não altera `H`.

**Pendente de balanceamento:** confirmar o início em 0,25x e os 35% de defesa ignorada. Não haverá limitador de multiplicador nem reinício durante a batalha. O teto de 55% só se aplica quando o alvo é um chefe.

##### Skin: Box (`luffy_box.png`, ID 20044)

**Núcleo confirmado pelo usuário:** seus críticos possuem multiplicador superior ao crítico comum. A cura acontece pela ultimate, não por acertos comuns.

| Tipo | Nome | Estado | Funcionamento | Texto exibido ao clicar |
|---|---|---|---|---|
| Ataque básico | Jab-Cross | CONFIRMADO | Dois acertos independentes contra o inimigo escolhido. Cada acerto pode causar crítico e receber o multiplicador superior da passiva. | Ataca duas vezes. Cada golpe possui sua própria chance de causar um crítico fortalecido. |
| Ataque carregado automático | Contra-Ataque Perfeito | CONFIRMADO | Quando a carga está pronta, protege contra o próximo ataque básico recebido. Anula completamente o dano, devolve esse dano ao atacante e consome a carga. Não funciona contra carregados ou ultimates. | Quando estiver carregado, anula o próximo ataque básico recebido e devolve o dano ao atacante. Não bloqueia carregados ou ultimates. |
| Ultimate | Golpe do Nocaute Absoluto | CONFIRMADO | Golpe único de potência muito alta no inimigo escolhido. É crítico garantido, usa o multiplicador crítico superior da passiva e cura Luffy com uma parte do dano causado. | Desfere um golpe de potência extrema que sempre causa crítico. Recupera parte da vida com base no dano causado. |
| Passiva | Punhos de Campeão | CONFIRMADO | Aumenta o multiplicador de dano dos acertos críticos acima do valor usado pelos outros personagens. Não concede cura por ataques comuns. | Seus acertos críticos causam mais dano que os críticos dos demais personagens. |

**Estado:** kit integralmente confirmado pelo usuário. Os valores abaixo formam a primeira versão de balanceamento a implementar e testar.

**Matemática recomendada para teste:**

- Críticos comuns usam multiplicadores de 1,2x, 1,5x ou 2x. Em Box, a passiva multiplica o resultado crítico por mais 1,5: eles passam a 1,8x, 2,25x ou 3x.
- O Contra-Ataque Perfeito guarda a carga até receber um ataque básico. O dano final que seria recebido vira zero e o atacante recebe exatamente esse mesmo valor, sem nova rolagem de crítico ou vantagem de classe.
- A ultimate usa 400% do ataque na fórmula-base e força o crítico máximo exclusivo de 3x. A cura corresponde a 30% do dano de HP realmente causado, limitada a 30% da vida máxima do próprio Box.
- O teto de 55% só vale quando o alvo é um chefe. Contra personagens comuns, a ultimate e o dano refletido não são cortados por esse teto.

#### Conceitos matemáticos para os suportes

Todos mantêm Luffy atacando normalmente; o suporte nasce de marcas, recursos gerados pelos golpes ou auras passivas. O estado de cada núcleo está indicado abaixo.

##### Angelical

- **Estado do núcleo:** CONFIRMADO.
- **Conceito:** marca de Julgamento e aura protetora.
- Ao acertar o ataque carregado, marca o alvo por duas rodadas. Qualquer aliado causa 20% mais dano contra o marcado e recupera vida igual a 10% do dano que realmente causar nele.
- Enquanto Angelical estiver vivo, todos os aliados recebem 10% menos dano. A aura não acumula com outra cópia dela.

##### Doceria

- **Estado do núcleo:** PARCIALMENTE APROVADO. A produção de Porções será mantida, mas o kit precisa de decisões e combinações além da cura automática.
- **Conceito:** golpes produzem Porções para a equipe.
- Cada ataque bem-sucedido gera uma Porção; o carregado gera duas. Máximo de cinco armazenadas.
- Quando um aliado termina sua ação abaixo de 60% de vida, consome automaticamente uma Porção e recupera 6% da própria vida máxima. Uma unidade só pode consumir uma Porção por turno.

##### Natal

- **Estado do núcleo:** CONFIRMADO.
- **Conceito:** presentes conquistados atacando.
- Cada golpe bem-sucedido adiciona um ponto ao Saco de Presentes. Ao chegar a três pontos, zera o contador e entrega ao aliado com menor percentual de vida um escudo de 12% da vida máxima e 15 pontos de SP.
- A ultimate conta como dois pontos, mas continua sendo um golpe ofensivo em alvo único.

##### Praia

- **Estado do núcleo:** CONFIRMADO. Molhado, dano aumentado e cura permanecem; a segunda camada baseada em Maré ainda é proposta.
- **Conceito:** marca Molhado que transforma pressão ofensiva em sustentação.
- O ataque carregado aplica Molhado por duas rodadas. O alvo marcado recebe 15% mais dano de qualquer aliado.
- Quem atacar o alvo Molhado recupera vida igual a 8% do dano realmente causado. O efeito cura o atacante, não toda a equipe, e não acumula com uma segunda marca.

#### Kits temáticos propostos

##### Skin: Capoeira (`luffy_capoeira.png`, ID 20046)

**Estado:** REJEITADO PELO USUÁRIO. O kit anterior de Ginga, esquiva e contra-ataque não deve ser reaproveitado. Um novo conceito será criado depois.

##### Skin: Taekwondo (`luffy_taekwondo.png`, ID 20072)

**Estado:** REJEITADO PELO USUÁRIO. O kit anterior de Abertura de Guarda não deve ser reaproveitado. Um novo conceito será criado depois.

#### Afinidade de classe proposta

As classes abaixo foram indicadas pelo usuário, mas ainda não foram aplicadas ao catálogo:

- **Ataque:** Angry, Base, Box, Capoeira, Egghead, Elbaf, Futebol, Jiu Jitsu e Muay Thaii.
- **Assassino:** Oriental, Parkour, Capoeira, Miau, Urbano, Praia 2 e Volei.
- **Suporte:** Angelical, Doceria, Natal e Praia.
- **Conflito pendente:** Capoeira foi colocado simultaneamente em Ataque e Assassino.
- **Não catalogados por enquanto:** Ano Novo Chines, Astronauta, Carnaval, Escola, Futebol 2, Molhado, Monge, Praiaa e Taekwondo.

#### Prioridade de força confirmada

As cinco versões que devem ocupar o topo de poder entre os Luffys são Egghead, Muay Thaii, Elbaf, Box e Angry. A ordem exata entre elas ainda não foi definida.

#### Pendências antes da implementação

- Confirmar ou alterar o ataque básico.
- Confirmar ou alterar o ataque carregado automático.
- Escolher Red Roc ou Bajrang Gun como ultimate do kit-base.
- Escolher Corpo de Borracha ou Vontade Inabalável como passiva.
- Decidir futuramente se Egghead e Elbaf terão kits próprios.
- Definir o dano inicial e os percentuais de Muay Thaii.
- Definir os percentuais, o ataque básico e os nomes finais de Box.
- Criar novos conceitos para Capoeira e Taekwondo sem reutilizar as propostas rejeitadas.
- Confirmar as classes das 28 skins ativas.

### Nami

**Estado atual:** DIREÇÃO DE ELENCO CONFIRMADA; HABILIDADES AINDA NÃO AVALIADAS.

- Todas as versões de Nami devem pertencer somente às classes **Skill** ou
  **Suporte**. Nenhuma será Ataque, Assassino ou Tank.
- Entre as duas versões de Halloween, somente `nami_hallowen.png` será usada.
  `nami_hallowen2.png` fica descartada como personagem separado.
- `nami_devil2.png` fica descartada; somente `nami_devil.png` será usada.
- Entre Maga e Magaa, somente `nami_magaa.png`, com dois "a", será usada.
  `nami_maga.png` fica descartada.
- As versões que devem ocupar o maior nível de poder entre as Namis são:
  **Halloween**, **Devil** e **Verão**.
- Nenhuma sugestão de ataque básico, carregado, ultimate ou passiva foi aprovada
  ainda. As propostas apresentadas serão avaliadas posteriormente pelo usuário.
- Esta decisão é apenas documental. Os descartes ainda não devem ser aplicados
  ao roster nem aos arquivos do jogo.
- As decisões de habilidades aprovadas estão consolidadas em
  `docs/KITS_NAMI_APROVADOS.md`.

### Goku SSJ

#### Skin: SSJ (`goku_ssj.png`, ID 20029)

- **Decisão futura confirmada:** quando o kit desta skin for definido, seu
  núcleo mecânico deve ser relacionado ao **Kaioken**.
- A animação planejada combina a aura vermelha do Kaioken com o estado Super
  Saiyajin, seguida por uma investida e por um Kamehameha amplificado.
- Esta anotação ainda não altera o código, os números ou o balanceamento do
  personagem.

---

## Lote 2026-08-02 - Jujutsu Kaisen, Dragon Ball, One Piece e Naruto

**Estado: IMPLEMENTADO.** Todos os kits abaixo estao em `app/logic/CharacterKits.lua`,
passam em `tools/validate_game.py` e foram medidos com 2000 batalhas por personagem.

Duas restricoes do usuario valem para todo kit novo daqui pra frente:

1. **Nenhuma habilidade move personagem de fileira.** Mirar em qualquer fileira e permitido; mover nao.
2. **Nenhuma habilidade cria corpo novo em campo** (sem clone-isca, sem invocacao). Motivo: custo visual.
   Multi-golpe representando clones e aceito, porque e so contagem de golpes com os FX que ja existem.

| ID | Personagem | Classe | Identidade mecanica |
|---|---|---|---|
| 20023 | Satoru Gojo (Mafia) | skill | Contrato: marca alvos; com a ultimate ativa a equipe inteira causa +50% contra marcados. |
| 20024 | Satoru Gojo (Muay Thai) | atk | Quedas acumuladas: cada derrubada aumenta a chance da proxima; na terceira, nocaute tecnico. |
| 20025 | Satoru Gojo (Onsen) | atk | Temperatura: dano continuo em area que a ultimate detona como dano verdadeiro. |
| 20076 | Megumi Fushiguro (Cacador Vampiros) | assassino | Sombras consumidas pela ultimate + adaptacao do Mahoraga (imunidade ao ultimo efeito sofrido). |
| 20131 | Satoru Gojo (Batalha) | skill | Infinito: 70% de chance de anular o primeiro ataque de cada rodada. Roxo nao pode ser esquivado nem anulado. |
| 20019 | Gohan (Escolar) | skill | Identidade secreta: sofre 30% menos dano e nao e alvo de ultimate ate se revelar. |
| 20020 | Gohan (SSJ 2) | atk | Furia por dano em ALIADO (nao no proprio corpo), consumida pela ultimate. Bonus com Goku vivo. |
| 20027 | Goku (Kamehamehaha) | skill | Rajada anti-tank: 1000% do ATK se o alvo for Tank; quem esta atras na coluna leva 10%. |
| 20029 | Goku (SSJ) | atk | Transformacao: comeca normal e vira Super Saiyajin ao chegar a 60% do SP ou cair abaixo de 70% da vida. |
| 20030 | Goku (Instinto Superior) | assassino | Esquiva acumulativa: 20% base, +5% por esquiva ate 45%; a ultimate converte as esquivas em dano. |
| 20123 | Vegeta (SSJ Blue) | tank | Pressao Azul + ganho permanente de DEF/ATK por vida perdida acumulada. |
| 20037 | Borsalino Kizaru (Ace) | assassino | Interrupcao: dispara antes de qualquer ultimate inimiga; se matar, a ultimate nao acontece. |
| 20109 | Sakura Haruno (Praia) | suporte | Cura pura: o unico curandeiro dedicado do elenco. |
| 20118 | Tashigi (Cacadora Vampiros) | atk | Roubo permanente de ATK do alvo + escalada por golpes no mesmo inimigo. |
| 20121 | Usopp (Estudante) | assassino | Sniper: mira a linha de tras inimiga ignorando a protecao da frente. |
| 20032 | Hinata Hyuga ( Patins Gelo) | assassino | Palmas que dobram em quantidade (2,4,8,16,32,64) e destroem SP. Atravessa escudo e defesa. |
| 20033 | Hinata Hyuga (Rainha Xadrez) | skill | Alcanca qualquer fileira e escala com pecas capturadas (inimigos ja derrotados). |
| 20034 | Ino Yamanaka (Pascoa) | skill | Possessao: o alvo usa a propria ultimate contra o time dele. Ino perde a acao seguinte. |
| 20035 | Itachi Uchiha (Anbu) | assassino | Chamas Negras: dano continuo que dobra por rodada e nao pode ser removido. Custo: perde vida por rodada. |
| 20093 | Naruto Uzumaki (Carnaval) | atk | Empolgacao: alimentada por acao de QUALQUER personagem em campo, dos dois times. |
| 20094 | Naruto Uzumaki (Doceria) | atk | Sustentacao por roubo de vida; abate restaura vida e carga. |
| 20097 | Naruto Uzumaki (Muay Thai) | atk | Multi-golpe de clones, cada golpe gerando SP. |
| 20098 | Naruto Uzumaki (Natal) | skill | Pacificacao: alvo nao usa ultimate e causa 40% menos dano. |
| 20099 | Naruto Uzumaki (Praia) | atk | Modo Sabio: imune a critico, nao pode ser esquivado e revida 80% do ATK. |
| 20100 | Naruto Uzumaki (Seis Caminhos) | atk | Orbes que atravessam escudo e defesa + Rasenshuriken que bloqueia cura por 2 turnos. |
| 20101 | Naruto Uzumaki (Valentine) | suporte | Par fixo definido no inicio da batalha, uma unica vez, pelo slot vizinho. |
| 20102 | Orochimaru (Magico) | skill | Edo Tensei: levanta o primeiro caido do campo, no proprio slot, sem contar na condicao de vitoria. |
| 20119 | Temari (Elfa) | skill | Luas acumuladas + arranque de todos os bonus inimigos em area. |

### Notas de implementacao

- `Combat.validTargets` consulta `CharacterKits.rowRule` para as excecoes de mira (Hinata Xadrez, Usopp).
- `Combat.checkOver` ignora unidades sob Edo Tensei; sem isso a batalha nunca terminaria.
- `Combat.strike` consulta `CharacterKits.blocksCrit` para a imunidade a critico do Modo Sabio.
- `CharacterKits.beforeAction` recebe o modulo Combat para a interrupcao do Kizaru.
- Efeitos proprios de uma acao usam a trava `event._selfApplied`, porque `applyAfterHit` roda por GOLPE.
