local M = {}

local function skill(name, desc, ratio, extra)
    local out = { name = name, desc = desc, cat = "attack", ratio = ratio or 100 }
    for key, value in pairs(extra or {}) do out[key] = value end
    return out
end

local function kit(class, basic, charged, ultimate, passive)
    return { class = class, basic = basic, charged = charged, ultimate = ultimate,
        passive = { name = passive[1], desc = passive[2] }, custom = true }
end

local K = {}

-- Luffy
K[20039] = kit("suporte",
    skill("Toque Celestial", "Causa 75% do ATK e concede escudo de 5% da vida maxima ao aliado com menos vida.", 75, { shieldLowest = .05 }),
    skill("Marca da Graca", "Marca o alvo por 2 turnos: aliados causam +20% de dano e curam 10% do dano causado nele.", 90, { markGrace = true }),
    skill("Milagre do Chapeu de Palha", "Causa 180% do ATK e concede escudo de 18% da vida maxima a todos os aliados.", 180, { allShield = .18 }),
    { "Segunda Chance", "Uma vez por batalha, revive o primeiro aliado derrotado com 25% da vida e escudo de 15%. Enquanto vivo, aliados sofrem 6% menos dano." })
K[20040] = kit("atk",
    skill("Soco da Revolta", "Causa 100% do ATK. O dano aumenta em 15% para cada 10% de vida que Luffy perdeu.", 100),
    skill("Raiva Crescente", "Causa 170% do ATK com o mesmo bonus de vida perdida.", 170),
    skill("Explosao de Furia", "Causa 320% do ATK com o mesmo bonus de vida perdida.", 320),
    { "Quanto Mais Ferido", "Todos os golpes recebem +15% de dano para cada 10% de vida perdida." })
K[20041] = kit("suporte",
    skill("Envelope Vermelho", "Causa 85% do ATK e entrega 10 SP ao aliado vivo com menos SP.", 85, { spLowest = 10 }),
    skill("Devolucao do Azar", "So e consumido se um aliado tiver efeito negativo; remove esse efeito e o aplica no alvo.", 100, { transferDebuff = true, holdIfNoDebuff = true }),
    skill("Festival da Fortuna", "Causa 180% do ATK; todos os aliados curam 10% da vida, recebem 15 SP e escudo de 8%.", 180, { allHeal = .10, allSp = 15, allShield = .08 }),
    { "Boa Fortuna", "Uma vez por batalha, ao primeiro aliado cair abaixo de 50% de vida, remove um efeito negativo e cura 8% da vida maxima." })
K[20042] = kit("skill",
    skill("Campo Gravitacional", "Causa 90% do ATK e aumenta em 25 SP o custo da proxima ultimate do alvo.", 90, { ultTax = 25 }),
    skill("Orbita Instavel", "Causa 145% do ATK e retira 15 SP do alvo.", 145, { drainSp = 15 }),
    skill("Gravidade Zero", "Nao causa dano: o alvo perde a proxima acao e 25 SP; os demais inimigos perdem 10 SP.", 0, { stun = 1, drainSp = 25, enemySp = -10 }),
    { "Pressao Orbital", "Efeitos de aumento de custo e perda de SP nao dependem de movimento ou velocidade." })
K[20043] = kit("atk", skill("Pistola", "Ataque simples que causa 85% do ATK.", 85),
    skill("Bazuca", "Ataque carregado simples que causa 140% do ATK.", 140),
    skill("Gatling", "Sequencia simples que causa 220% do ATK.", 220),
    { "Comeco da Jornada", "A cada 3 acoes ele acende o Gear Second por 2 rodadas: enquanto durar, cada acao sai dobrada e custa 5% da vida maxima." })
K[20044] = kit("atk",
    skill("Um-Dois", "Dois golpes de 55% do ATK. Cada golpe pode critar separadamente.", 55, { hits = {55,55} }),
    skill("Bloqueio e Revide", "Prepara guarda: o proximo ataque basico sofrido causa zero dano e volta ao atacante.", 0, { counterGuard = true }),
    skill("Nocaute Absoluto", "Causa 400% do ATK, crita garantidamente com multiplicador 3x e cura 30% do dano, limitado a 30% da vida maxima.", 400, { forceCrit = true, critMult = 3, healDamage = .30, healCap = .30 }),
    { "Punhos de Campeao", "Os criticos de Luffy Box causam 50% mais dano que o critico normal." })
-- passiva "Punhos de Campeao" lida pelo Combat.strike (antes era id hardcoded la)
K[20044].critDamageMult = 1.5
K[20046] = kit("atk",
    skill("Ginga Alternada", "Alterna golpes de 90% e 125% do ATK.", 90, { alternating = {90,125} }),
    skill("Armada", "Causa 165% do ATK.", 165),
    skill("Roda de Capoeira", "Golpe de 180%, seguido por golpes de 90% com chances sucessivas de 85%, 65%, 45%, 25% e 10%.", 180, { comboChances = {.85,.65,.45,.25,.10} }),
    { "Ginga", "Cada golpe adicional da ultimate faz sua propria rolagem de critico, e a chance de continuar a cadeia soma a taxa de critico dele." })
K[20047] = kit("suporte", skill("Passo de Bloco", "Causa 85% do ATK.", 85),
    skill("Ala do Carnaval", "Causa 140% do ATK.", 140),
    skill("Desfile da Tripulacao", "Causa 180% do ATK e aumenta o dano dos aliados em 15% por 2 turnos.", 180, { allAtkBuff = .15 }),
    { "Bateria da Tripulacao", "A cada 3 acoes de aliados, todos recebem 8 SP e o aliado com menos vida cura 5%. E cada aliado que age durante o Desfile soma +5% ao proprio bonus de dano, ate dobrar." })
K[20049] = kit("atk", skill("Golpe de Alta Tecnologia", "Causa 100% do ATK e ganha 1 carga de Liberdade.", 100, { freedom = 1 }),
    skill("Impulso Egghead", "Causa 175% do ATK e ganha 2 cargas de Liberdade.", 175, { freedom = 2 }),
    skill("Forma Livre", "Causa 500% do ATK e consome Liberdade: cada carga acrescenta 35% do ATK.", 500, { consumeFreedom = 35 }),
    { "Liberdade", "Acumula ate 5 cargas com ataques; a ultimate converte todas em dano." })
K[20050] = kit("atk", skill("Cacador de Gigantes", "Causa 100% do ATK. A cada segundo basico no mesmo alvo, causa mais 12% da vida maxima dele.", 100, { elbafBasic = true }),
    skill("Machado de Elbaf", "Causa 180% do ATK e ignora 20% da defesa.", 180, { ignoreDef = .20 }),
    skill("Queda do Gigante", "Causa 300% do ATK mais 18% da vida maxima do alvo e ignora 30% da defesa.", 300, { trueMaxHp = .18, ignoreDef = .30 }),
    { "Exterminador de Tanks", "O dano percentual usa a vida maxima do alvo e nao e reduzido por defesa." })
K[20052] = kit("atk", skill("Tabela", "Causa 80% do ATK proprio mais 20% do maior ATK entre aliados vivos.", 80, { allyAtk = .20 }),
    skill("Chute Colocado", "Causa 165% do ATK mais 20% da SOMA do ATK de todos os aliados vivos.", 165, { allyAtkSum = .20 }),
    skill("Gol da Tripulacao", "Causa 250% do ATK mais 30% para cada outro aliado vivo.", 250, { perAliveAlly = 30 }),
    { "Jogo Coletivo", "O dano usa a forca dos companheiros e cresce enquanto a equipe permanece viva." })
K[20054] = kit("atk", skill("Alavanca", "Causa 80% do ATK proprio mais 35% do ATK atual do alvo.", 80, { targetAtk = .35 }),
    skill("Queda Controlada", "Causa 170% do ATK e reduz o proximo dano causado pelo alvo em 25%.", 170, { weaken = .25 }),
    skill("Finalizacao", "Causa 220% do ATK proprio mais 100% do ATK do alvo. O proximo ataque dele causa metade do dano e a parte evitada volta para ele.", 220, { targetAtk = 1, reflectWeaken = .50 }),
    { "Usar a Forca do Rival", "Quanto maior o ATK do alvo, maior o dano das tecnicas." })
-- Buff aprovado em KITS_TANKS_APROVADOS.md (estava documentado e nunca implementado).
K[20057] = kit("tank",
    skill("Palma Serena", "Causa 100% do ATK. Depois de meditar, causa 160%, cura 5% da vida e consome a Meditacao.", 100,
        { meditateBonus = 160 }),
    skill("Meditacao Absoluta", "Nao ataca: cura 20% da vida, reduz em 55% o dano ate a proxima acao e armazena o dano evitado.", 0,
        { selfHealOnce = .20, meditate = .55 }),
    skill("Retorno do Espirito", "Causa 300% do ATK mais 100% do dano armazenado, zera o armazenamento, cura 10% e volta a meditar.", 300,
        { spendStored = 1.0, remeditate = .55 }),
    { "Mente Inabalavel", "Imune a efeitos negativos. Cada efeito impedido concede 8 SP e cura 4% da vida maxima, no maximo uma vez por acao inimiga." })
