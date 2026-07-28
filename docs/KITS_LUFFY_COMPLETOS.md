# Catálogo completo de kits do Luffy

Este documento reúne recomendações para as 28 skins ativas do Luffy. Ele serve
como material de decisão: somente itens marcados como **CONFIRMADO** podem seguir
diretamente para implementação. Os demais continuam como **PROPOSTA**.

## Regras usadas nas propostas

- Kit: ataque básico, ataque carregado automático, ultimate e passiva.
- Referência de potência: básico 100%, carregado 165% e ultimate ofensiva 280%.
- Um ataque com vários impactos visuais continua tendo a potência total indicada,
  exceto quando o texto declara explicitamente impactos independentes.
- Chefes seguem as mesmas fórmulas e regras de habilidades dos personagens
  comuns. Eles se diferenciam somente por vida, dano e outros atributos maiores.
- Cargas próprias de uma skin são diferentes da carga do ataque carregado.
- Bônus de dano iguais da mesma skin somam entre si antes de multiplicar o dano.
- Os números são uma primeira versão para teste, não valores finais imutáveis.
- Os cinco kits de topo são Angry, Egghead, Elbaf, Box e Muay Thaii.

## Originais

### Angry - Ataque, topo de poder - PROPOSTA

**Identidade:** quanto mais vida perde, mais violento fica, sem precisar esperar
uma quantidade específica de turnos.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Soco Sem Freio:** 110% de ATK. Se Luffy estiver abaixo de 50% de vida, passa a 140%. |
| Carregado | **Explosão de Raiva:** 190% de ATK, multiplicado por `1 + 0,12R`. `R` é o nível atual de Raiva. |
| Ultimate | **Fúria do Capitão:** 360% de ATK, multiplicado por `1 + 0,15R`, e ignora `5% × R` da defesa, até 40%. Não consome Raiva. |
| Passiva | **Raiva Incontrolável:** ganha 1 Raiva para cada faixa de 10% da vida máxima perdida, até 8. Cada carga aumenta o dano causado em 8% e a cura recebida em 4%. A vida recuperada não remove cargas; reinicia apenas no fim da batalha. |

**Descrição resumida:** `Fica permanentemente mais forte conforme perde vida. A ultimate transforma toda a Raiva acumulada em dano e penetração de defesa.`

### Base - Ataque - PROPOSTA

**Identidade:** lutador equilibrado que acelera o próprio ciclo de carregados.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Gomu Gomu no Pistol:** 100% de ATK e gera 10 pontos adicionais de carga se acertar. |
| Carregado | **Gomu Gomu no Gatling:** 175% de ATK. Depois de usar, os dois próximos básicos geram mais 15 de carga cada. |
| Ultimate | **Gomu Gomu no Red Roc:** 300% de ATK e Queimadura por 2 rodadas. Cada rodada causa 35% de ATK; contra chefe, cada tic é limitado a 2% da vida máxima dele. |
| Passiva | **Corpo de Borracha:** reduz em 20% o dano de básicos físicos e em 10% o de carregados físicos. Cada vez que essa redução funciona, ganha 10 de carga. Não reduz ultimate. |

**Descrição resumida:** `Resiste a golpes físicos, ganha carga ao ser atingido e acelera seus próximos ataques carregados.`

### Egghead - Ataque, topo de poder - PROPOSTA

**Identidade:** liberdade imprevisível que acumula possibilidades até um golpe
absurdo, mas precisa construir o recurso primeiro.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Punho de Forma Livre:** 120% de ATK e ganha 1 Liberdade. Em crítico, ganha 2 em vez de 1. |
| Carregado | **Ricochete Impossível:** 210% de ATK. Com 3 ou mais Liberdades, ignora 30% da defesa sem consumir cargas. |
| Ultimate | **Impacto que Dobra o Mundo:** 430% de ATK e consome todas as Liberdades. Cada carga consumida acrescenta 12% ao dano final; com 5 cargas, o golpe não pode ser esquivado. |
| Passiva | **Liberdade Total:** máximo de 5 Liberdades. Além da geração do básico, ganha 1 ao sofrer carregado ou ultimate. Uma vez por batalha, ao receber dano fatal com 5 cargas, consome todas, permanece com 1 de vida e ganha imediatamente 100 de carga do carregado. |

**Descrição resumida:** `Acumula Liberdade atacando e sofrendo golpes fortes. A ultimate consome tudo para multiplicar o dano; com carga máxima, também evita uma derrota.`

### Elbaf - Ataque, topo de poder - PROPOSTA

