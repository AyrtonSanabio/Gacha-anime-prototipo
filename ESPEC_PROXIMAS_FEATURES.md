# Espec — próximas features (anotado 2026-07-10)

> STATUS: ✅ **IMPLEMENTADO (madrugada de 2026-07-10, 9 etapas).** Harness
> 33/33 cenas OK. Desvios honestos: mochila usa paginação por setas no lugar
> de scroll por arrasto (testar ao vivo antes); edição de nome/código usa
> teclado NA TELA próprio (sem IME nativo). Pendências do usuário: prints pra
> ajuste fino, classes corretas dos 86 (remap é aleatório seed 20260710),
> pastas de arte de Naruto/DBZ/JJK (`import_cast.py --anime "Naruto" --src
> <pasta>`).

---

## 1. Recruit multi-banner por anime (foto ref. 1 — tela de taverna, One Piece)

- Ao clicar **Recruit**: escolher **qual anime roletar**. Banners:
  **One Piece, Naruto, Dragon Ball, Jujutsu Kaisen**.
- Dentro do banner (layout da foto 1):
  - Cards GRANDES de personagem em pé, levemente inclinados, lado a lado (4 na foto).
  - Cada card tem uma **placa de classe** na base (na foto: AGI/VIT/STR/DEX com
    cor própria; no nosso jogo são **3 classes: atk, def, skill**).
  - O jogador pode **escolher roletar por classe** (só atk / só def / só skill)
    **ou qualquer classe**.
  - Card selecionado: moldura dourada + **glow/fogo** ao redor (destaque).
  - Topo: 2 moedas específicas de recruit (na foto: **barril** e **poção**) com
    contadores — sugerem tickets de recruit como ITENS, não diamante direto.
  - Botões embaixo: **Recruit x1** (custa 1 barril) e **Recruit x10** (custa 10).
  - Canto sup-direito: botões **i** e **?** (info/ajuda das taxas).
  - Coluna esquerda: atalhos/ícones das moedas do banner.
  - Fundo: cenário temático escuro (taverna) com vinheta.

## 2. Profile (foto ref. 2 — painel "Info" em pergaminho)

Botão Profile (hub, sob o avatar) abre painel central estilo pergaminho com:
- **Foto de perfil** + botão **Change** (trocar avatar).
- **Name**: editável (ícone de lápis).
- **Account ID**: visível, somente leitura (número longo persistente).
- **Settings**: a partir de agora as Configurações **abrem por aqui**.
- **Redeem code**: opção de resgatar código.
- **Switch account**: trocar de conta.
- Personagem full-body em pé à esquerda do painel (com botão Change embaixo,
  na foto — o boneco 3D é o avatar da conta).
- (A foto também tem Gender/Clan/Honor/medalhas/Contact GM/Q&A/Bonus — o usuário
  NÃO listou esses; não fazer sem pedido.)

## 3. Tela de upar personagem (foto ref. 3 — estilo jogo de Naruto)

Redesenho da CharacterDetailScene:
- Personagem **full-body grande** no centro-esquerda.
- **Quadrados de equipamento AO REDOR do personagem** (na foto: 4 slots ativos
  + 2 com cadeado, dispostos em volta do corpo, com glow laranja).
- **PWR** (poder) embaixo do personagem.
- Painel DIREITO:
  - Badge de raridade (SSR) + **Nome do personagem** + **Level**.
  - **Stats: HP, ATK e DEF** (linhas com ícone + valor).
  - **Skills em UMA LINHA com 3 ícones** (com Lv. de cada).
  - Embaixo: **custo pra upar** — ícones dos ITENS necessários com
    "quantia-que-tenho/quantia-que-precisa" (ex: 1052K/20K · 16K/9447 · 38/250).
- Coluna lateral direita de abas na foto (Upgrade / F.Jutsu / Potential /
  Collocation / Secret Book) — mapear pras nossas ações (Nível+/Estrela+/Pedras)?
  **Aguardar instruções.**

## 4. Disassemble (foto ref. 4 — destruir personagens por recursos)

- Painel ESQUERDO "DISASSEMBLE":
  - Até 8 slots de seleção (4 preenchidos + 4 vazios com "+" na foto).
  - Botão **Quick select** (auto-seleção).
  - Botão **Disassembles** (executa a destruição).
  - Botão lupa (busca).