K[20064] = kit("atk", skill("Round Crescente", "Dois golpes de 55% do ATK. O basico dobra a escada uma vez por acao, nao por golpe.", 55, { muayScaleOnce = true, hits = { 55, 55 } }),
    skill("Cotovelada Crescente", "Causa 165% do ATK multiplicado pela escalada atual e depois dobra a escalada.", 165, { muayScale = true }),
    skill("Joelhada do Ultimo Round", "Custa 200 SP, o dobro do normal. Tres joelhadas de 130% do ATK multiplicadas pela escalada atual, ignorando 35% da defesa. Cada uma dobra a escala.", 130, { muayScale = true, hits = { 130, 130, 130 }, ignoreDef = .35, spCost = 200 }),
    { "Rounds Sem Limite", "Comeca no dano normal. O carregado e a ultimate dobram a escada A CADA GOLPE, o basico uma vez por acao. Nao ha teto. Cada duplicacao custa 2% da vida maxima, e um golpe esquivado, bloqueado ou anulado corta a escada PELA METADE." })
K[20065] = kit("suporte", skill("Presente Pequeno", "Causa 80% do ATK e ganha 1 Presente.", 80, { gifts = 1 }),
    skill("Saco de Presentes", "Causa 145% do ATK e ganha 2 Presentes.", 145, { gifts = 2 }),
    skill("Noite de Entregas", "Causa 230% do ATK e ganha 2 Presentes adicionais.", 230, { gifts = 2 }),
    { "Espalhar Alegria", "Ao chegar a 3 Presentes, consome 3: o aliado com menos vida recebe escudo de 12% e 15 SP, e o inimigo de maior ATK recebe um embrulho que estoura por 12% da vida maxima dele quando for agir." })
K[20067] = kit("assassino", skill("Atalho", "Causa 100% do ATK e recebe 25% de chance de evitar o proximo ataque.", 100, { dodgeNext = .25 }),
    skill("Salto Cego", "Causa 175% do ATK.", 175),
    skill("Rota de Execucao", "Causa 300% do ATK mais ate 150% conforme a vida perdida pelo alvo. Ao eliminar, recupera todo SP e ganha outra acao; repeticoes causam 240%, 180% e 150%.", 300, { executeReset = true }),
    { "Cacador de Suportes", "Causa +30% contra Suporte ou Skill, aumentando para +45% se o alvo estiver abaixo de 50% da vida." })
K[20068] = kit("suporte", skill("Agua de Coco", "Causa 80% do ATK e entrega 8 SP ao aliado com menos SP.", 80, { spLowest = 8 }),
    skill("Alvo Molhado", "Causa 145% e marca por 2 turnos: aliados causam +15% de dano, curam 8% do dano e ganham 6 SP ao ataca-lo.", 145, { markWet = true }),
    skill("Onda de Energia", "Causa 180% do ATK; todos os aliados recebem 20 SP e o aliado com menos SP recebe mais 15.", 180, { allSp = 20, spLowest = 15 }),
    { "Mare Favoravel", "A marca Molhado transforma os ataques da equipe em dano, cura e geracao de SP." })
K[20070] = kit("atk", skill("Soco de Praia", "Causa 100% do ATK.", 100), skill("Chute de Areia", "Causa 150% do ATK.", 150),
    skill("Quebra-Onda", "Causa 240% do ATK.", 240), { "Dia Ensolarado", "Causa 8% mais dano enquanto estiver acima de 70% da vida." })

K[20075] = kit("assassino", skill("Saque", "Causa 100% do ATK ignorando escudos.", 100, { bypassShield = true }),
    skill("Cortada", "Causa 170% do ATK ignorando escudos.", 170, { bypassShield = true }),
    skill("Ricochete Impossivel", "Ignora escudos e ricocheteia por 220%, 175%, 140%, 110%, 90% e 70%; depois volta ao alvo inicial por 180%.", 220, { bounce = {220,175,140,110,90,70}, returnHit = 180, bypassShield = true }),
    { "Bola Imparavel", "Todo dano deste personagem atravessa escudos." })

-- Sasuke
K[20115] = kit("assassino",
    skill("Saque Instantaneo", "Teleporta ate o alvo e causa 100% do ATK.", 100),
    skill("Cortes Dimensionais", "Dois cortes de 85% do ATK; cada golpe pode critar separadamente.", 85,
        { hits = {85,85} }),
    skill("Investida do Rinnegan", "Quatro ataques de 60%, 70%, 80% e 120% do ATK, cada um em um inimigo diferente, ignorando 20% da defesa.", 60,
        { bounce = {60,70,80,120}, ignoreDef = .20 }),
    { "Passo Dimensional", "Depois de cada ataque basico ele some do lugar: o proximo golpe recebido erra, ate ele agir de novo." })

-- Vegeta
K[20123] = kit("tank",
    skill("Golpe de Ki Azul", "Causa 95% do ATK e concede 1 Pressao Azul. Cada carga da 4% de reducao de dano e 5% de dano causado, ate 5.", 95,
        { bluePressure = 1 }),
    skill("Barreira do Orgulho", "Causa 165% do ATK e cria escudo de 12% da vida maxima. Abaixo de 50% da vida, o escudo vira 20%, cura 30% da vida maxima e concede 2 Pressoes Azuis.", 165,
        { selfShield = .12, selfShieldLow = .20, bluePressureLow = 2, selfHealLow = .30 }),
    skill("Evolucao Blue", "Cura 40% da vida, cria escudo de 30%, concede 5 Pressoes Azuis e, por uma rodada, atrai os basicos e carregados inimigos, ganhando 8 SP por golpe recebido.", 0,
        { selfHealOnce = .40, selfShield = .30, bluePressure = 5, blueTaunt = true }),
    { "Principe Inabalavel", "A cada 12% da vida maxima perdida de forma acumulada, ganha 12% de DEF e 5% de ATK permanentes, sem limite. A primeira queda abaixo de 30% remove os efeitos negativos e concede escudo de 15%." })

-- Crocodile e Franky: aprovados em KITS_TANKS_APROVADOS.md, implementados 2026-08-02.
K[20012] = kit("tank",
    skill("Cobranca", "Causa 85% do ATK e aplica 1 Divida por 3 turnos, ate 4. Cada Divida reduz em 5% o dano do alvo contra os aliados de Crocodile, mas nao contra ele.", 85,
        { debt = 1 }),
    skill("Acordo Irrecusavel", "Causa 150% do ATK e aplica 2 Dividas, e por 1 turno aumenta a propria vida maxima em 10% e a eficacia das curas que recebe em 25%. Contra alvo com 2 Dividas causa 200% e obriga o proximo basico ou carregado dele a atingir Crocodile.", 150,
        { debt = 2, debtEnforce = true, cityBoost = true }),
    skill("O Dono da Cidade", "Cria escudo de 35% da vida maxima por 2 turnos. Enquanto durar, transfere ao escudo 40% do dano dos aliados com 50% de reducao. Ao terminar, cada inimigo com Divida sofre 40% do ATK por carga.", 0,
        { selfShield = .35, cityBoss = true }),
    { "Codigo da Familia", "Toda cura que um aliado recebe pinga 25% em Crocodile. Cura que passaria da vida maxima dele vira escudo em vez de sumir. E a cada duas vezes a propria vida recebida em cura, a vida maxima dele cresce 50%. Alem disso, quando um inimigo com Divida ataca um aliado, ele ganha 5 SP e cura 1,5% da vida maxima por carga do atacante." })
K[20017] = kit("suporte",
    skill("Presente SUPER", "Causa 80% do ATK e concede ao aliado mais ferido escudo igual a 4% da vida maxima de Franky, acumulavel ate 12%.", 80,
        { superGift = .04 }),
    skill("Oficina de Natal", "Nao ataca: cura 15% da propria vida, recupera 30% dos escudos aliados existentes e da 6% da vida maxima de Franky em escudo aos aliados sem escudo.", 0,
        { selfHealOnce = .15, workshop = .06 }),
    skill("General Franky Noel", "Todos os aliados recebem escudo igual a 15% da vida maxima de Franky. Por 2 turnos, o primeiro escudo destruido de cada aliado e reconstruido com 5% da vida maxima de Franky.", 0,
        { franky = .15, rebuild = 2 }),
    { "Blindagem SUPER", "Comeca com escudo de 25% da vida maxima. Quando o escudo pessoal quebra, cura 8%, ganha 15 SP e o proximo basico concede escudo dobrado." })

-- Tanks especiais
K[20130] = kit("tank",
    skill("Golpe de Interposicao", "Causa 75% do ATK. Ate a proxima acao, protege o aliado mais ferido: transfere 20% do dano e reduz a parcela transferida em 50%.", 75, { guardianBasic = true }),
    skill("Muralha Inquebravel", "Nao causa dano. Ate a proxima acao, protege os dois aliados mais feridos: transfere 50% do dano, reduz a parcela em 60% e ganha 5 SP por transferencia. Fica imune a controle.", 0, { guardianWall = true }),
    skill("Fortaleza Absoluta", "Ate a proxima acao, transfere para si todo dano dos aliados e reduz a parcela em 65%, sem poder cair abaixo de 1 HP. Ao terminar, cura 30% do dano recebido e ganha escudo de 15% da vida maxima.", 0, { guardianFortress = true }),
    { "Ultimo Escudo", "Na primeira queda de cada aliado abaixo de 40% da vida, concede escudo de 12% da vida maxima de Barba Branca, remove um efeito negativo e ganha 10 SP." })