**Identidade:** golpes de gigante que quebram defesa e ficam mais pesados contra
alvos resistentes.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Punho do Guerreiro Gigante:** 125% de ATK. Aplica 1 Peso ao alvo, máximo 4. |
| Carregado | **Martelo de Elbaf:** 225% de ATK. Cada Peso adiciona 20% de ATK à potência e o golpe consome todos os Pesos. Com 4, também quebra escudos antes de causar dano. |
| Ultimate | **Juramento dos Gigantes:** 420% de ATK, ignora 35% da defesa e acrescenta dano igual a 4% da vida máxima do alvo. Contra chefe, esse adicional cai para 1,5%. |
| Passiva | **Força de Elbaf:** contra inimigo com vida máxima maior que a sua, recebe 20% de dano causado e 15% de redução de dano. Contra os demais, recebe 10% de ambos. |

**Descrição resumida:** `Marca o inimigo com Peso, quebra sua proteção e causa dano adicional proporcional ao tamanho do alvo.`

## Esporte

### Box - Ataque, topo de poder - CONFIRMADO

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Jab-Cross:** dois impactos independentes de 55% de ATK. Cada um rola crítico separadamente. |
| Carregado | **Contra-Ataque Perfeito:** ao chegar a 100 de carga, reserva a defesa. O próximo básico recebido causa zero e devolve exatamente o dano final anulado. Consome a carga; não funciona contra carregado ou ultimate. |
| Ultimate | **Golpe do Nocaute Absoluto:** 400% de ATK, crítico máximo garantido de 3x. Cura 30% do dano realmente retirado do HP, limitada a 30% da própria vida máxima. |
| Passiva | **Punhos de Campeão:** multiplica todo multiplicador crítico por 1,5. Os críticos normais de 1,2x, 1,5x e 2x tornam-se 1,8x, 2,25x e 3x. |

**Descrição resumida:** `Seus críticos são mais fortes. Quando o carregado fica pronto, anula e devolve o próximo ataque básico. A ultimate sempre causa o crítico máximo e recupera vida.`

### Capoeira - Ataque/Assassino pendente - PROPOSTA NOVA

**Identidade:** luta em sequência de chão e ar. Não usa o conceito rejeitado de
reduzir precisão; a matemática depende da ordem dos movimentos.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Armada:** 90% de ATK e muda a posição para Baixa. Se já estava em Baixa, causa 120% e muda para Alta. |
| Carregado | **Au Batido:** 180% de ATK. Em posição Baixa, salta sobre a linha de frente e pode escolher a retaguarda; em posição Alta, causa 240% no alvo atual. Depois volta a Neutra. |
| Ultimate | **Sequência da Roda:** três impactos independentes de 85% de ATK. O segundo recebe +25% se o primeiro acertar e o terceiro recebe +50% se os dois anteriores acertarem. Cada impacto pode critar. |
| Passiva | **Jogo de Corpo:** após alternar Baixa e Alta sem errar, ganha 1 Fluxo, máximo 3. Cada Fluxo dá 8% de esquiva e 10% de dano. Errar ou sofrer uma ultimate remove todos; trocar de alvo não remove. |

**Descrição resumida:** `Alterna movimentos baixos e altos. Manter a sequência aumenta dano e esquiva; o carregado muda de função conforme a posição atual.`

### Futebol - Ataque - PROPOSTA

**Identidade:** constrói uma jogada antes da finalização.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Drible de Borracha:** 95% de ATK e ganha 1 Drible, máximo 3. Ser atingido remove 1 Drible. |
| Carregado | **Bicicleta:** 180% de ATK mais 35% de ATK por Drible. Consome todos os Dribles. Com 3, ganha 25% de chance crítica adicional. |
| Ultimate | **Canhão no Ângulo:** 330% de ATK, não pode ser bloqueado e recebe +60% de dano se o alvo estiver abaixo de 30% da vida. |
| Passiva | **Construção da Jogada:** quando um aliado ataca o mesmo alvo escolhido por Futebol, ganha 1 Drible, no máximo uma vez entre os próprios turnos. |

**Descrição resumida:** `Acumula Dribles com ataques coordenados e os converte em uma finalização carregada. A ultimate pune inimigos próximos da derrota.`

### Futebol 2 - Suporte sugerido - PROPOSTA

**Identidade:** armador que cria assistências para o time, diferenciando-se do
Futebol atacante.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Passe em Profundidade:** 85% de ATK e marca o alvo com Passe por 1 rodada. O próximo aliado a atacá-lo ganha 15 de SP. |
| Carregado | **Cruzamento Perfeito:** 150% de ATK e dá Assistência ao aliado com maior ATK: o próximo golpe dele causa +25% de dano. |
| Ultimate | **Jogada Ensaiada:** 220% de ATK. Os dois aliados com maior ATK recebem 20 de SP e Assistência de +20% no próximo golpe. |
| Passiva | **Camisa Dez:** sempre que uma Assistência é consumida, Futebol 2 ganha 15 de carga. Um aliado só pode manter uma Assistência. |

