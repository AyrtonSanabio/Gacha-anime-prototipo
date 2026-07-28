# Kits aprovados da Nami

Este documento registra apenas decisões criativas aprovadas. Ele não representa
implementação no jogo. Todas as Namis pertencem somente às classes Skill ou
Suporte.

## Regras de elenco

- `nami_hallowen2.png` foi descartada; somente `nami_hallowen.png` será usada.
- `nami_devil2.png` foi descartada; somente `nami_devil.png` será usada.
- `nami_maga.png` foi descartada; somente `nami_magaa.png` será usada.
- Halloween, Devil e Verão formam o grupo de Namis mais fortes.

## Nami Original - Skill, tier baixo

- Básico: 90% do ATK.
- Carregado: 150% do ATK e -10% de ATK no alvo por uma rodada.
- Ultimate: 230% do ATK em todos os inimigos.
- Passiva: +10% de precisão.

## Nami Alice - Skill

### Ultimate: Regras da Rainha

- Custa 130 SP e cria o País das Maravilhas por uma rodada.
- Inimigos só podem usar ataques básicos.
- Carregados ficam guardados com a carga atual.
- Ultimates ficam guardadas com o SP atual.
- Nenhum recurso bloqueado é consumido.
- Passivas continuam funcionando.
- Além da rodada de bloqueio, todos os inimigos causam 10% menos dano durante
  dois turnos.

### Passiva: Ordem da Rainha

Sempre que um inimigo impedido de usar carregado ou ultimate executa um básico
no lugar, Alice recebe 10 SP. Máximo de uma ativação por inimigo durante cada
País das Maravilhas.

## Nami Bruxa - Skill

### Carregado: Feitiço Invertido

- Causa 140% do ATK.
- O próximo buff recebido pelo alvo é invertido: bônus de ATK, defesa ou crítico
  vira redução equivalente; um escudo vira dano no valor que protegeria.
- Cura não é invertida.

### Ultimate: Grande Maldição

- Durante duas rodadas, os três primeiros buffs aplicados na equipe inimiga são
  invertidos. O efeito termina após inverter três buffs.
- Durante o turno em que a ultimate é conjurada, bônus numéricos de atributos
  recebidos pelos aliados ficam mais fortes. Duração, cura, escudo e SP não são
  ampliados por esse efeito. A porcentagem adicional ainda será definida.

## Nami Cantora - Suporte

### Ultimate: Cover Perfeito

- Custa 80 SP.
- Escolhe aleatoriamente um aliado vivo e repete a ultimate dele com 70% de
  eficácia, sem consumir o SP do aliado.
- Dano, cura, escudo e recursos são multiplicados por 0,70.
- Ressurreição usa 70% da vida que recuperaria normalmente.
- Execução usa 70% do limiar original.
- Controle possui 70% de chance de funcionar; a duração permanece inteira.

### Passiva: Repertório Rápido

Cantora gera 25% mais SP com seus ataques.

## Nami Devil - Skill

### Carregado: Contrato de Sangue

- Causa 140% do ATK e aplica um contrato por duas rodadas.
- Usar carregado custa ao alvo 10% da vida máxima.
- Usar ultimate custa ao alvo 20% da vida máxima.
- A habilidade acontece normalmente depois do pagamento.

### Ultimate: Pacto Infernal

- Custa 120 SP e aplica o contrato a toda a equipe inimiga por uma rodada.
- Cada carregado custa 8% da vida máxima do usuário.
- Cada ultimate custa 15% da vida máxima do usuário.
- A vida é cobrada antes; se o pagamento matar, a habilidade não acontece.

### Passiva: Cobrança da Alma

Quando um inimigo paga vida por um contrato, Devil cura 20% da vida paga e
recebe 10 SP. Máximo de uma ativação por ação inimiga.

## Nami Halloween - Skill, topo de poder

### Básico: Travessura

Causa 90% do ATK e possui 30% de chance de fazer o próximo básico do alvo atingir
um aliado dele.

### Carregado: Fantasma no Espelho

Causa 150% e garante confusão na próxima ação individual do alvo. Básico,
carregado ou ultimate de alvo único atinge um aliado do próprio atacante;
ultimates coletivas funcionam normalmente.

### Ultimate: Casa Mal-Assombrada

- Custa 150 SP e dura uma rodada.
- Todos os básicos e carregados inimigos atingem a própria equipe.
- O atacante nunca pode atingir a si mesmo.
- Ultimates funcionam normalmente.

### Passiva: Alimentar o Medo

Quando um inimigo causa dano na própria equipe, Halloween recebe 10 SP e cura 5%
da vida máxima. Uma ação com vários impactos ativa apenas uma vez.

## Nami Hora do Chá - Suporte

### Passiva: Compartilhar a Mesa

Quando um inimigo recebe cura, o aliado de Nami com menor percentual de vida
recebe 50% daquele valor. A cura inimiga não é reduzida. Máximo de uma ativação
por ação.

### Carregado: Chá Restaurador

- Só é consumido se existir aliado abaixo de 60% da vida.
- Cura o aliado mais ferido em 12% da vida máxima e remove um efeito negativo.
- Se ninguém precisar, a carga permanece em 100.

### Ultimate: Banquete de Recuperação

- Deve custar menos que o padrão de 100 SP. O valor inicial sugerido é 80 SP,
  mas o custo exato ainda será confirmado.
- Durante duas rodadas, toda cura inimiga também cura a equipe de Nami em 30%
  do valor, dividido igualmente entre os aliados vivos.

## Nami Magaa - Skill

### Carregado: Feitiço de Fraqueza

- Causa 140% do ATK.
- Tank perde 25% da defesa por duas rodadas.
- Ataque causa 25% menos dano por duas rodadas.
- Assassino não pode critar por duas rodadas.
- Skill perde o próximo efeito negativo que tentaria aplicar.
- Suporte perde a próxima cura ou escudo.

### Ultimate: Círculo de Supressão

- Causa 180% em todos os inimigos por uma rodada.
- Tanks não podem provocar nem proteger aliados.
- Ataques perdem 20% de dano.
- Assassinos precisam respeitar a linha de frente.
- Skills não aplicam efeitos negativos.
- Suportes curam e protegem 40% menos.

**Risco técnico:** conceito aprovado, mas a interação específica com cada classe
pode exigir muitas exceções. Antes de implementar, deve ser feito um protótipo
isolado. Se a solução ficar frágil ou propensa a bugs, o kit será redesenhado.

## Nami Verão - Skill, topo de poder

### Básico: Insolação

Causa 100% do ATK e o alvo recebe 25% menos SP de todas as fontes até sua próxima
ação.

### Carregado: Onda de Calor

Causa 170%; durante uma rodada, o alvo não ganha SP nem carga e recebe 40% menos
cura.

### Ultimate: Verão Escaldante

- Causa 220% em toda a equipe inimiga.
- Por duas rodadas, inimigos recebem 50% menos SP, 50% menos carga, 30% menos
  cura e criam escudos 30% menores.

### Passiva: Exaustão pelo Calor

Inimigos com 30 SP ou mais causam 15% menos dano.

## Sem kit definido

- **Nami Praia:** a proposta de trocar posições foi rejeitada. Habilidades ainda
  não definidas.
- **Nami Professora:** a proposta anterior foi rejeitada. Habilidades ainda não
  definidas.