K[20132] = kit("tank",
    skill("Manutencao de Combate", "Causa 90% do ATK. Se perdeu Placa desde a ultima acao, recupera uma; caso contrario, ganha escudo de 5% da vida maxima.", 90, { plateBasic = true }),
    skill("Blindagem Reforcada", "Causa 160% do ATK e recupera 2 Placas. Cada Placa que excederia o limite de 6 vira escudo de 8% da vida maxima.", 160, { restorePlates = 2 }),
    skill("Maquina de Guerra", "Restaura 6 Placas. Ate a proxima acao, basicos e carregados priorizam Kaido, cada Placa reduz 70% do dano e revida 60% do ATK sem critico.", 0, { restorePlates = 6, warMachine = true }),
    { "Estrutura Modular", "Comeca com 6 Placas. Cada acao de dano consome uma e sofre reducao de 45%. Ao perder a ultima, remove um efeito negativo, cura 10%, ganha 15 SP e fortalece a proxima manutencao." })

-- Zoro
K[14] = kit("atk", skill("Tres Cortes", "Tres cortes de 35% do ATK; cada um pode critar.", 35, { hits={35,35,35} }), skill("Investida", "Causa 160% do ATK.",160), skill("Oni Giri", "Tres cortes de 90% do ATK.",90,{hits={90,90,90}}), {"Espadachim Iniciante","Cada critico do ataque basico concede 5 SP."})
K[56] = kit("atk", skill("Ciclo das Tres Espadas", "Alterna Wado 100% sem erro, Kitetsu 100% com +20% critico e Enma 120% ignorando 20% da defesa.",100,{zoroCycle=true}), skill("Santoryu", "Causa 190% e herda o efeito da espada atual.",190), skill("Ashura", "Causa 350%, ignora 25% da defesa e recebe +20% critico.",350,{ignoreDef=.25,critBonus=.20}), {"Wado, Kitetsu e Enma","Os ataques basicos percorrem um ciclo fixo de tres espadas."})
K[20124] = kit("atk", skill("Corte de Ano Novo", "Causa 100% do ATK.",100), skill("Postura de Revide", "Prepara um contra-ataque: reduz o proximo dano em 40% e responde com 180% do ATK.",0,{counterGuard=true,counterRatio=180,counterReduction=.40}), skill("Muralha de Contra-Ataques", "Custa 150 SP. Por uma rodada, anula ataques basicos e carregados contra toda a equipe e contra-ataca cada agressor por 40% do ATK.",0,{spCost=150,teamCounter=true}), {"Foco do Duelista","Cada contra-ataque concede 10 SP."})
K[20125] = kit("atk", skill("Corte da Multidao", "Causa 80% do ATK mais 10% para cada inimigo vivo.",80,{perAliveEnemy=10}), skill("Ala Cortante", "Causa 170% ao alvo e 70% a outro inimigo da mesma linha.",170,{lineSplash=70}), skill("Desfile de Laminas", "Causa 120% a todos; o alvo escolhido recebe mais 100% e mais 25% para cada outro inimigo atingido.",120,{allEnemies=true,selectedBonus=100,perOtherHit=25}), {"No Meio da Multidao","Recebe 3% menos dano para cada inimigo vivo alem do primeiro."})
K[20126] = kit("assassino", skill("Rastro da Presa", "Causa 110% do ATK. Se atingir a presa aleatoria, aumenta o limiar de execucao em 4 pontos.",110,{preyThreshold=4}), skill("Corte do Cacador", "Causa 190%, ignora 25% da defesa e aumenta em 8 pontos o limiar contra a presa.",190,{ignoreDef=.25,preyThreshold=8}), skill("Abate Sombrio", "Causa 320%, ignora 35% da defesa e executa a presa abaixo do limiar acumulado.",320,{ignoreDef=.35,preyExecute=true}), {"Cacada Aleatoria","Comeca com uma presa aleatoria e limiar de 20%, ate 40%. Ao executar, cura 25%, ganha 50 SP e escolhe nova presa mantendo o limiar acumulado."})
K[20127] = kit("tank", skill("Espada Pesada", "Causa 70% do ATK mais 60% da DEF.",70,{defRatio=.60}), skill("Interposicao", "Protege o aliado com menos vida; intercepta o proximo golpe e reduz o dano em 40%.",0,{guardAlly=true}), skill("Furia do Berserker", "Custa 100 SP. Causa 200% do ATK em toda a fileira do alvo, cria escudo de 30% da vida maxima e, quando o escudo quebra, despeja todo o dano absorvido na fileira de frente inimiga.",200,{spCost=100,rowAll=true,selfShield=.30}), {"A Armadura Cobra o Preco","A cada 10% da vida maxima perdida acumulada, ganha +15% de ATK permanente, sem teto. Cada inimigo abatido concede 1 Furia Berserker, ate 5, e a Furia inteira se perde se ele cair. 1: +25% de ATK e o basico sobe para 100%. 2: imune a controle, mas so recebe metade da cura. 3: sofre 20% mais dano e a conversao de vida perdida em ATK dobra. 4: basico e carregado atingem a fileira inteira e ele nao pode mais ser curado. 5: nao cai por 3 rodadas, executa qualquer alvo abaixo de 20% da vida e golpeia outro inimigo na hora."})
K[20128] = kit("atk", skill("Corte do Presente", "Causa 100% e rouba o primeiro bonus do alvo.",100,{stealBuff=1}), skill("Saque Natalino", "Causa 170% e rouba ate 2 bonus.",170,{stealBuff=2}), skill("Banquete Roubado", "Causa 240%, quebra 20% da defesa e concede ao time +15% dano e +15% critico por 2 turnos.",240,{ignoreDef=.20,allAtkBuff=.15,allCrit=.15}), {"Ladrao de Buffs","O primeiro inimigo com bonus atingido a cada acao perde um bonus para Zoro. Alvo sem bonus perde 10 SP para ele. Ao juntar 5 bonus roubados, o proximo golpe atinge TODOS os inimigos e consome o saque."})

-- Nami
K[29] = kit("skill", skill("Bastao Climatico", "Causa 90% do ATK.",90, { element = "eletrico" }), skill("Rajada", "Causa 150% e reduz 10% do ATK do alvo por 1 turno.",150, { element = "eletrico", weaken=.10}), skill("Trovao Simples", "Causa 230% a todos os inimigos.",230, { element = "eletrico", allEnemies=true}), {"Boa Pontaria","Recebe 10% de precisao. E o clima gira a cada rodada sobre toda a equipe: chuva cura 4% da vida maxima, vento prepara uma esquiva de 35% e trovao concede 15% de critico."})
K[20078] = kit("skill", skill("Coelho Branco", "Causa 90% do ATK.",90), skill("Beba-me", "Causa 145% do ATK.",145), skill("Regra do Pais das Maravilhas", "Custa 130 SP. Por uma rodada, inimigos so podem usar ataques basicos; por 2 turnos causam 10% menos dano.",0,{spCost=130,aliceLock=true,allEnemyWeaken=.10}), {"Atrasada para o Cha","Cada ataque carregado ou ultimate convertido em basico concede 10 SP, uma vez por inimigo."})
K[20079] = kit("skill", skill("Fagulha da Bruxa", "Causa 90% do ATK.",90), skill("Pocao Invertida", "Causa 140%; o proximo bonus numerico do alvo vira penalidade. Se ele nao tiver bonus algum, a bruxa oferece a pocao: aplica -25% direto.",140,{invertBuff=true}), skill("Caldeirao Reverso", "Por 2 rodadas, os tres primeiros bonus dos inimigos viram penalidades. Neste turno, bonus numericos dos aliados ficam 25% maiores.",0,{teamInvert=3,amplifyBuff=.25}), {"Alquimia Favoravel","Durante o turno da ultimate, aumenta em 25% os bonus numericos recebidos por aliados."})
K[20080] = kit("suporte", skill("Nota Aguda", "Causa 110% do ATK.",110), skill("Refrao", "Causa 130% e concede 10 SP ao aliado com menos SP.",130,{spLowest=10}), skill("Bis", "Custa 80 SP e repete integralmente a ultimate do aliado de MAIOR ATK, mais bonus igual ao ATK da Nami, sem gastar o SP dele.",0,{spCost=80,repeatAllyUlt=1.00}), {"Ritmo Acelerado","Gera 25% mais SP por ataques."})
K[20081] = kit("skill", skill("Clausula Dolorosa", "Causa 95% do ATK.",95), skill("Contrato Individual", "Causa 140% e marca por 2 turnos: carregado custa 10% da vida maxima e ultimate custa 20% antes de agir.",140,{devilContract=true}), skill("Contrato Coletivo", "Custa 120 SP. Por uma rodada, todos os inimigos pagam 8% da vida ao usar carregado e 15% ao usar ultimate; se morrerem, nao agem.",0,{spCost=120,allDevilContract=true}), {"Cobradora","Cura 20% da vida paga pelos inimigos e ganha 10 SP uma vez por acao inimiga."})
K[20083] = kit("skill", skill("Susto", "Causa 90% e tem 30% de chance de fazer o proximo basico do alvo atingir um aliado.",90,{confuseChance=.30}), skill("Confusao Garantida", "Causa 150%; a proxima acao individual do alvo atinge um aliado dele.",150,{confuse=true}), skill("Noite do Caos", "Custa 150 SP. Por uma rodada, todos os ataques basicos e carregados inimigos atingem a propria equipe; ultimates funcionam normalmente.",0,{spCost=150,allConfuse=true}), {"Rir do Caos","Cada ataque entre inimigos concede 10 SP e cura 5% da vida maxima."})
K[20085] = kit("suporte", skill("Servir Cha", "Causa 100% do ATK e cura 4% da vida do aliado mais ferido.",100,{healLowest=.04}), skill("Cha Restaurador", "So e consumido se um aliado estiver abaixo de 60%: cura 12% da vida e remove um efeito negativo.",0,{healBelow=.60,healLowest=.12,cleanse=true,holdIfNoHeal=true}), skill("Hora do Cha", "Custa 80 SP. Por 2 rodadas, 45% de toda cura recebida por inimigos e dividida entre aliados.",0,{spCost=80,stealHealing=.45}), {"Etiqueta Reversa","Quando um inimigo e curado, o aliado com menos vida recebe 50% desse valor em cura. E quando um ALIADO e curado, o inimigo com mais vida perde 25% desse valor."})
K[20087] = kit("skill", skill("Truque Elemental", "Causa 90% do ATK.",90), skill("Selo de Classe", "Causa 140% e aplica uma penalidade conforme a classe do alvo.",140,{classDebuff=true}), skill("Circulo das Cinco Classes", "Causa 150% a todos e aplica por 1 turno uma penalidade especifica a cada classe.",150,{allEnemies=true,classDebuff=true}), {"Leitura de Arquétipo","Tank perde defesa; Ataque perde ATK; Skill/Suporte perde SP; Assassino perde critico."})
K[20090] = kit("skill", skill("Calor Sufocante", "Causa 100%; o alvo recebe 15% menos SP ate agir.",100,{spGainDown=.15}), skill("Seca", "Causa 170%; o alvo nao ganha SP/carga e recebe 25% menos cura por 1 turno.",170,{noResource=true,healDown=.25}), skill("Onda de Calor", "Causa 175% a todos; por 2 turnos recebem 35% menos SP/carga, 25% menos cura e 25% menos escudo.",175,{allEnemies=true,spGainDown=.35,healDown=.25,shieldDown=.25}), {"Pressao do Verao","Inimigos com pelo menos 30 SP causam 10% menos dano."})