**Descrição resumida:** `Ataca para criar passes. Os aliados que aproveitam suas marcações recebem SP e um golpe fortalecido.`

### Jiu Jitsu - Ataque - PROPOSTA

**Identidade:** fixa um alvo e melhora quanto mais tempo mantém a luta nele.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Entrada de Queda:** 90% de ATK e aplica 1 Pegada ao alvo, máximo 3. Trocar de alvo remove as Pegadas anteriores. |
| Carregado | **Projeção:** 175% de ATK e mais 30% por Pegada. Com 3 Pegadas, consome todas e atordoa por 1 turno. Chefes não são atordoados; perdem 20% de defesa por 2 rodadas. |
| Ultimate | **Finalização:** 260% de ATK mais 35% da vida que já falta ao alvo, limitado a 250% de ATK adicional. Contra chefe, o adicional é limitado a 80% de ATK. |
| Passiva | **Domínio no Clinch:** cada Pegada no alvo faz Luffy receber 8% menos dano dele e ignorar 8% de sua defesa. |

**Descrição resumida:** `Acumula Pegadas ao insistir no mesmo inimigo. Elas fortalecem a queda, reduzem o dano recebido e abrem uma finalização.`

### Muay Thaii - Ataque, topo de poder - PARCIALMENTE CONFIRMADO

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Direto de Aquecimento:** potência-base de 100% multiplicada por `M`. Nome e potência-base ainda são proposta. |
| Carregado | **Cotovelada Ascendente:** potência-base de 165% multiplicada por `M`; recebe 20% de precisão adicional. Nome ainda é proposta. |
| Ultimate | **Joelhada do Último Round:** 360% de ATK multiplicado por `M` e calcula o alvo com apenas 65% da defesa normal. Não consome nem reinicia a sequência. |
| Passiva | **Ritmo do Nak Muay:** `M = 0,25 × 2^H`. `H` aumenta após cada ação ofensiva que acerta, sem limite. Os golpes usam 0,25x, 0,5x, 1x, 2x, 4x e assim por diante. Errar não aumenta; nada reinicia antes do fim da batalha. |

**Descrição resumida:** `Começa fraco e dobra permanentemente o dano após cada golpe bem-sucedido. A ultimate preserva todo o crescimento e ignora parte da defesa.`

### Parkour - Assassino - PROPOSTA

**Identidade:** ganha Embalo enquanto atravessa alvos e perde o recurso quando é
parado.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Impulso na Parede:** 90% de ATK e ganha 1 Embalo, máximo 4. Atacar um alvo diferente do anterior concede 2 em vez de 1. |
| Carregado | **Salto por Cima da Guarda:** escolhe qualquer linha e causa 170% de ATK mais 25% por Embalo. Consome 2 Embalos. |
| Ultimate | **Queda do Telhado:** 300% de ATK mais 15% por Embalo. Contra alvo abaixo de 40% de vida, ignora 40% da defesa. Consome todos. |
| Passiva | **Não Pare:** cada Embalo concede 6% de esquiva e 5% de velocidade. Ser atordoado, bloqueado ou errar remove todos; dano comum não remove. |

**Descrição resumida:** `Constrói Embalo trocando de alvo. Usa esse movimento para atravessar a linha de frente e finalizar inimigos feridos.`

### Taekwondo - Ataque sugerido - PROPOSTA NOVA

**Identidade:** sistema de pontuação por chutes limpos, sem reutilizar a antiga
proposta rejeitada de Abertura de Guarda.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Dollyo Chagi:** 95% de ATK. Acertar sem ser bloqueado concede 1 Ponto, máximo 5. Crítico concede 2. |
| Carregado | **Chute Giratório:** 170% de ATK e consome até 3 Pontos; cada ponto acrescenta 35% de ATK. Com 3, o golpe não pode ser bloqueado. |
| Ultimate | **Chute de Ouro:** 300% de ATK. Com 5 Pontos, consome todos para repetir uma segunda vez com 180% de ATK; são dois golpes separados e ambos podem critar. |
| Passiva | **Placar Perfeito:** cada Ponto guardado concede 5% de chance crítica. Errar remove 2; sofrer dano não remove. |

**Descrição resumida:** `Marca pontos com chutes limpos. Pode gastá-los no carregado para romper bloqueios ou guardar cinco para executar uma segunda finalização.`