- Painel DIREITO: grade dos personagens possuídos com contador (22/62 na foto),
  **check verde** sobre os selecionados, estrelas visíveis nos cards.
- Filtros embaixo da grade: por **estrelas (1..5)** e por **classe** (fileira
  de ícones redondos).
- Troca: destruir personagens → **recursos** (o quê exatamente render: definir).

## 5. Galeria/codex de personagens (foto ref. 5 — cards grandes por raridade)

- **Aba dedicada só pra visualizar os personagens do jogo.**
- Cards grandes com a arte, nome, LV e estrelas embaixo.
- **Borda por raridade**: mais raros (SSS) = borda **laranja/dourada**; raridades
  inferiores = outras cores (SS = roxo na foto). Badge de raridade (SSS/SS) no
  canto sup-esquerdo do card + losangos no topo.
- **Filtros em placas verticais** por categoria de personagem:
  na foto ficam à esquerda (ALL/Tank/Warrior/Assassin/Support);
  o usuário quer **INVERTIDO: placas do lado DIREITO**.
- Categorias citadas pelo usuário: **tank, atk, defesa, assassino, suporte**
  (5 categorias — ver pergunta aberta #2).

---

# Lote 2 de instruções (fotos 6-10, anotado 2026-07-10)

> **REGRA NOVA DO USUÁRIO (obrigatória, vale pra TUDO daqui em diante):**
> antes de mexer em qualquer coisa, analisar a foto de referência fazendo
> **proporção de onde está cada elemento** (frações x/y da tela) e implementar
> o mais próximo possível da referência. As medições abaixo foram feitas na
> hora da anotação porque as imagens se perdem entre sessões — na implementação,
> seguir estes números (fração × 960×640).

## 1-b. ADENDO ao Recruit: 2 tipos de recruit DENTRO de cada banner (foto 6)

Cada banner de anime tem **2 pools lado a lado** pra pessoa escolher (na foto:
"Pirate" à esquerda, "Great Pirate" à direita — normal vs premium), tela
dividida **azul (esq) / vermelho (dir)** com divisão diagonal.

Proporções (fração da área do jogo):
- Voltar: (0.05, 0.10). Botão "?": (0.945, 0.10).
- 3 moedas no topo: caneca (0.30), barril (0.52), diamante (0.74), y=0.10,
  placas ~0.17 de largura.
- **Barra de pity** central: (0.50, 0.21), largura ~0.33, caveira à esquerda,
  texto "580/1000", botão (i) verde à direita (0.68) — liga com nosso sistema
  de pity (luck 1200).
- Placas de nome dos pools: "Pirate" (0.27, 0.30) e "Great Pirate" (0.73, 0.30).
- Arte esq: x 0.10–0.42, y 0.32–0.90. Arte dir (maior/épica): x 0.55–0.95,
  y 0.25–0.92.
- Botões (y=0.925, ~0.145×0.055): Free esq (0.20), Recruit x10 esq (0.36, badge
  "10" do barril), Free dir (0.615), Recruit x10 dir (0.775).
- Cada pool tem 1 tentativa **Free** (por dia?) + x10 pago.

## 6. Loja temporária "Belly Market" (foto 7)

Modal que **aparece de tempos em tempos** sobre o hub oferecendo:
**1 item grátis + 2 compráveis** (na foto: 54720 moedas Free / 109440 por
20 diamantes / 218880 por 50 diamantes — quantia dobra a cada tier).

Proporções:
- Painel: x 0.12–0.93, y 0.24–0.86 (moldura madeira/corda).
- Título "Belly Market": (0.615, 0.30). X laranja de fechar: (0.925, 0.265).
- Arte grande de personagem à ESQUERDA vazando o painel: x 0.13–0.44, y 0.28–0.82.
- 3 cards de oferta: centros x 0.475 / 0.645 / 0.825, y 0.53; card ~0.145×0.28;
  topo do card = pergaminho com a QUANTIA; centro = arte (pilha de moedas /
  saco de ouro / baú).
- Botões sob os cards (y 0.735): "Free" / "20 Buy" / "50 Buy" (preço com ícone
  de diamante).

## 7. Daily login 7 dias com PERSONAGEM GARANTIDO no dia 7 (foto 8)

Substitui/upgrada o login diário atual (EventsScene/DailyLogin.lua já fazem
1 resgate/dia por data real — reusar a lógica, trocar a APRESENTAÇÃO e a
recompensa final):
- Header com arte do personagem em destaque + texto "7-DAY BONUS FOR FREE
  FULL POWER <NOME>" (y ~0.28–0.35). Botão "View" (olho) em (0.80, 0.22);
  X em (0.93, 0.17).
- Cards de dia em 2 fileiras: Day 1–4 (y 0.475), Day 5–7 (y 0.61); card
  ~0.19×0.115, x inicial 0.14, passo 0.235. **Dia atual = card DOURADO,
  futuros = AZUL, Day 7 mostra o PERSONAGEM (garantido)**.
- Preview do dia: rótulo "Day N" + fileira de recompensas com quantidade
  (y 0.775, x 0.28/0.46/0.63).
- Botão **Collect** dourado: (0.5, 0.90).
- No dia 7 o jogador GANHA o personagem do banner (grant via CharacterData).

## 8. Reveal de personagem de tier alto (foto 9)

Quando ganhar um personagem dos **tiers mais altos** na roleta, mostrar tela
de revelação amplificada, **bem chamativa e COM SOM**:
- Fundo = tela do recruit fortemente escurecida (dim).
- Arte do personagem AMPLIFICADA no centro: x 0.15–0.75, y 0.10–0.85.
- **Letra do tier** (ex. "S") dourada e GRANDE no meio: (0.47, 0.66).
- Placa laranja com NOME + ícone da classe à esquerda: (0.50, 0.79), ~0.23 larg.
- **Estrelas** douradas sob a placa: y 0.845.
- Efeitos: explosão de luz atrás, faíscas/estrelas vermelhas espalhadas.
- **SOM chamativo** no reveal (sfx dedicado — conferir sounds/ disponíveis).

## 9. Inventário redesenhado (foto 10) — diferenças vs InventoryScene atual

O que JÁ BATE (manter): 3 colunas (detalhe esq / grade centro / filtros dir),
borda por raridade + badge de quantidade, borda dourada no selecionado,
Vender/Usar.

O que MUDA (anotado da foto):
1. **Título**: placa "Backpack" com caveira no TOPO-ESQUERDO (0.12, 0.115) —
   hoje é texto "BAG" centralizado.
2. **Recursos no topo** (hoje não tem): moeda (0.42), energia (0.61),
   diamante (0.77), cada um com "+". **X vermelho** de fechar em (0.955, 0.115)
   em vez de seta de voltar à esquerda.
3. **Painel de detalhe** vira painel PERGAMINHO fechado: x 0.085–0.385,
   y 0.235–0.935; nome do item COLORIDO pela raridade no topo (0.24, 0.28),
   ícone (0.13, 0.32), "Own: N" (0.155, 0.42), **DESCRIÇÃO/flavor text**
   (y 0.46–0.55 — hoje o painel NÃO mostra descrição; itens precisam ganhar
   flavor, ex. "Increase 100 of Stamina after use. I will fight for another
   10,000 years."), botões **Sell** (0.155, 0.89) e **Use** (0.285, 0.89)
   NA BASE DO PAINEL (hoje ficam soltos no rodapé da tela).
4. **Grade**: x 0.40–0.79, 4 colunas, célula ~0.088 de largura; molduras
   ORNAMENTADAS por raridade (moldura rica, não linha de 1px); **scroll
   vertical** em vez de paginação por setas; seta de ORDENAÇÃO embaixo
   (0.585, 0.945) com dica "toque na seta pra escolher a ordem".
5. **Filtros**: placas de MADEIRA penduradas em CORRENTES à direita
   (x ~0.86, de y 0.22 a 0.85, passo ~0.105) com TEXTO (hoje são ícones de
   item) — usar nossas categorias (Todos/Comida/Pedras/Stamina/XP/Artefatos).
6. Toast de venda: painel claro translúcido central ("Sell successfully!").

---

## Perguntas — RESPONDIDAS pelo usuário em 2026-07-10 (1-6)

1. **Arte de Naruto/Dragon Ball/JJK**: ✅ **o usuário vai FORNECER as imagens.**
   Pedido: "monte somente a estrutura por enquanto" → **FEITO (2026-07-10)**:
   - `app/logic/animes.lua` = registro dos 4 animes (nome/slug/idBase/módulo).
   - Roster dividido por anime: `roster_one_piece.lua` (86, ids 1-86 intactos →
     saves compatíveis) + `roster_data.lua` virou AGREGADOR (soma os rosters
     existentes; módulo ausente = anime sem elenco ainda, ignorado via pcall).
   - `CharacterData`: `M.ANIMES` + `M.byAnime(nome)` + campo `anime` em toda
     entrada.
   - `tools/import_cast.py` agora importa POR ANIME: quando a arte chegar,
     `python import_cast.py --anime "Naruto" --src <pasta>` gera
     roster_naruto.lua (ids 1001+) e assets `char_naruto_NNN.png` sem tocar
     nos outros animes.
2. **Classes**: ✅ **EXPANDIR pra 5** (tank/atk/defesa/assassino/suporte).
   Registro `M.CLASSES` criado no CharacterData. **PENDENTE de instrução:**
   como remapear os 86 atuais (hoje atk/def/skill) e qual a nova relação de
   vantagem em batalha (o triângulo atk>skill>def>atk não cobre 5).
3. **Disassemble**: ✅ **rende 70% de TUDO que a pessoa gastou pra upar** o
   personagem. Implicação estrutural: Progression precisa passar a RASTREAR o
   gasto acumulado por personagem (moedas/potes/pedras/shards) a partir de
   agora — sem isso não tem como calcular os 70%. (Sub-pergunta ainda aberta:
   proteger quem está na formação ativa?)
4. **Settings**: ✅ **tirar a engrenagem do hub; tudo pelo Profile.**
5. **Switch account** = slots de save locais? **AINDA SEM RESPOSTA.**
6. **Galeria**: ✅ **mostra TODO o elenco do jogo** (codex) **+ filtro por
   ANIME** (além do filtro por classe já anotado).
7. **Recruit Free**: ✅ **1x a cada 2 HORAS por pool** (timer real os.time,
   persistido por pool).
8. **Belly Market**: ✅ **renova de MEIA EM MEIA HORA** (relógio real).
9. **Daily login novo**: ✅ **evento SEMANAL rotativo** — cada semana um
   personagem diferente. **Primeiro MÊS da conta**: personagem COMPLETO por
   semana, e na última semana do mês o de **tier mais alto**. **Depois do 1º
   mês**: apenas FRAGMENTOS de personagem, em quantidades reduzidas.
   Implicação estrutural: registrar a data de criação da conta no save.
10. **Reveal**: raridades — ver pergunta I1 do questionário final (padrão:
    2 raridades mais altas, com efeito/som mais forte na máxima).

---

# QUESTIONÁRIO FINAL (2026-07-10, antes da implementação noturna)

> Usuário vai dormir. Regra combinada: ele responde o que quiser; **toda
> pergunta sem resposta usa o PADRÃO indicado** e a implementação segue sem
> pedir permissão/interação.

**A. Classes (5) — ✅ RESPONDIDO (última mensagem antes de dormir)**
- Classes FINAIS: **tank, atk, skill/magia, assassino, suporte** (o usuário
  trocou "defesa" por "skill/magia").
- A2. Pentágono refeito "de forma que faça sentido" (aprovado fazer assim):
  **tank > assassino > skill > atk > suporte > tank**
  (armadura bloqueia adagas; assassino mata o conjurador; magia derrete o
  guerreiro sem resistência mágica; dano bruto esmaga o suporte frágil; cura
  vence o tank por atrito). Mesmos +25%/-20% atuais.
- A1. Remapeamento dos 86: **ALEATÓRIO** (determinístico por seed pra ser
  estável) — depois o usuário vai ditar manualmente a classe de cada um.
- A3. Ícones: **pode gerar** (tank + assassino + suporte novos; atk/skill
  reusam os atuais).
- "**Comece a programar**" → implementação noturna autônoma iniciada;
  perguntas sem resposta = PADRÃO do questionário.

**B. Recruit**
- B1. Custos: PADRÃO = pool normal roda com MOEDA (barril visual), pool
  premium com DIAMANTE (poção visual); x10 = 10x o preço; Free a cada 2h.
- B2. Diferença dos pools: PADRÃO = premium tem o dobro de chance de
  Azul/Roxo; normal não dá Roxo.
- B3. Pity: PADRÃO = o sistema atual (luck 1200, hard 5) só no pool premium.
- B4. Animes sem arte: PADRÃO = banner aparece com cadeado "elenco em breve".
- B5. Roleta filtrada por classe: PADRÃO = mesmo custo da normal.

**C. Profile**
- C1. Nome: PADRÃO = até 16 caracteres, troca grátis.
- C2. Foto de perfil: PADRÃO = escolher entre retratos dos personagens
  POSSUÍDOS.
- C3. Account ID: PADRÃO = número de 16 dígitos gerado uma vez e persistido.
- C4. Códigos de resgate: PADRÃO = arquivo de dados redeem_codes.lua com
  códigos de exemplo (editável pelo usuário sem tocar em código).
- C5. Switch account: PADRÃO = 3 slots de save locais.

**D. Tela de upar (CharacterDetail)**
- D1. Equipamento ao redor: PADRÃO = 4 slots por personagem usando os
  ARTEFATOS do inventário (equipar/desequipar), 2 slots com cadeado
  ("em breve").
- D2. 3ª skill da linha: PADRÃO = normal + ultimate + passiva gerada
  deterministicamente.

**E. Disassemble (70%)**
- E1. Formação ativa: PADRÃO = personagens na formação NÃO podem ser
  destruídos.
- E2. Rastreio do gasto: PADRÃO = começa a contar a partir do patch;
  personagens upados antes devolvem estimativa por nível/estrelas.
- E3. Efeito: PADRÃO = personagem sai da conta (ownedCharacters) e devolve
  70% de cada recurso gasto (arredondado pra baixo).
- E4. Quick select: PADRÃO = seleciona os de MENOR raridade fora da formação.

**F. Galeria/codex**
- F1. Acesso: PADRÃO = novo botão "Heróis" na nav inferior do hub.
- F2. Não-possuídos: PADRÃO = arte visível escurecida (silhueta cinza) com
  nome.

**G. Belly Market**
- G1. Apresentação: PADRÃO = banner no hub com badge quando o free está
  disponível; ofertas e free renovam a cada 30 min (relógio real).
- G2. Quantias: PADRÃO = proporcionais às da foto (base 54720, dobra por
  tier), fixas.

**H. Login semanal**
- H1. Rotação: PADRÃO = ordem determinística por semana do ano; 1º mês da
  conta: semanas 1-3 = personagens Verde/Azul/Azul, semana 4 = Roxo; depois:
  fragmentos.
- H2. Fragmentos pós-1º mês: PADRÃO = 10 shards do personagem da semana no
  dia 7 (metade do necessário pra 1 personagem; DUP_SHARDS=20).
- H3. Painel antigo do EventsScene: PADRÃO = substituído pela tela nova.

**I. Reveal**
- I1. Raridades: PADRÃO = Azul e Roxo; Roxo com efeito+som mais fortes.
- I2. Som: PADRÃO = melhor sfx disponível em sounds/ (conferir na
  implementação).

**K. Inventário**
- K1. Flavor text dos ~174 itens: PADRÃO = eu escrevo, curtos, em pt-BR.
- K2. Ordenação da seta: PADRÃO = cicla raridade → quantidade → nome.

**L. Ordem de implementação (PADRÃO)**
1. Classes 5 + remap + vantagem nova; 2. Recruit (banners por anime + 2 pools
+ free 2h + pity + reveal); 3. Login semanal; 4. Belly Market; 5. Profile
(+ settings migram, engrenagem sai); 6. CharacterDetail novo; 7. Disassemble
(+ rastreio de gasto); 8. Galeria; 9. Inventário novo.
Cada etapa: harness + sintaxe verificados antes da próxima; DevManager
atualizado ao final de cada uma; nada de python em background.

## Restrições herdadas (lembrar na implementação)

- Nada hardcoded que o usuário queira configurar; assets trocáveis por nome.
- Carregamento de imagem sempre via ui.safeSprite/assetUsable (PNG truncado trava).
- Testar cada cena nova no harness (lupa) antes de entregar.
- Sem python em background; atualizar DevManager a cada mudança.