-- ============================================================
-- Lote 2026-08-02 -- Jujutsu Kaisen, Dragon Ball, One Piece e Naruto.
-- Desenho aprovado pelo usuario; ver DESIGN_HABILIDADES_PERSONAGENS.md.
-- Restricoes do usuario: nenhuma habilidade move personagem de fileira e
-- nenhuma cria corpo novo em campo (sem clones-isca, sem invocacoes).
-- ============================================================

-- Jujutsu Kaisen ---------------------------------------------
K[20131] = kit("skill",
    skill("Azul: Atracao", "Causa 85% do ATK magico e suga a energia do alvo, tirando 40% da carga dele.", 85,
        { magic = true, drainCharge = .40 }),
    skill("Vermelho: Repulsao", "Causa 145% do ATK magico no alvo e 55% nos dois inimigos vizinhos.", 145,
        { magic = true, adjacentSplash = 55 }),
    skill("Roxo", "Atravessa a formacao: causa 265% do ATK magico no alvo e 265% em um inimigo da fileira oposta, atravessa escudos, ignora 40% da defesa magica e nao pode ser esquivado nem anulado.", 265,
        { magic = true, bypassShield = true, ignoreDef = .40, unstoppable = true, pierceRow = 265 }),
    { "Infinito", "Os DOIS primeiros ataques recebidos em cada rodada tem 70% de chance de serem anulados por completo. Cada anulacao concede 10 SP." })
K[20023] = kit("skill",
    skill("Recado", "Causa 85% do ATK e marca o alvo com Contrato por 3 turnos.", 85, { contract = 3 }),
    skill("Proposta Irrecusavel", "Causa 150% do ATK. Contra alvo com Contrato, rouba 25 SP e entrega ao aliado com menos SP.", 150,
        { contractDrain = 25 }),
    skill("Contrato Aberto", "Causa 180% do ATK. Por 2 rodadas os aliados causam +50% contra alvos com Contrato; se um marcado cair, a equipe ganha 20 SP.", 180,
        { contract = 3, contractOpen = 2 }),
    { "Ninguem Toca no Chefe", "Todo inimigo que atacar Gojo recebe Contrato automaticamente." })
K[20025] = kit("atk",
    skill("Agua Fervente", "Causa 95% do ATK magico e aplica 1 Temperatura no alvo.", 95, { magic = true, temperature = 1 }),
    skill("Jato de Vapor", "Causa 160% do ATK magico e aplica 1 Temperatura em todos os inimigos.", 160,
        { magic = true, temperatureAll = 1 }),
    skill("Ponto de Ebulicao", "Causa 220% do ATK magico em todos e detona as Temperaturas: cada carga vira 2,5% da vida maxima do alvo como dano verdadeiro (ate 4 cargas).", 220,
        { magic = true, allEnemies = true, detonateTemp = .025 }),
    { "Calor Constante", "Cada Temperatura causa 1% da vida maxima por turno e reduz 8% da cura do alvo. Gojo se cura em 5% desse dano." })
K[20076] = kit("assassino",
    skill("Estaca de Prata", "Causa 125% do ATK e ganha 1 Sombra. Contra inimigo que se curou na rodada, causa mais 15% da vida maxima dele como dano verdadeiro.", 125,
        { shadows = 1, vsHealed = .15 }),
    skill("Caes Divinos", "Dois golpes de 100% do ATK que critam separadamente. Ganha 2 Sombras.", 100,
        { hits = { 100, 100 }, shadows = 2 }),
    skill("Jardim de Sombras", "Causa 260% do ATK mais 120% para cada Sombra consumida. Com 5 Sombras invoca Mahoraga: fica imune ao ultimo tipo de efeito negativo sofrido.", 260,
        { consumeShadows = 120, mahoraga = true }),
    { "Cacador de Mortos-Vivos", "Inimigos recebem 45% menos cura e roubo de vida enquanto Megumi estiver vivo." })

-- Dragon Ball ------------------------------------------------
K[20027] = kit("skill",
    skill("Ki Blast", "Dois golpes magicos de 55% do ATK.", 55, { magic = true, hits = { 55, 55 } }),
    skill("Ka-me-ha-me...", "Nao ataca: entra em Concentracao, ganha 40 SP e o proximo ataque causa +120%. Se for atingido antes de liberar, perde metade do bonus.", 0,
        { concentrate = true, selfSp = 40 }),
    skill("Kamehameha", "Causa 300% do ATK magico, ou 1000% se o alvo for da classe Tank. O inimigo atras dele na mesma coluna sofre 10%.", 300,
        { magic = true, tankRatio = 1000, columnSplash = 10, ignoreDef = .20 }),
    { "Duelo de Rajadas", "Contra alvos da classe Skill causa +25% e o dano nao pode ser absorvido por escudo." })
K[20029] = kit("atk",
    skill("Sequencia de Punhos", "Causa 110% do ATK. Transformado, causa 155%.", 110, { ssjRatio = 155 }),
    skill("Investida Dourada", "Causa 185% do ATK. Transformado, causa 245% e ignora 20% da defesa.", 185,
        { ssjRatio = 245, ssjIgnoreDef = .20 }),
    skill("Furia Super Saiyajin", "Causa 335% do ATK. Se ainda nao transformou, transforma na hora e ataca de novo.", 335,
        { ssjTrigger = true }),
    { "Lenda dos Saiyajins", "Ao chegar a 60% do SP ou cair abaixo de 70% da vida, transforma: +300% de ATK, 100% de critico e cura 5% do dano que causa. O custo escala por rodada transformada (8%, 16%, 32%, 64% da vida maxima). Na quarta rodada ele fica EXAUSTO: volta a forma base, perde um turno e recupera so 25% da vida." })
K[20030] = kit("assassino",
    skill("Reacao Automatica", "Causa 100% do ATK, ou 180% se tiver esquivado desde a ultima acao.", 100, { afterDodge = 180 }),
    skill("Corpo Livre", "Causa 150% do ATK e garante a esquiva do proximo ataque recebido, respondendo com 100% do ATK.", 150,
        { dodgeNext = 1, counterOnDodge = 100 }),
    skill("Punho Prateado", "Causa 280% do ATK mais 50% para cada esquiva acumulada na batalha. Zera a contagem.", 280,
        { consumeDodges = 50 }),
    { "Instinto Superior", "50% de chance de anular qualquer ataque recebido. Cada esquiva aumenta a chance em 1%, sem teto, e concede 15 SP. Alem disso, qualquer golpe que tiraria mais de 40% da vida maxima dele e esquivado automaticamente, sem rolagem." })