### Volei - Assassino - PROPOSTA

**Identidade:** prepara, levanta e corta no terceiro contato, como uma jogada de
vôlei completa.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Recepção:** 85% de ATK e avança o contador de Toques de 0 para 1. O próximo básico com 1 vira Levantamento: 105% e contador 2. |
| Carregado | **Cortada:** 190% de ATK. Com 2 Toques, causa 300%, escolhe qualquer linha e zera o contador. Sem 2, causa o valor normal e não zera. |
| Ultimate | **Saque Viagem:** 315% de ATK, +1% de dano final para cada 1% de vida que falta ao alvo, limitado a +60%. |
| Passiva | **Três Toques:** o contador não expira entre rodadas, mas errar ou ser atordoado zera. Com 2 Toques, recebe 20% de crítico até executar a Cortada. |

**Descrição resumida:** `Completa a sequência recepção, levantamento e cortada. Preparar os dois primeiros contatos libera um ataque à retaguarda muito mais forte.`

## Praia

### Molhado - Controle sugerido - PROPOSTA

**Identidade:** usa água para tornar as ações inimigas menos eficientes, sem ser
uma cópia do suporte Praia.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Espirro Inconveniente:** 90% de ATK e aplica 1 Encharcado, máximo 3. |
| Carregado | **Piso Escorregadio:** 155% de ATK. Cada Encharcado dá 12% de chance de o próximo básico do alvo falhar; depois desse básico, as cargas somem. |
| Ultimate | **Tromba-d'Água:** 250% de ATK e transforma cada Encharcado em -8% de ATK por 2 rodadas, então consome as cargas. |
| Passiva | **Difícil de Segurar:** para cada inimigo Encharcado, ganha 5% de esquiva, até 20%. |

**Descrição resumida:** `Acumula água no inimigo para fazê-lo escorregar ou reduzir seu ataque. Quanto mais alvos molhados, mais difícil Luffy fica de acertar.`

### Praia - Suporte - NÚCLEO CONFIRMADO, COMPLEMENTO PROPOSTO

**Identidade:** marca um alvo para toda a equipe e constrói Maré ao lutar.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Rajada de Água:** 90% de ATK e ganha 1 Maré, máximo 5. Se atacar um alvo Molhado, ganha 2. |
| Carregado | **Mergulho Marcado:** 150% de ATK e aplica Molhado por 2 rodadas. O alvo recebe +15% de dano de todos. Quem o ataca cura 8% do dano realmente causado. |
| Ultimate | **Onda da Tripulação:** 240% de ATK no alvo escolhido. Consome todas as Marés; cada uma dá ao grupo um escudo de 3% da vida máxima e 4 de SP. Com 5, também prolonga Molhado por 1 rodada. |
| Passiva | **Maré Favorável:** sempre que um aliado diferente ataca o alvo Molhado, Praia ganha 1 Maré, no máximo uma vez por ação. Só pode existir uma marca Molhado desse Luffy. |

**Descrição resumida:** `Marca um inimigo para aumentar o dano e curar quem o enfrenta. Ataques da equipe acumulam Maré, convertida pela ultimate em escudo e SP para todos.`

### Praia 2 - Assassino - PROPOSTA

**Identidade:** surfa sobre a sequência de ações para atingir a retaguarda antes
que perca velocidade.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Arrancada na Onda:** 95% de ATK e ganha 1 Velocidade, máximo 4. |
| Carregado | **Aéreo sobre a Guarda:** 175% de ATK e pode escolher retaguarda. Cada Velocidade adiciona 15%; consome 2. |
| Ultimate | **Tubo Perfeito:** 310% de ATK mais 20% por Velocidade. Com 4, não pode ser esquivado. Consome todas. |
| Passiva | **Não Cair da Prancha:** cada Velocidade concede 7% de esquiva. Receber dano remove 1; bloqueio ou atordoamento remove todas. |

**Descrição resumida:** `Acumula velocidade enquanto não é derrubado. Usa a onda para atravessar a frente e multiplicar sua ultimate.`

### Praiaa - Tanque sugerido - PROPOSTA

**Identidade:** alterna descanso e explosão; recebe menos dano quando não foi sua
vez de agir.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Soco Relaxado:** 90% de ATK e ganha 1 Descanso, máximo 3. |
| Carregado | **Levantou da Cadeira:** 170% de ATK mais 40% por Descanso. Consome todos e cura 4% da vida máxima por carga. |
| Ultimate | **Acabou o Sossego:** 280% de ATK e provoca o alvo por 1 turno. Durante a provocação, recebe 35% menos dano desse alvo. |
| Passiva | **Férias Merecidas:** até agir pela primeira vez em cada rodada, recebe 20% menos dano. Cada golpe recebido nesse período concede 1 Descanso. |

**Descrição resumida:** `Descansa enquanto apanha, acumulando força e cura para o próximo carregado. Pode provocar um inimigo e resistir à resposta.`

## Fantasia

### Angelical - Suporte - NÚCLEO CONFIRMADO, KIT PROPOSTO

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Golpe da Graça:** 85% de ATK. Se atingir o alvo com Julgamento, cura o aliado com menor percentual de vida em 4% da vida máxima dele. |
| Carregado | **Selo do Julgamento:** 145% de ATK e marca o alvo por 2 rodadas. Todos causam +20% de dano nele e curam 10% do dano de HP realmente causado. |
| Ultimate | **Queda dos Céus:** 230% de ATK. Renova Julgamento para 2 rodadas e dá ao grupo um escudo de 10% da vida máxima de cada aliado. |
| Passiva | **Asas Protetoras:** enquanto Angelical estiver vivo, aliados recebem 10% menos dano. Não acumula com outra cópia. Quando um aliado cai abaixo de 30% pela primeira vez, a redução dele vira 20% até o fim da rodada. |

**Descrição resumida:** `Marca um inimigo para aumentar o dano e transformar ataques aliados em cura. Enquanto estiver vivo, protege toda a equipe.`

### Astronauta - Controle sugerido - PROPOSTA

**Identidade:** altera a gravidade do alvo para controlar velocidade e posição.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Soco Orbital:** 90% de ATK e aplica 1 Gravidade, máximo 3. |
| Carregado | **Órbita Forçada:** 155% de ATK. Com 2 Gravidades, move o alvo da retaguarda para a frente ou vice-versa e consome 2. Chefes não se movem; recebem -15% de velocidade. |
| Ultimate | **Queda de Meteoro:** 285% de ATK mais 45% por Gravidade, consumindo todas. Com 3, atrasa a próxima ação do alvo em 35%. |
| Passiva | **Baixa Gravidade:** cada Gravidade ativa em campo dá 4% de esquiva e 4% de velocidade, até 20%. |

**Descrição resumida:** `Acumula Gravidade para deslocar inimigos entre as linhas ou atrasar suas ações antes de derrubá-los.`

### Miau - Assassino - PROPOSTA

**Identidade:** vidas extras e contra-ataque rápido, com limite claro para não ser
imortal.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Garra Rápida:** dois impactos independentes de 50% de ATK. Se ambos acertarem, ganha 1 Instinto, máximo 3. |
| Carregado | **Bote Felino:** 175% de ATK mais 30% por Instinto. Pode escolher retaguarda e consome 1. |
| Ultimate | **Nove Arranhões:** nove impactos visuais, mas dano total de 320% de ATK. Cada Instinto acrescenta 20% ao total; consome todos. |
| Passiva | **Nove Vidas:** começa com 3 Vidas. Ao receber dano fatal, consome uma, permanece com 15% da vida máxima e ganha 1 Instinto. Só pode ativar uma vez por rodada. |

**Descrição resumida:** `Ataca rapidamente e guarda três vidas extras. Sobreviver a um golpe fatal prepara um bote mais forte.`

### Monge - Suporte sugerido - PROPOSTA

**Identidade:** disciplina: alterna ataque e proteção para acumular Foco.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Palma Disciplinada:** 85% de ATK e ganha 1 Foco, máximo 5. |
| Carregado | **Círculo de Ki:** 140% de ATK. Consome até 3 Focos; cada um dá ao aliado com menor vida um escudo de 4% da vida máxima e remove 1 efeito negativo comum. |
| Ultimate | **Mente sobre Matéria:** 220% de ATK. Consome todos os Focos; cada um cura toda a equipe em 2,5% da vida máxima e concede 3 de SP. |
| Passiva | **Respiração Serena:** se terminar a rodada sem sofrer dano, ganha 2 Focos. Com 5, fica imune ao próximo controle e perde 2 ao bloqueá-lo. |

**Descrição resumida:** `Acumula Foco atacando ou evitando dano. Converte disciplina em limpeza, escudo, cura e SP para a equipe.`

### Oriental - Assassino - PROPOSTA

**Identidade:** guarda a lâmina e concentra tudo em um único saque.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Bainha Fechada:** 80% de ATK e ganha 1 Concentração, máximo 4. Não pode critar. |
| Carregado | **Saque Instantâneo:** 180% de ATK mais 45% por Concentração. Com 4, crítico garantido; consome todas. |
| Ultimate | **Corte do Horizonte:** 340% de ATK e ignora 10% de defesa por Concentração. Se executar um inimigo, recupera 50 de SP. Consome todas. |
| Passiva | **Um Único Corte:** cada Concentração dá 8% de crítico e 6% de esquiva. Receber carregado ou ultimate remove 2; básicos não removem. |