K[20020] = kit("atk",
    skill("Golpe Contido", "Causa 95% do ATK. Dano baixo de proposito.", 95),
    skill("Masenko", "Causa 150% do ATK magico.", 150, { magic = true }),
    skill("Kamehameha Pai e Filho", "Causa 260% do ATK mais 55% para cada carga de Furia, consumindo todas. Com um Goku vivo na equipe, causa mais 50%.", 260,
        { consumeFury = 55, gokuBond = .50 }),
    { "Potencial Oculto", "Cada vez que um aliado sofre dano, ganha 2 Furias, sem teto; cada Furia da +10% de dano. Quando um aliado cai, ganha 4 de uma vez." })
K[20019] = kit("skill",
    skill("Anotacao Rapida", "Causa 90% do ATK e reduz em 15% o dano do alvo por 1 turno.", 90, { weaken = .15 }),
    skill("Pose do Grande Saiyaman", "Causa 140% do ATK e concede +15% de critico a toda a equipe por 2 turnos.", 140,
        { allCrit = .15 }),
    skill("Revelacao", "Causa 280% do ATK e quebra o disfarce.", 280, { reveal = true }),
    { "Identidade Secreta", "Enquanto disfarcado sofre 30% menos dano e nunca e alvo de ultimates inimigas. Ao usar a ultimate perde a protecao e ganha +40% de ATK pelo resto da batalha." })

-- One Piece --------------------------------------------------
K[20037] = kit("assassino",
    skill("Yasakani no Magatama", "Seis lasers de 35% do ATK distribuidos entre inimigos diferentes, cada um critando sozinho.", 35, { element = "eletrico",  magic = true, bounce = { 35, 35, 35, 35, 35, 35 } }),
    skill("Ama no Murakumo", "Causa 190% do ATK ignorando 30% da defesa. Contra alvo protegido por escudo, o dano triplica.", 190, { element = "eletrico",  ignoreDef = .30, vsShield = 3 }),
    skill("Yata no Kagami", "Causa 320% do ATK no alvo e 40% em todos os outros inimigos.", 320, { element = "eletrico",  othersSplash = 40 }),
    { "Velocidade da Luz", "Sempre que um inimigo for usar a ultimate, Kizaru dispara antes por 150% do ATK. Se o alvo morrer, a ultimate nao acontece. Uma vez por rodada." })
K[20121] = kit("assassino",
    skill("Estrela de Chumbo", "Causa 100% do ATK e mira a linha de tras inimiga enquanto houver alguem viva la.", 100),
    skill("Estrela de Fogo", "Causa 150% do ATK e queima 5% da vida maxima por 3 turnos.", 150, { burn = { mag = .05, dur = 3 } }),
    skill("Kabuto: Tiro Certeiro", "Causa 340% do ATK ignorando 30% da defesa. Se eliminar o alvo, recupera a carga inteira.", 340,
        { ignoreDef = .30, chargeOnKill = true }),
    { "Mentira Bem Contada", "O primeiro golpe que o mataria nao acontece: fica com 1 de vida e sai do foco inimigo por uma rodada. Seus ataques sempre miram a linha de tras." })
K[20118] = kit("atk",
    skill("Leitura de Lamina", "Causa 95% do ATK e rouba 4% do ATK do alvo permanentemente.", 95, { atkSteal = .04 }),
    skill("Desarme", "Causa 165% do ATK e rouba 8% do ATK do alvo permanentemente.", 165, { atkSteal = .08 }),
    skill("Confisco de Meito", "Causa 300% do ATK. Contra alvo ja desarmado tres vezes, rouba 25% do ATK dele de uma vez.", 300,
        { atkSteal = .05, meitoSteal = .25 }),
    { "Catalogo", "Ganha +6% de dano por golpe acertado no mesmo inimigo, sem teto. Zera ao trocar de alvo." })
K[20109] = kit("suporte",
    skill("Shannaro!", "Causa 95% do ATK e cura 6% da vida maxima do aliado mais ferido.", 95, { healLowest = .06 }),
    skill("Ninpo: Palma Mistica", "Nao ataca: cura 12% da vida de todos os aliados e remove um efeito negativo do mais ferido.", 0,
        { allHeal = .12, cleanseLowest = 1 }),
    skill("Byakugo: Selo Liberado", "Nao ataca: cura 25% em todos, concede escudo de 15% e limpa todos os efeitos negativos da equipe.", 0,
        { allHeal = .25, allShield = .15, cleanseAll = true }),
    { "Chakra Armazenado", "Aliados abaixo de 40% da vida se curam 5% da vida maxima no inicio de cada rodada." })

-- Naruto -----------------------------------------------------
K[20097] = kit("atk",
    skill("Naruto Rendan", "Quatro golpes de 32% do ATK, cada um critando sozinho.", 32, { hits = { 32, 32, 32, 32 } }),
    skill("Uzumaki Barrage", "Seis golpes de 35% do ATK.", 35, { hits = { 35, 35, 35, 35, 35, 35 } }),
    skill("Rasengan Coletivo", "Oito golpes de 55% do ATK; o ultimo ignora 30% da defesa.", 55,
        { hits = { 55, 55, 55, 55, 55, 55, 55, 55 }, lastHitIgnoreDef = .30 }),
    { "Multidao de Um So", "Cada golpe individual gera 3 SP." })
K[20093] = kit("atk",
    skill("Entra no Bloco", "Causa 100% do ATK.", 100),
    skill("Puxa o Refrao", "Causa 165% do ATK e ganha 2 Empolgacoes.", 165, { hype = 2 }),
    skill("A Festa e Minha", "Causa 260% do ATK mais 25% para cada Empolgacao, consumindo todas.", 260, { consumeHype = 25 }),
    { "Energia da Multidao", "Cada acao de qualquer personagem em campo concede 1 Empolgacao. A cada 3, ganha +8% de dano permanente." })
K[20100] = kit("atk",
    skill("Orbe Buscador", "Causa 110% do ATK, atravessa escudos e ignora 25% da defesa.", 110,
        { bypassShield = true, ignoreDef = .25 }),
    skill("Rasenshuriken", "Causa 195% do ATK magico e impede qualquer cura no alvo por 2 turnos.", 195,
        { magic = true, healBlock = 2 }),
    skill("Rasengan dos Seis Caminhos", "Causa 240% do ATK no alvo e 70% em todos os outros, ignorando 40% da defesa.", 240,
        { othersSplash = 70, ignoreDef = .40 }),
    { "Chakra do Kurama", "Causa +30% de dano acima de 50% da vida. Abaixo disso, cura 10% da vida maxima por rodada." })
K[20098] = kit("skill",
    skill("Conversa Franca", "Causa 90% do ATK e reduz em 15% o dano do alvo por 1 turno.", 90, { weaken = .15 }),
    skill("Eu Te Entendo", "Causa 140% do ATK e pacifica o alvo por 2 turnos: nao usa ultimate e causa 40% menos dano.", 140,
        { pacify = 2 }),
    skill("Ninguem Fica Sozinho no Natal", "Causa 220% do ATK em todos e pacifica os dois inimigos com mais SP.", 220,
        { allEnemies = true, pacifyTop = 2 }),
    { "Coracao Aberto", "Cada inimigo pacificado concede 12 SP a Naruto e cura 5% da vida maxima da equipe por turno." })
K[20099] = kit("atk",
    skill("Rasengan", "Causa 115% do ATK.", 115),
    skill("Absorver Energia Natural", "Causa 170% do ATK e ganha 1 Energia Natural, ate 3.", 170, { sageEnergy = 1 }),
    skill("Modo Sabio", "Causa 400% do ATK. Com 2 Energias, entra em Modo Sabio pelo resto da batalha: +25% de dano, imune a critico e revida 80% do ATK contra todo ataque recebido.", 400,
        { sageMode = true }),
    { "Sensor", "Inimigos nao conseguem esquivar dos ataques dele, e ele causa +12% de dano, subindo para +35% contra alvos protegidos por escudo." })
K[20094] = kit("atk",
    skill("Golpe de Barriga Cheia", "Causa 105% do ATK e cura 12% do dano causado.", 105, { healDamage = .12, healCap = .15 }),
    skill("Tigela Extra", "Causa 170% do ATK e cura 18% do dano causado.", 170, { healDamage = .18, healCap = .20 }),
    skill("Apetite Uzumaki", "Causa 300% do ATK, cura 30% do dano e limpa os proprios efeitos negativos.", 300,
        { healDamage = .30, healCap = .25, cleanseSelf = true }),
    { "Nunca Fico Sem Energia", "Ao derrotar um inimigo, recupera 20% da vida maxima e a carga inteira." })