**Descrição resumida:** `Seus básicos não critam: eles guardam Concentração para um saque carregado ou uma ultimate com grande penetração.`

## Festivo

### Ano Novo Chines - Suporte sugerido - PROPOSTA

**Identidade:** alterna resultados de sorte previsíveis, evitando depender de
aleatoriedade pura.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Estalo da Fortuna:** 90% de ATK e avança a Roda da Sorte: Cura, Crítico, SP, depois reinicia. |
| Carregado | **Dragão da Virada:** 150% de ATK e entrega imediatamente o efeito atual ao aliado com maior ATK: cura 8% da vida, +25% crítico no próximo golpe ou +20 SP. Depois avança a roda. |
| Ultimate | **Festival da Prosperidade:** 210% de ATK e entrega os três efeitos, um para cada aliado que mais precisa: cura ao de menor vida, crítico ao de maior ATK e SP ao de menor SP. |
| Passiva | **Ciclo da Sorte:** os efeitos seguem sempre a ordem visível; não são sorteados. Quando um aliado consome o bônus crítico, Ano Novo ganha 15 de carga. |

**Descrição resumida:** `Gira por três fortunas em ordem conhecida. O carregado entrega a atual; a ultimate distribui cura, crítico e SP de uma vez.`

### Carnaval - Suporte sugerido - PROPOSTA

**Identidade:** mantém o ritmo da equipe; aliados alimentam a bateria ao agir.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Batida do Surdo:** 85% de ATK e gera 1 Batida, máximo 6. |
| Carregado | **Passo de Avenida:** 145% de ATK. Consome 3 Batidas para adiantar em 20% a próxima ação do aliado mais lento e dar +15% de dano a ela. |
| Ultimate | **Desfile da Tripulação:** 200% de ATK e consome todas as Batidas. Cada uma dá a todos +3% de velocidade e +2% de dano por 2 rodadas, máximo 18% e 12%. |
| Passiva | **Não Deixa o Samba Cair:** a primeira ação bem-sucedida de cada aliado por rodada gera 1 Batida. Se um aliado for atordoado, perde 2. |

**Descrição resumida:** `As ações da equipe alimentam a bateria. O ritmo pode acelerar um aliado específico ou fortalecer toda a tripulação.`

### Natal - Suporte - NÚCLEO CONFIRMADO, KIT PROPOSTO

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Soco Embrulhado:** 90% de ATK e adiciona 1 ponto ao Saco de Presentes. |
| Carregado | **Entrega Expressa:** 150% de ATK e adiciona 2 pontos. |
| Ultimate | **Trenó Impossível:** 230% de ATK e adiciona 2 pontos. Depois, entrega imediatamente um presente adicional sem zerar pontos que sobrarem. |
| Passiva | **Saco de Presentes:** ao chegar a 3 pontos, subtrai 3 e dá ao aliado com menor percentual de vida escudo de 12% da vida máxima e 15 SP. Pode ativar mais de uma vez na mesma ação se houver pontos suficientes. |

**Descrição resumida:** `Conquista presentes atacando. A cada três pontos, protege o aliado mais ferido e recarrega sua ultimate.`

## Gastronomia

### Doceria - Suporte - NÚCLEO PARCIALMENTE APROVADO, COMPLEMENTO PROPOSTO

**Identidade:** não guarda apenas curas iguais. Produz três sabores em ordem e
permite que a ultimate monte uma combinação.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Soco de Açúcar:** 85% de ATK e produz a próxima Porção do ciclo: Morango, Chocolate, Café; máximo 5 porções. |
| Carregado | **Receita Dupla:** 145% de ATK e produz as próximas 2 Porções do ciclo. Se o estoque estiver cheio, transforma a mais antiga em Porção Especial. |
| Ultimate | **Banquete da Tripulação:** 210% de ATK e serve até 3 Porções, uma para cada aliado que melhor aproveita o sabor. Morango cura 8% da vida máxima; Chocolate dá escudo de 10%; Café dá 20 SP. Porção Especial concede os três efeitos com 60% do valor. |
| Passiva | **Vitrine de Emergência:** quando um aliado termina uma ação abaixo de 45% de vida, consome automaticamente um Morango e cura 8%. Se não houver Morango, pode consumir qualquer Porção para curar 4%. Máximo uma ativação por aliado a cada rodada. |