K[20101] = kit("suporte",
    skill("Promessa", "Causa 100% do ATK.", 100),
    skill("Nunca Volto Atras", "Causa 150% do ATK; o Par recebe escudo de 12% da vida maxima e +15% de dano por 2 turnos.", 150,
        { pairBuff = true }),
    skill("Laco Inquebravel", "Causa 240% do ATK. Por 3 rodadas, os dois sofrem 30% menos dano e causam +25%.", 240,
        { pairLink = true }),
    { "Par de Uma Vida So", "No inicio da batalha forma Par com o aliado do slot vizinho. E definido uma unica vez e nunca e refeito. Se o Par cair, Naruto ganha +60% de ATK pelo resto da batalha." })
K[20035] = kit("assassino",
    skill("Shuriken de Corvos", "Tres cortes de 40% do ATK e aplica 1 Chama Negra.", 40, { hits = { 40, 40, 40 }, amaterasu = 1 }),
    skill("Tsukuyomi", "Causa 150% do ATK magico e o alvo perde a proxima acao.", 150, { magic = true, stun = 1 }),
    skill("Amaterasu", "Causa 260% do ATK magico e aplica 3 Chamas Negras.", 260, { magic = true, amaterasu = 3 }),
    { "Chamas que Nao se Apagam", "Cada Chama Negra causa 4% da vida maxima do alvo por turno, dobra a cada rodada e nao pode ser removida. Em troca, Itachi perde 6% da propria vida maxima por rodada." })
K[20032] = kit("assassino",
    skill("Palmas em Sequencia", "Comeca com 2 golpes de 35% do ATK. Cada basico seguido dobra a quantidade: 2, 4, 8, 16, 32 e 64; ao completar 64 reinicia em 2.", 35, { element = "gelo",  gentleFist = 35 }),
    skill("Pirueta Cortante", "Causa 160% do ATK e o alvo perde 20 SP.", 160, { element = "gelo",  drainSp = 20 }),
    skill("64 Palmas dos Oito Trigramas", "64 golpes de 8% do ATK; cada um rouba 2 SP. Por 2 turnos o alvo nao ganha SP de forma alguma.", 8, { element = "gelo",  sixtyFour = 8, spPerHitDrain = 2, noResource = true }),
    { "Punho Gentil", "Todo dano dela atravessa escudo e ignora 25% da defesa." })
K[20034] = kit("skill",
    skill("Petalas Cortantes", "Causa 90% do ATK magico.", 90, { magic = true }),
    skill("Sinal Mental", "Causa 150% do ATK magico e a proxima acao do alvo causa 30% menos dano.", 150, { magic = true, weaken = .30 }),
    skill("Shintenshin no Jutsu", "Assume o controle do alvo: ele usa a propria ultimate contra a equipe dele, com bonus igual ao DOBRO do ATK da Ino -- o golpe sai bem mais forte do que o original.", 0,
        { possess = true }),
    { "Rede Mental Yamanaka", "Enquanto Ino estiver viva, a equipe e imune a confusao, ilusao e controle mental. Cada acao de aliado concede 5 SP a ela." })
K[20119] = kit("skill",
    skill("Uma Lua", "Causa 90% do ATK em todos os inimigos da linha de frente e abre 1 Lua, ate 3.", 90, { element = "vento",  frontAll = true, moon = 1 }),
    skill("Duas Luas", "Causa 115% do ATK em todos os inimigos e abre mais 1 Lua.", 115, { element = "vento",  allEnemies = true, moon = 1 }),
    skill("Kamaitachi: Tres Luas", "Causa 120% do ATK em todos e arranca todos os bonus deles. Com 3 Luas abertas, aumenta o dano em 60% e ninguem pode receber bonus por 2 turnos.", 90, { element = "vento",  allEnemies = true, stripBuffs = true, moonFinisher = true }),
    { "Vento Contrario", "Cada Lua aberta reduz em 15% a carga que os inimigos acumulam." })
K[20102] = kit("skill",
    skill("Serpentes da Manga", "Tres mordidas de 35% do ATK e envenena 4% da vida maxima por 3 turnos.", 35,
        { hits = { 35, 35, 35 }, poison = { mag = .04, dur = 3 } }),
    skill("Kusanagi", "Causa 175% do ATK ignorando 35% da defesa.", 175, { ignoreDef = .35 }),
    skill("Edo Tensei", "Ressuscita o primeiro caido do campo com 50% da vida. Ele luta para Orochimaru por 3 rodadas, do proprio slot, e volta a cair quando o prazo acaba ou quando Orochimaru morre.", 0,
        { edoTensei = 4 }),
    { "Troca de Corpo", "Na primeira vez que morreria, reaparece com 30% da vida e sem efeitos negativos. Uma vez por batalha." })

-- ============================================================
-- Lote 2026-08-02 (b) -- personagens que ja tinham as quatro sequencias de
-- animacao prontas e lutavam com skill generica. Ganchos aprovados em
-- docs/PROPOSTAS_KITS_ARTE_PRONTA.md. Mesmas restricoes do lote anterior:
-- nenhuma habilidade move personagem de fileira e nenhuma cria corpo em campo.
-- ============================================================

-- Sabo -------------------------------------------------------
K[20105] = kit("atk",
    skill("Jab Incandescente", "Causa 100% do ATK e aplica 1 Brasa no alvo, ou 2 se critar. Cada Brasa acesa queima 5% da vida maxima do alvo todo inicio de turno; a partir de 3 ele tambem nao pode ser curado.", 100, { element = "fogo",  ember = 1 }),
    skill("Cruzado em Chamas", "Causa 175% do ATK e aplica 2 Brasas, ou 4 se critar.", 175, { element = "fogo",  ember = 2 }),
    skill("Punho da Revolucao", "Golpes de 100% do ATK em cadeia: cada um aplica 1 Brasa e tem 75% de chance de encadear outro. Nao para enquanto Sabo acertar.", 100, { element = "fogo",  emberChain = .75 }),
    { "Chamas da Revolucao", "Cada Brasa acesa aumenta em 50% o dano de Sabo contra aquele alvo e queima mais 5% da vida maxima dele todo inicio de turno, sem teto e desde a primeira Brasa. Golpe critico acende o dobro de Brasas. A queimadura nao pode ser removida." })
K[20107] = kit("suporte",
    skill("Ordem Direta", "Causa 85% do ATK e concede 12 SP ao aliado com maior ATK.", 85, { spStrongest = 12 }),
    skill("Plano de Batalha", "Causa 140% do ATK e concede +30% de dano ao aliado com maior ATK por 2 turnos.", 140,
        { buffStrongest = .30 }),
    skill("Chefe de Estado-Maior", "Custa 120 SP. Causa 230% do ATK e enche por completo o SP do aliado com maior ATK. Sem limite de usos.", 230,
        { royalOrder = true, spCost = 120 }),
    { "Comando Revolucionario", "Existe para o carregador da equipe agir antes e mais vezes. E a cada rodada em que Sabo nao for atingido, ele ganha +20% de ATK acumulado, sem teto." })
K[20108] = kit("atk",
    skill("Golpe Fraterno", "Causa 100% do ATK.", 100),
    skill("Elo de Irmaos", "Causa 190% do ATK e cura 8% da vida maxima do Irmao vinculado.", 190, { healBond = .08 }),
    skill("Herdeiro da Vontade", "Causa 345% do ATK. Se o Irmao ja tiver caido, causa 520%.", 345, { avenge = 520 }),
    { "Irmandade", "No inicio da batalha vincula-se ao aliado de maior ATK e recebe 25% do ATK dele. Se o Irmao cair, Sabo herda mais 30% do ATK original dele." })

-- Doflamingo -------------------------------------------------
K[20013] = kit("skill",
    skill("Fio Cortante", "Causa 95% do ATK.", 95),
    skill("Marionete", "Causa 150% do ATK; a proxima acao individual do alvo atinge um aliado dele e ele nao pode ser curado por 2 turnos.", 150,
        { confuse = true, healBlock = 2 }),
    skill("Espetaculo de Fios", "Causa 200% do ATK em todos; a proxima acao do alvo escolhido atinge a propria equipe.", 200,
        { allEnemies = true, confuse = true }),
    { "Dono dos Fios", "Enquanto Doflamingo estiver vivo, inimigo confundido tambem nao pode ser curado." })
K[20016] = kit("suporte",
    skill("Nota Desafinada", "Causa 85% do ATK.", 85),
    skill("Abrir o Show", "Nao ataca: toda a equipe recebe +25% de dano e +15% de critico por 2 turnos.", 0,
        { allAtkBuff = .25, allCrit = .15 }),
    skill("Grande Final", "Causa 190% do ATK em todos e renova o show por mais 2 turnos.", 190,
        { allEnemies = true, allAtkBuff = .25, allCrit = .15 }),
    { "Preco do Palco", "O carregado nao causa dano nenhum: o buff da equipe custa o turno inteiro de Doflamingo." })

-- Buggy ------------------------------------------------------
K[20008] = kit("assassino",
    skill("Faca da Sorte", "Causa 100% do ATK com 25% de critico adicional.", 100, { critBonus = .25 }),
    skill("Truque Duplo", "Dois golpes de 90% do ATK, cada um com 25% de critico adicional.", 90,
        { hits = { 90, 90 }, critBonus = .25 }),
    skill("Golpe de Mestre", "Causa 300% do ATK com critico garantido.", 300, { forceCrit = true }),
    { "Sorte do Palhaco", "Todos os golpes tem 25% de chance de critico alem do normal. Quando crita, ganha 8 SP." })