**Combinações da ultimate:** dois sabores iguais aumentam esse efeito em 50%; três
sabores diferentes dão também +10% de dano ao grupo por 2 rodadas. Assim, a ordem
de produção e o momento de usar a ultimate importam.

**Descrição resumida:** `Produz Morango, Chocolate e Café em ordem. Sirva-os para curar, proteger ou dar SP; receitas repetidas intensificam um efeito e receitas variadas fortalecem o grupo.`

## Escolar e casual

### Escola - Suporte sugerido - PROPOSTA

**Identidade:** estuda o último golpe inimigo e ensina a equipe a responder.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Teste Surpresa:** 85% de ATK e ganha 1 Nota, máximo 5. Se atingir o último inimigo que agiu, ganha 2. |
| Carregado | **Lição Aprendida:** 145% de ATK e consome 3 Notas. A equipe recebe 20% menos dano da categoria usada por último pelo alvo: básico, carregado ou ultimate, por 2 rodadas. |
| Ultimate | **Aula de Recuperação:** 200% de ATK e consome todas as Notas. Cada Nota cura 2% da vida máxima da equipe e dá 3 SP. |
| Passiva | **Aluno que Aprende Apanhando:** registra a categoria de cada ataque recebido. A primeira repetição da mesma categoria em cada rodada causa 15% menos dano e concede 1 Nota. |

**Descrição resumida:** `Estuda ataques repetidos, acumula Notas e ensina a equipe a resistir à categoria usada pelo inimigo.`

### Urbano - Assassino - PROPOSTA

**Identidade:** escolhe uma presa isolada e cresce enquanto ninguém interfere.

| Tipo | Habilidade e matemática |
|---|---|
| Básico | **Direto de Rua:** 100% de ATK e aplica 1 Pressão, máximo 3. Trocar de alvo remove todas. |
| Carregado | **Encurralado no Beco:** 180% de ATK mais 30% por Pressão. Se o alvo não recebeu escudo nem cura desde o turno anterior, ignora 30% da defesa. |
| Ultimate | **Acerto de Contas:** 320% de ATK. Cada Pressão acrescenta 12% da vida que falta ao alvo, limitado a 90% de ATK por carga. Consome todas. |
| Passiva | **Sem Testemunhas:** contra inimigo sem aliados vivos na mesma linha, ganha 20% de crítico e 15% de dano. Cura ou escudo recebido pelo alvo remove 1 Pressão. |

**Descrição resumida:** `Persegue uma única presa e acumula Pressão. Alvos isolados ou sem proteção sofrem penetração e uma finalização mais forte.`

## Situação das decisões

- **Confirmado integralmente:** Box.
- **Núcleo confirmado:** Muay Thaii, Angelical e Natal.
- **Núcleo confirmado, complemento pendente:** Praia; este documento acrescenta
  Maré para nova avaliação.
- **Núcleo parcialmente aprovado:** Doceria; este documento acrescenta sabores
  e combinações para nova avaliação.
- **Nova proposta após rejeição:** Capoeira e Taekwondo.
- **Demais kits:** propostas ainda não aprovadas.
- **Classe conflitante:** Capoeira continua listado como Ataque e Assassino até
  o usuário escolher uma das duas funções ou aprovar o formato híbrido.

## Decisões posteriores confirmadas

Esta seção é a fonte mais recente. Quando houver conflito com uma proposta
anterior deste documento, prevalece a decisão registrada abaixo.

### Elbaf - CONFIRMADO

- Classe Ataque e integrante do grupo de maior poder.
- Básico: 100% do ATK. A cada terceiro básico consecutivo no mesmo alvo, causa
  adicionalmente 12% da vida máxima dele como dano verdadeiro. Trocar de alvo
  reinicia a contagem.
- Ultimate: 300% do ATK mais 18% da vida máxima do alvo e 30% de defesa ignorada.
- Não existem Pesos ou tratamento especial contra chefes.

### Capoeira - CONFIRMADO

- Básico alterna automaticamente um golpe baixo de 90% e um golpe alto de 125%.
- Ultimate começa com um golpe garantido de 180%. Golpes adicionais de 90% usam,
  em ordem, chances de 85%, 65%, 45%, 25% e 10%. Cada golpe pode critar sozinho.

### Jiu Jitsu - CONFIRMADO

- Básico: 80% do ATK de Luffy mais 35% do ATK do alvo.
- Ultimate Chave de Braço: 220% do ATK de Luffy mais 100% do ATK do alvo. O
  próximo ataque do inimigo causa 50% menos dano e metade do dano impedido volta
  ao próprio atacante. Expira depois desse ataque ou após duas rodadas.

### Parkour - CONFIRMADO

- Básico: 100% do ATK e 25% de esquiva contra o próximo ataque recebido, até a
  próxima ação de Parkour.
- Ultimate: 300% do ATK mais até 150% conforme a vida perdida pelo alvo. Ao
  executar, recupera o SP e recebe nova ação. A potência-base dos resets passa
  por 300%, 240%, 180% e 150%, permanecendo em 150% nos seguintes.
- Passiva: +30% de dano contra Suporte e Skill; contra essas classes abaixo de
  50% de vida, o bônus sobe para 45%.

### Futebol - NÚCLEO CONFIRMADO

- Existirá apenas uma versão de Futebol; Futebol 2 será removido futuramente.
- Básico usa 80% do ATK de Luffy mais 20% do ATK do aliado vivo mais forte.
- Ultimate fica mais forte para cada aliado vivo. Os coeficientes finais ainda
  não foram confirmados.

### Taekwondo - CONFIRMADO

- Básico genérico: Chute Frontal, 100% do ATK, sem efeito adicional.
- Ultimate custa 150 SP, causa 250% do ATK e permite trocar o alvo de posição
  com outro inimigo ou movê-lo para um espaço vazio da formação.

### Volei - CONFIRMADO

- Todo dano ignora escudos e atinge diretamente a vida; o escudo permanece para
  proteger contra outros personagens.
- Básico: 100% do ATK diretamente na vida.
- Ultimate: ricochetes em inimigos diferentes com 220%, 175%, 140%, 110%, 90%
  e 70% do ATK, priorizando maior SP. Depois retorna ao primeiro alvo com uma
  cortada de 180%. Todos os impactos ignoram escudo.

### Ano Novo Chines - CONFIRMADO

- Classe Suporte.
- Básico: 85% do ATK e 10 SP para o aliado com menos SP.
- O carregado só é consumido se existir um aliado com efeito negativo. Remove
  esse efeito do aliado e aplica o mesmo efeito no inimigo escolhido pelo ataque.
  Se ninguém estiver afetado, a carga permanece guardada.
- Ultimate Festival da Prosperidade: 180% do ATK; todos os aliados recebem cura
  de 10% da vida máxima, 15 SP e escudo de 8% da vida máxima.
- Passiva Vida Nova: na primeira vez que cada aliado cai abaixo de 50% da vida,
  remove um efeito negativo e cura 8% da vida máxima. Uma vez por aliado.

### Astronauta - PARCIALMENTE CONFIRMADO

- Classe Skill e identidade de controle gravitacional, sem foco em dano.
- Em vez de atrasar a fila de ações, seu controle básico aumenta em 25 SP o
  custo da próxima ultimate do alvo. O aumento termina quando ela for usada.
- Ultimate aprovada: não causa dano; o alvo perde a próxima ação e 25 SP, e os
  demais inimigos têm suas próximas ações atrasadas em 20%.
- Não existe tratamento especial contra chefes.

### Carnaval - CONFIRMADO

- Classe Suporte.
- Básico: 85% do ATK e adianta em 10% o aliado mais atrasado.
- Carregado: 140% e adianta esse aliado em 25%; se ele for Suporte, adianta 15%.
- Ultimate: 180% do ATK, adianta todos os aliados em 30%, concede +15% de dano
  por duas rodadas e impede redução de velocidade por uma rodada.
- Passiva: a cada três ações bem-sucedidas da equipe, todos ganham 8 SP e o
  aliado mais ferido cura 5% da vida máxima.

### Monge - PARCIALMENTE CONFIRMADO

- Classe Tank.
- O conceito de Meditação está aprovado: o carregado não causa dano, cura 15%
  da vida máxima e concede 40% de redução de dano até a próxima ação.
- Monge não pode sofrer efeitos negativos.
- Básico, ultimate e demais números continuam pendentes de aprovação.

### Praiaa - CONFIRMADO COMO TIER BAIXO

- Classe Ataque. Não será Tank nem personagem de tier alto.
- Básico: Soco de Férias, 100% do ATK.
- Carregado: Chute de Areia, 150% do ATK.
- Ultimate: Onda de Impacto, 240% do ATK.
- Passiva simples: +8% de dano enquanto estiver acima de 70% da vida.

### Sem kit definido

- **Escola:** a proposta anterior foi rejeitada. Skill e ultimate não definidas.
- **Molhado:** a proposta anterior foi rejeitada. Skill e ultimate não definidas.

### Regra de chefes

Chefes não recebem exceções de habilidade ou fórmulas próprias. Eles seguem as
mesmas regras dos demais personagens e se diferenciam somente por atributos,
principalmente vida e dano maiores.