K[20004] = kit("skill",
    skill("Lamina Gelida", "Causa 85% do ATK e congela 15 SP do alvo.", 85, { drainSp = 15 }),
    skill("Corte de Alma", "Causa 145% do ATK, congela 25 SP e reduz em 40% o ganho de SP do alvo por 2 turnos.", 145,
        { drainSp = 25, spGainDown = .40 }),
    skill("Requiem Gelado", "Causa 130% do ATK em todos e congela 25 SP de cada inimigo.", 130,
        { allEnemies = true, drainSp = 30 }),
    { "Frio da Alma", "Cada ponto de SP congelado devolve 0,5 SP para Brook." })
K[20006] = kit("assassino",
    skill("Osso Preguicoso", "Causa 80% do ATK.", 80),
    skill("Blaster Ossudo", "Causa 140% do ATK magico ignorando escudo.", 140, { magic = true, bypassShield = true }),
    skill("Voce Vai Passar Um Mau Bocado", "Causa 250% do ATK magico ignorando escudo e 25% da defesa magica.", 250,
        { magic = true, bypassShield = true, ignoreDef = .25 }),
    { "Nao Vale a Pena", "Esquiva por completo do ataque dos DOIS primeiros inimigos que o atacarem. Recarrega a cada 3 rodadas. Cada esquiva concede 12 SP." })

-- Crocodile, Mihawk, Hancock, Ace ----------------------------
K[20011] = kit("skill",
    skill("Areia Seca", "Causa 90% do ATK e reduz em 25% a cura do alvo por 2 turnos.", 90, { healDown = .25 }),
    skill("Desidratacao", "Causa 150% do ATK mais 3% da vida maxima do alvo como dano verdadeiro.", 150,
        { trueMaxHp = .03, healDown = .30 }),
    skill("Deserto", "Causa 190% do ATK em todos e corta 40% da cura por 2 turnos.", 190,
        { allEnemies = true, healDown = .40 }),
    { "Sem Uma Gota", "O dano verdadeiro nao e reduzido por defesa nem absorvido por escudo." })
K[20077] = kit("atk",
    skill("Lamina Negra", "Causa 110% do ATK. Nunca crita, nunca erra e nao pode ser esquivado nem bloqueado.", 110,
        { flawless = true }),
    skill("Corte Preciso", "Causa 180% do ATK ignorando 25% da defesa. Nunca crita e nunca erra.", 180,
        { flawless = true, ignoreDef = .25 }),
    skill("O Melhor Espadachim", "Causa 315% do ATK ignorando 40% da defesa e atravessando escudo. Nunca crita e nunca erra.", 315,
        { flawless = true, ignoreDef = .40, bypassShield = true }),
    { "Olho de Falcao", "Nenhum golpe dele crita, mas tambem nenhum erra, e nenhuma esquiva, bloqueio ou anulacao funciona contra ele." })
K[20031] = kit("skill",
    skill("Olhar Encantador", "Causa 110% do ATK magico. Contra alvo com bonus ativo, atordoa por 1 turno.", 95,
        {}),
    skill("Beijo Mortal", "Causa 175% do ATK magico e atordoa alvo com bonus ativo.", 175, {}),
    skill("Pistola Escrava", "Causa 175% do ATK magico em todos. Cada inimigo com bonus ativo e atordoado por 1 turno.", 175,
        { magic = true, allEnemies = true, petrifyAll = true }),
    { "Ninguem Resiste", "Quem entra em campo confiante vira pedra: qualquer inimigo com bonus ativo perde a acao." })
K[20002] = kit("atk",
    skill("Punho de Fogo", "Causa 100% do ATK e queima 5% da vida maxima por 3 turnos.", 100, { element = "fogo",  burn = { mag = .05, dur = 3 } }),
    skill("Pistola de Fogo", "Causa 170% do ATK e queima 6% da vida maxima por 3 turnos.", 170, { element = "fogo",  burn = { mag = .06, dur = 3 } }),
    skill("Entei", "Causa 300% do ATK e queima 8% da vida maxima por 3 turnos.", 300, { element = "fogo",  burn = { mag = .08, dur = 3 } }),
    { "Fogo que Alastra", "Quando um inimigo queimado morre, a queimadura salta para o inimigo vivo mais proximo com a mesma intensidade." })

-- Zoro -------------------------------------------------------
K[20133] = kit("atk",
    skill("Corte de Asura", "Tres cortes de 58% do ATK, cada um critando sozinho.", 58, { hits = { 58, 58, 58 } }),
    skill("Seis Caminhos de Asura", "Seis cortes de 55% do ATK, ignorando 20% da defesa.", 55,
        { hits = { 55, 55, 55, 55, 55, 55 }, ignoreDef = .20 }),
    skill("Ashura: Makyusen", "Nove cortes de 62% do ATK; cada um crita sozinho, todos ignoram 25% da defesa e o ultimo ignora 50%.", 62,
        { hits = { 62, 62, 62, 62, 62, 62, 62, 62, 62 }, ignoreDef = .25, lastHitIgnoreDef = .50 }),
    { "Tres Cabecas, Seis Bracos", "Cada corte rola critico separadamente e recebe +15% de chance de critico, entao critico e acerto multiplo valem o dobro nele." })
K[20134] = kit("assassino",
    skill("Provocacao", "Causa 120% do ATK.", 120),
    skill("Corte do Duelo", "Causa 210% do ATK.", 210),
    skill("Fim do Duelo", "Causa 420% do ATK ignorando 40% da defesa. Se o Rival morrer, escolhe outro na hora.", 420,
        { ignoreDef = .40, rerival = true }),
    { "So Me Interessa Um", "Escolhe um Rival no inicio da batalha: causa +80% de dano contra ele e 15% menos contra todos os outros. Ao derrubar o Rival, escolhe outro imediatamente." })
K[20136] = kit("atk",
    skill("Corte do Ronin", "Causa 100% do ATK.", 100),
    skill("Lamina Sem Mestre", "Causa 170% do ATK.", 170),
    skill("Caminho Solitario", "Causa 340% do ATK ignorando 25% da defesa.", 340, { ignoreDef = .25 }),
    { "Sem Mestre", "Ganha 50% de ATK permanente para cada personagem que cai em campo, dos dois lados." })

-- Luffy ------------------------------------------------------
K[20055] = kit("assassino",
    skill("Arranhao", "Causa 105% do ATK.", 105),
    skill("Patada Dupla", "Dois golpes de 85% do ATK.", 85, { hits = { 85, 85 } }),
    skill("Sete Vidas", "Causa 250% do ATK e cura 15% do dano causado.", 250, { healDamage = .20, healCap = .20 }),
    { "Sete Vidas", "Sobrevive a um golpe fatal com 1 de vida ate 3 vezes por batalha, perdendo 20% do ATK a cada vez." })
K[20066] = kit("atk",
    skill("Garra do Dragao", "Causa 95% do ATK em todos os inimigos da linha de frente.", 95, { frontAll = true }),
    skill("Sopro Oriental", "Causa 110% do ATK em todos os inimigos.", 110, { allEnemies = true }),
    skill("Danca do Dragao", "Causa 155% do ATK em todos os inimigos.", 120,
        { allEnemies = true }),
    { "Ano do Dragao", "Todos os golpes dele atingem varios inimigos de uma vez, em troca de dano individual baixo." })
K[20056] = kit("tank",
    skill("Tapa Molhado", "Causa 95% do ATK.", 95),
    skill("Mergulho", "Causa 150% do ATK e cura 10% da vida maxima.", 150, { selfHealOnce = .10 }),
    skill("Tsunami de Borracha", "Devolve em area todo o dano que Sabo acumulou sofrendo: 180% do ATK mais 60% de tudo que ele recebeu na batalha. Depois zera o acumulado.", 180,
        { allEnemies = true, spendSoaked = .60 }),
    { "Encharcado", "Sofre 20% mais dano, devolve 40% ao agressor na hora e GUARDA o restante. A ultimate despeja tudo que ele absorveu de uma vez." })

-- Nami -------------------------------------------------------
K[20088] = kit("suporte",
    skill("Brisa do Mar", "Causa 85% do ATK e concede 10 SP ao aliado com menos SP.", 85, { element = "agua",  spLowest = 10 }),
    skill("Guarda-Sol", "Nao ataca: o aliado mais ferido fica imune a proxima ultimate inimiga por 2 rodadas.", 0, { element = "agua",  parasol = 1 }),
    skill("Toldo da Tripulacao", "Causa 170% do ATK e concede a toda a equipe imunidade a proxima ultimate inimiga por 2 rodadas.", 170, { element = "agua",  parasolAll = true }),
    { "Sombra Protetora", "Cada ultimate inimiga anulada pelo Guarda-Sol concede 20 SP a Nami e cura 8% da equipe." })
K[20089] = kit("skill",
    skill("Chamada Oral", "Causa 90% do ATK e aplica Licao de Casa por 3 turnos.", 90, { homework = 3 }),
    skill("Prova Surpresa", "Causa 165% do ATK e aplica Licao de Casa por 3 turnos no alvo.", 165,
        { homework = 3 }),
    skill("Conselho de Classe", "Causa 210% do ATK em todos os inimigos.", 210,
        { allEnemies = true }),
    { "Licao de Casa", "Todo inimigo marcado sofre 4% da vida maxima toda vez que AGE. Quem nao estudou, paga na hora de responder." })

-- Naruto -----------------------------------------------------
K[20112] = kit("assassino",
    skill("Chidori de Contato", "Causa 105% do ATK ignorando 60% da defesa, mas so atinge a linha de frente.", 105, { element = "eletrico",  ignoreDef = .60 }),
    skill("Chidori Nagashi", "Causa 175% do ATK ignorando toda a defesa.", 175, { element = "eletrico",  ignoreDef = 1 }),
    skill("Kirin", "Causa 265% do ATK ignorando toda a defesa e atravessando escudo.", 265, { element = "eletrico",  ignoreDef = .60, bypassShield = true }),
    { "Corrente Direta", "Nenhuma defesa reduz o dano dele, mas ele nunca alcanca a linha de tras inimiga." })
-- Praia + Chidori: agua conduz eletricidade. Nada de queimadura, que nao tinha
-- relacao nenhuma nem com a skin nem com o personagem.
K[20113] = kit("skill",
    skill("Respingo", "Causa 95% do ATK magico e deixa o alvo Encharcado por 3 turnos.", 95, { element = "agua",  magic = true, soak = 3 }),
    skill("Chidori na Agua", "Causa 170% do ATK magico. Se o alvo estiver Encharcado, a corrente salta para todos os outros Encharcados por 80%.", 170, { element = "agua",  magic = true, soak = 3, chainSoaked = 80 }),
    skill("Kirin da Mare", "Causa 320% do ATK magico no alvo e 140% em ate 2 outros Encharcados. Contra alvo seco, causa 190%.", 320, { element = "agua",  magic = true, chainSoaked = 140, dryRatio = 190, soak = 3 }),
    { "A Agua Conduz", "Causa 30% mais dano contra alvos Encharcados. Todo golpe dele molha o alvo." })
K[20116] = kit("assassino",
    skill("Marca do Odio", "Causa 100% do ATK e marca o alvo como Alvo do Odio.", 100, { hateMark = true }),
    skill("Cortes Encadeados", "Dois golpes de 90% do ATK e renova a marca.", 90, { hits = { 90, 90 }, hateMark = true }),
    skill("Vinganca", "Causa 330% do ATK contra o Alvo do Odio; contra qualquer outro, causa 220%.", 220, { hateStrike = 330 }),
    { "Laco de Odio", "O Alvo do Odio sofre +20% de dano de TODA a equipe, e todo golpe do Sasuke nele e critico garantido. Quando ele morre, Sasuke recupera vida e SP totais, ganha +25% de dano permanente contra marcados e marca sozinho o proximo inimigo mais ferido." })
K[20095] = kit("atk",
    skill("Soco Direto", "Causa 130% do ATK.", 130),
    skill("Rasengan", "Causa 230% do ATK.", 230),
    skill("Kage Bunshin Rendan", "Quatro golpes de 100% do ATK.", 100, { hits = { 100, 100, 100, 100 } }),
    { "Ninja Numero Um Hiperativo", "Kit-base honesto e sem truque, feito para ser a referencia do personagem." })

-- Jujutsu Kaisen e Dragon Ball -------------------------------
K[20117] = kit("skill",
    skill("Desmembrar", "Causa 110% do ATK ignorando 30% da defesa.", 110, { ignoreDef = .30 }),
    skill("Cortar", "Dois cortes de 95% do ATK, cada um ignorando 30% da defesa.", 95,
        { hits = { 95, 95 }, ignoreDef = .30 }),
    skill("Santuario Malevolente", "Abre o dominio por 2 rodadas: todos os inimigos perdem 20% da vida maxima por rodada, automaticamente, sem Sukuna gastar acao.", 0,
        { shrine = 2 }),
    { "Dominio Sem Barreira", "O Santuario corta sozinho a cada rodada, atravessa escudo e defesa e nao pode ser removido. Sukuna continua agindo normalmente enquanto ele estiver aberto." })
K[20018] = kit("atk",
    skill("Golpe Timido", "Causa 80% do ATK.", 80),
    skill("Masenko Hesitante", "Causa 140% do ATK magico.", 140, { magic = true }),
    skill("Potencial Desperto", "Causa 260% do ATK magico.", 260, { magic = true }),
    { "Crianca Relutante", "Comeca com 20% menos ATK. Cada vez que sofre um golpe ganha 24% de ATK permanente, sem teto: quanto mais apanha, mais perigoso fica." })

-- ============================================================
-- Lote 2026-08-03 (c)
-- ============================================================

-- Sasuke Cavaleiro: o Susanoo dobra a cada carregado/ultimate e cobra 10% da
-- vida maxima. E uma armadura que cresce enquanto o corpo se esgota.
K[20111] = kit("tank",
    skill("Corte do Espectro", "Causa 130% do ATK. Com o Susanoo de pe, causa 195%.", 130,
        { susanooRatio = 195 }),
    skill("Costelas do Susanoo", "Causa 165% do ATK e DOBRA o Susanoo. O custo de 6% sai do proprio escudo; sem escudo, ergue com 35% da vida maxima, custa 6% de vida e cura 15%.", 165,
        { susanooGrow = true }),
    skill("Susanoo Completo: Yasaka", "Causa 360% do ATK e DOBRA o Susanoo, ao custo de 6% tirado do proprio escudo.", 360,
        { susanooGrow = true }),
    { "Armadura de Chakra", "Enquanto o Susanoo estiver de pe, Sasuke e imune a controle e o escudo nao expira por tempo. Quando ele quebra, METADE de todo o dano que absorveu na batalha e despejado no inimigo com a maior defesa. Sem Susanoo, Sasuke sofre 20% mais dano." })

-- Katakuri: tank ofensivo. Nao morre porque enxerga o golpe antes, e converte
-- cada esquiva em dano.
K[20036] = kit("tank",
    skill("Mogura Mochi", "Causa 115% do ATK. Se esquivou desde a ultima acao, causa 200% com critico garantido.", 115,
        { afterDodge = 200, critAfterDodge = true }),
    skill("Ryu Mochi", "Causa 180% do ATK e o corpo se remodela: escudo de 12% da vida maxima.", 180,
        { selfShield = .12 }),
    skill("Zangiri Mochi", "Causa 300% do ATK mais 70% para cada Visao acumulada. Consome todas.", 300,
        { consumeVisions = 70 }),
    { "Presciencia", "Esquiva por completo o primeiro ataque de cada rodada, sem rolagem. Cada esquiva cura 5% da vida maxima e acumula 1 Visao. Nunca cai de costas: a primeira vez que morreria, sobrevive com 1 de vida." })

-- Law: a ultimate rouba os atributos de quem estiver batendo mais forte em campo.
K[20038] = kit("skill",
    skill("Injection Shot", "Causa 100% do ATK e cura 20% do dano causado.", 100,
        { healDamage = .20, healCap = .15 }),
    skill("Gamma Knife", "Causa 170% do ATK ignorando toda a defesa e atravessando escudo: o corte e interno.", 170,
        { ignoreDef = 1, bypassShield = true }),
    skill("Shambles", "Custa 150 SP. Troca ATK e defesas de Law com os do personagem de MAIOR ATK em campo, dos dois times, pelo resto da batalha.", 0,
        { spCost = 150, swapStats = true }),
    { "Sala de Operacao", "Enquanto Law estiver vivo, o inimigo com maior ATK causa 20% menos dano. Depois do Shambles, Law sofre 30% mais dano pelo resto da batalha: os atributos sao dele, o corpo nao." })

-- Chopper Natal: cura de EMERGENCIA. Tudo que ele cura e sobre a vida FALTANTE,
-- nao sobre a maxima -- quase inutil em aliado saudavel, decisivo em quem esta
-- morrendo. E o complemento da Sakura, que cura sobre a vida maxima.
K[20010] = kit("suporte",
    skill("Diagnostico", "Causa 60% do ATK e cura o aliado mais ferido em 8% da vida que esta FALTANDO nele.", 60,
        { healMissingLowest = .08 }),
    skill("Rumble Ball: Guard Point", "Nao ataca: cura todos os aliados em 10% da vida faltante e remove um efeito negativo de cada um.", 0,
        { healMissingAll = .10, cleanseAll = true }),
    skill("Cirurgia de Emergencia", "Nao ataca: cura o aliado mais ferido em 45% da vida faltante e o deixa imune a morte por 1 rodada.", 0,
        { healMissingLowest = .45, deathWard = 2 }),
    { "Medico do Bando", "No inicio de cada rodada cura de graca, sem gastar acao, o aliado mais ferido em 2% da vida faltante. O primeiro aliado que morreria na batalha sobrevive com 15% da vida." })

M.KITS = K


function M.get(id) return K[tonumber(id)] end
function M.has(id) return K[tonumber(id)] ~= nil end
function M.all() return K end
function M.ids()
    local out = {}
    for id in pairs(K) do out[#out + 1] = id end
    table.sort(out)
    return out
end

return M
