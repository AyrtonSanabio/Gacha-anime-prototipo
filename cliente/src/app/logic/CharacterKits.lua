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
    skill("Soco da Revolta", "Causa 100% do ATK. O dano aumenta em 10% para cada 10% de vida que Luffy perdeu.", 100),
    skill("Raiva Crescente", "Causa 170% do ATK com o mesmo bonus de vida perdida.", 170),
    skill("Explosao de Furia", "Causa 320% do ATK com o mesmo bonus de vida perdida.", 320),
    { "Quanto Mais Ferido", "Todos os golpes recebem +10% de dano para cada 10% de vida perdida." })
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
    { "Comeco da Jornada", "Kit propositalmente simples e de baixo poder." })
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
    { "Ginga", "Cada golpe adicional da ultimate faz sua propria rolagem de critico." })
K[20047] = kit("suporte", skill("Passo de Bloco", "Causa 85% do ATK.", 85),
    skill("Ala do Carnaval", "Causa 140% do ATK.", 140),
    skill("Desfile da Tripulacao", "Causa 180% do ATK e aumenta o dano dos aliados em 15% por 2 turnos.", 180, { allAtkBuff = .15 }),
    { "Bateria da Tripulacao", "A cada 3 acoes de aliados, todos recebem 8 SP e o aliado com menos vida cura 5%." })
K[20049] = kit("atk", skill("Golpe de Alta Tecnologia", "Causa 100% do ATK e ganha 1 carga de Liberdade.", 100, { freedom = 1 }),
    skill("Impulso Egghead", "Causa 175% do ATK e ganha 2 cargas de Liberdade.", 175, { freedom = 2 }),
    skill("Forma Livre", "Causa 300% do ATK e consome Liberdade: cada carga acrescenta 35% do ATK.", 300, { consumeFreedom = 35 }),
    { "Liberdade", "Acumula ate 5 cargas com ataques; a ultimate converte todas em dano." })
K[20050] = kit("atk", skill("Cacador de Gigantes", "Causa 100% do ATK. A cada terceiro basico no mesmo alvo, causa mais 12% da vida maxima dele.", 100, { elbafBasic = true }),
    skill("Machado de Elbaf", "Causa 180% do ATK e ignora 20% da defesa.", 180, { ignoreDef = .20 }),
    skill("Queda do Gigante", "Causa 300% do ATK mais 18% da vida maxima do alvo e ignora 30% da defesa.", 300, { trueMaxHp = .18, ignoreDef = .30 }),
    { "Exterminador de Tanks", "O dano percentual usa a vida maxima do alvo e nao e reduzido por defesa." })
K[20052] = kit("atk", skill("Tabela", "Causa 80% do ATK proprio mais 20% do maior ATK entre aliados vivos.", 80, { allyAtk = .20 }),
    skill("Chute Colocado", "Causa 165% do ATK.", 165),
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
K[20064] = kit("atk", skill("Round Crescente", "Comeca causando 25% do ATK. Cada acao ofensiva bem-sucedida dobra permanentemente o multiplicador, sem limite.", 100, { muayScale = true }),
    skill("Cotovelada Crescente", "Causa 165% do ATK multiplicado pela escalada atual e depois dobra a escalada.", 165, { muayScale = true }),
    skill("Joelhada do Ultimo Round", "Causa 360% do ATK multiplicado pela escalada atual, ignora 35% da defesa e nao reinicia a sequencia.", 360, { muayScale = true, ignoreDef = .35 }),
    { "Rounds Sem Limite", "Multiplicador inicial 0,25x; cada acao ofensiva dobra a escala e ela nunca reinicia durante a luta." })
K[20065] = kit("suporte", skill("Presente Pequeno", "Causa 80% do ATK e ganha 1 Presente.", 80, { gifts = 1 }),
    skill("Saco de Presentes", "Causa 145% do ATK e ganha 2 Presentes.", 145, { gifts = 2 }),
    skill("Noite de Entregas", "Causa 230% do ATK e ganha 2 Presentes adicionais.", 230, { gifts = 2 }),
    { "Espalhar Alegria", "Ao chegar a 3 Presentes, consome 3: o aliado com menos vida recebe escudo de 12% e 15 SP." })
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
K[20072] = kit("atk", skill("Chute Direto", "Causa 100% do ATK.", 100), skill("Chute Giratorio", "Causa 165% do ATK.", 165),
    skill("Troca de Linha", "Custa 150 SP, causa 250% do ATK e troca a posicao do alvo com outro inimigo vivo da outra linha.", 250, { spCost = 150, swapTarget = true }),
    { "Controle de Espaco", "A ultimate custa mais que o padrao porque altera a formacao inimiga." })
K[20075] = kit("assassino", skill("Saque", "Causa 100% do ATK ignorando escudos.", 100, { bypassShield = true }),
    skill("Cortada", "Causa 170% do ATK ignorando escudos.", 170, { bypassShield = true }),
    skill("Ricochete Impossivel", "Ignora escudos e ricocheteia por 220%, 175%, 140%, 110%, 90% e 70%; depois volta ao alvo inicial por 180%.", 220, { bounce = {220,175,140,110,90,70}, returnHit = 180, bypassShield = true }),
    { "Bola Imparavel", "Todo dano deste personagem atravessa escudos." })

-- Sasuke
K[20115] = kit("assassino",
    skill("Saque Instantaneo", "Teleporta ate o alvo e causa 100% do ATK.", 100),
    skill("Cortes Dimensionais", "Dois cortes de 85% do ATK; cada golpe pode critar separadamente.", 85,
        { hits = {85,85} }),
    skill("Investida do Rinnegan", "Quatro ataques de 60%, 70%, 80% e 120% do ATK, ignorando 20% da defesa.", 60,
        { hits = {60,70,80,120}, ignoreDef = .20 }),
    { "Passo Dimensional", "Kit ofensivo: as acoes sempre procuram um inimigo valido e nunca usam cura em si mesmo." })

-- Vegeta
K[20123] = kit("tank",
    skill("Golpe de Ki Azul", "Causa 95% do ATK e concede 1 Pressao Azul. Cada carga da 4% de reducao de dano e 5% de dano causado, ate 5.", 95,
        { bluePressure = 1 }),
    skill("Barreira do Orgulho", "Causa 165% do ATK e cria escudo de 12% da vida maxima. Abaixo de 50% da vida, o escudo vira 20% e concede 2 Pressoes Azuis.", 165,
        { selfShield = .12, selfShieldLow = .20, bluePressureLow = 2 }),
    skill("Evolucao Blue", "Cura 20% da vida, cria escudo de 30%, concede 5 Pressoes Azuis e, por uma rodada, atrai os basicos e carregados inimigos, ganhando 8 SP por golpe recebido.", 0,
        { selfHealOnce = .20, selfShield = .30, bluePressure = 5, blueTaunt = true }),
    { "Principe Inabalavel", "A cada 10% da vida maxima perdida de forma acumulada, ganha 4% de DEF e 3% de ATK permanentes, sem limite. A primeira queda abaixo de 30% remove os efeitos negativos e concede escudo de 15%." })

-- Crocodile e Franky: aprovados em KITS_TANKS_APROVADOS.md, implementados 2026-08-02.
K[20012] = kit("tank",
    skill("Cobranca", "Causa 85% do ATK e aplica 1 Divida por 3 turnos, ate 4. Cada Divida reduz em 5% o dano do alvo contra os aliados de Crocodile, mas nao contra ele.", 85,
        { debt = 1 }),
    skill("Acordo Irrecusavel", "Causa 150% do ATK e aplica 2 Dividas. Contra alvo com 4 Dividas causa 200% e obriga o proximo basico ou carregado dele a atingir Crocodile.", 150,
        { debt = 2, debtEnforce = true }),
    skill("O Dono da Cidade", "Cria escudo de 35% da vida maxima por 2 turnos. Enquanto durar, transfere ao escudo 40% do dano dos aliados com 50% de reducao. Ao terminar, cada inimigo com Divida sofre 40% do ATK por carga.", 0,
        { selfShield = .35, cityBoss = true }),
    { "Codigo da Familia", "Quando um inimigo com Divida ataca um aliado, Crocodile ganha 5 SP e cura 1,5% da vida maxima por carga do atacante, uma vez por acao." })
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
K[20126] = kit("assassino", skill("Rastro da Presa", "Causa 110% do ATK. Se atingir a presa aleatoria, aumenta o limiar de execucao em 4 pontos.",110,{preyThreshold=4}), skill("Corte do Cacador", "Causa 190%, ignora 25% da defesa e aumenta em 8 pontos o limiar contra a presa.",190,{ignoreDef=.25,preyThreshold=8}), skill("Abate Sombrio", "Causa 320%, ignora 35% da defesa e executa a presa abaixo do limiar acumulado.",320,{ignoreDef=.35,preyExecute=true}), {"Cacada Aleatoria","Comeca com uma presa aleatoria e limiar de 8%, ate 40%. Ao executar, cura 25%, ganha 50 SP e escolhe nova presa."})
K[20127] = kit("tank", skill("Espada Pesada", "Causa 70% do ATK mais 60% da DEF.",70,{defRatio=.60}), skill("Interposicao", "Protege o aliado com menos vida; intercepta o proximo golpe e reduz o dano em 40%.",0,{guardAlly=true}), skill("Furia do Berserker", "Custa 120 SP, cria escudo igual a 40% do ATK inimigo total e depois devolve 35% do dano absorvido a uma linha.",0,{spCost=120,enemyAtkShield=.40}), {"Fortaleza Emprestada","Recebe 25% da DEF dos outros aliados da linha de frente e converte 40% dessa DEF emprestada em ATK. Criticos sofridos causam 30% menos dano."})
K[20128] = kit("atk", skill("Corte do Presente", "Causa 100% e rouba o primeiro bonus do alvo.",100,{stealBuff=1}), skill("Saque Natalino", "Causa 170% e rouba ate 2 bonus.",170,{stealBuff=2}), skill("Banquete Roubado", "Causa 240%, quebra 20% da defesa e concede ao time +15% dano e +15% critico por 2 turnos.",240,{ignoreDef=.20,allAtkBuff=.15,allCrit=.15}), {"Ladrao de Buffs","O primeiro inimigo com bonus atingido a cada acao perde um bonus para Zoro."})

-- Nami
K[29] = kit("skill", skill("Bastao Climatico", "Causa 90% do ATK.",90), skill("Rajada", "Causa 150% e reduz 10% do ATK do alvo por 1 turno.",150,{weaken=.10}), skill("Trovao Simples", "Causa 230% a todos os inimigos.",230,{allEnemies=true}), {"Boa Pontaria","Recebe 10% de precisao. Kit inicial propositalmente simples."})
K[20078] = kit("skill", skill("Coelho Branco", "Causa 90% do ATK.",90), skill("Beba-me", "Causa 145% do ATK.",145), skill("Regra do Pais das Maravilhas", "Custa 130 SP. Por uma rodada, inimigos so podem usar ataques basicos; por 2 turnos causam 10% menos dano.",0,{spCost=130,aliceLock=true,allEnemyWeaken=.10}), {"Atrasada para o Cha","Cada ataque carregado ou ultimate convertido em basico concede 10 SP, uma vez por inimigo."})
K[20079] = kit("skill", skill("Fagulha da Bruxa", "Causa 90% do ATK.",90), skill("Pocao Invertida", "Causa 140%; o proximo bonus numerico recebido pelo alvo vira penalidade.",140,{invertBuff=true}), skill("Caldeirao Reverso", "Por 2 rodadas, os tres primeiros bonus dos inimigos viram penalidades. Neste turno, bonus numericos dos aliados ficam 25% maiores.",0,{teamInvert=3,amplifyBuff=.25}), {"Alquimia Favoravel","Durante o turno da ultimate, aumenta em 25% os bonus numericos recebidos por aliados."})
K[20080] = kit("suporte", skill("Nota Aguda", "Causa 80% do ATK.",80), skill("Refrao", "Causa 130% e concede 10 SP ao aliado com menos SP.",130,{spLowest=10}), skill("Bis", "Custa 80 SP e repete a ultimate de um aliado vivo aleatorio com 70% de eficacia, sem gastar o SP dele.",0,{spCost=80,repeatAllyUlt=.70}), {"Ritmo Acelerado","Gera 25% mais SP por ataques."})
K[20081] = kit("skill", skill("Clausula Dolorosa", "Causa 95% do ATK.",95), skill("Contrato Individual", "Causa 140% e marca por 2 turnos: carregado custa 10% da vida maxima e ultimate custa 20% antes de agir.",140,{devilContract=true}), skill("Contrato Coletivo", "Custa 120 SP. Por uma rodada, todos os inimigos pagam 8% da vida ao usar carregado e 15% ao usar ultimate; se morrerem, nao agem.",0,{spCost=120,allDevilContract=true}), {"Cobradora","Cura 20% da vida paga pelos inimigos e ganha 10 SP uma vez por acao inimiga."})
K[20083] = kit("skill", skill("Susto", "Causa 90% e tem 30% de chance de fazer o proximo basico do alvo atingir um aliado.",90,{confuseChance=.30}), skill("Confusao Garantida", "Causa 150%; a proxima acao individual do alvo atinge um aliado dele.",150,{confuse=true}), skill("Noite do Caos", "Custa 150 SP. Por uma rodada, todos os ataques basicos e carregados inimigos atingem a propria equipe; ultimates funcionam normalmente.",0,{spCost=150,allConfuse=true}), {"Rir do Caos","Cada ataque entre inimigos concede 10 SP e cura 5% da vida maxima."})
K[20085] = kit("suporte", skill("Servir Cha", "Causa 100% do ATK e cura 4% da vida do aliado mais ferido.",100,{healLowest=.04}), skill("Cha Restaurador", "So e consumido se um aliado estiver abaixo de 60%: cura 12% da vida e remove um efeito negativo.",0,{healBelow=.60,healLowest=.12,cleanse=true,holdIfNoHeal=true}), skill("Hora do Cha", "Custa 80 SP. Por 2 rodadas, 45% de toda cura recebida por inimigos e dividida entre aliados.",0,{spCost=80,stealHealing=.45}), {"Etiqueta Reversa","Quando um inimigo e curado, o aliado com menos vida recebe cura igual a 50% desse valor."})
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
    skill("Roxo", "Causa 265% do ATK magico, atravessa escudos, ignora 40% da defesa magica e nao pode ser esquivado nem anulado.", 265,
        { magic = true, bypassShield = true, ignoreDef = .40, unstoppable = true }),
    { "Infinito", "O primeiro ataque recebido em cada rodada tem 70% de chance de ser anulado por completo. Cada anulacao concede 10 SP." })
K[20023] = kit("skill",
    skill("Recado", "Causa 85% do ATK e marca o alvo com Contrato por 3 turnos.", 85, { contract = 3 }),
    skill("Proposta Irrecusavel", "Causa 150% do ATK. Contra alvo com Contrato, rouba 25 SP e entrega ao aliado com menos SP.", 150,
        { contractDrain = 25 }),
    skill("Contrato Aberto", "Causa 180% do ATK. Por 2 rodadas os aliados causam +50% contra alvos com Contrato; se um marcado cair, a equipe ganha 20 SP.", 180,
        { contract = 3, contractOpen = 2 }),
    { "Ninguem Toca no Chefe", "Todo inimigo que atacar Gojo recebe Contrato automaticamente." })
K[20024] = kit("atk",
    skill("Jab de Aquecimento", "Causa 100% do ATK e tem 25% de chance de derrubar o alvo, que perde a proxima acao.", 100,
        { knockdown = .25 }),
    skill("Cotovelada Rodada", "Causa 175% do ATK e tem 50% de chance de derrubar o alvo.", 175, { knockdown = .50 }),
    skill("Nocaute Tecnico", "Causa 340% do ATK. Se o alvo ja caiu 3 vezes nesta batalha, e eliminado na hora.", 340,
        { koExecute = 3 }),
    { "Contagem", "Cada queda do mesmo alvo aumenta em 20% a chance da proxima. Ninguem pode cair duas vezes seguidas: precisa agir uma vez entre as quedas." })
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
    { "Lenda dos Saiyajins", "Ao chegar a 60% do SP ou cair abaixo de 70% da vida, transforma: +70% de ATK, +20% de critico, e passa a perder 1% da vida maxima por rodada." })
K[20030] = kit("assassino",
    skill("Reacao Automatica", "Causa 100% do ATK, ou 180% se tiver esquivado desde a ultima acao.", 100, { afterDodge = 180 }),
    skill("Corpo Livre", "Causa 150% do ATK e garante a esquiva do proximo ataque recebido, respondendo com 100% do ATK.", 150,
        { dodgeNext = 1, counterOnDodge = 100 }),
    skill("Punho Prateado", "Causa 280% do ATK mais 50% para cada esquiva acumulada na batalha. Zera a contagem.", 280,
        { consumeDodges = 50 }),
    { "Instinto Superior", "20% de chance de anular qualquer ataque recebido. Cada esquiva aumenta a chance em 5%, ate 45%, e concede 15 SP." })
K[20020] = kit("atk",
    skill("Golpe Contido", "Causa 95% do ATK. Dano baixo de proposito.", 95),
    skill("Masenko", "Causa 150% do ATK magico.", 150, { magic = true }),
    skill("Kamehameha Pai e Filho", "Causa 260% do ATK mais 55% para cada carga de Furia, consumindo todas. Com um Goku vivo na equipe, causa mais 50%.", 260,
        { consumeFury = 55, gokuBond = .50 }),
    { "Potencial Oculto", "Cada vez que um aliado sofre dano, ganha 2 Furias, ate 12; cada Furia da +10% de dano. Quando um aliado cai, ganha 4 de uma vez." })
K[20019] = kit("skill",
    skill("Anotacao Rapida", "Causa 90% do ATK e reduz em 15% o dano do alvo por 1 turno.", 90, { weaken = .15 }),
    skill("Pose do Grande Saiyaman", "Causa 140% do ATK e concede +15% de critico a toda a equipe por 2 turnos.", 140,
        { allCrit = .15 }),
    skill("Revelacao", "Causa 280% do ATK e quebra o disfarce.", 280, { reveal = true }),
    { "Identidade Secreta", "Enquanto disfarcado sofre 30% menos dano e nunca e alvo de ultimates inimigas. Ao usar a ultimate perde a protecao e ganha +40% de ATK pelo resto da batalha." })

-- One Piece --------------------------------------------------
K[20037] = kit("assassino",
    skill("Yasakani no Magatama", "Quatro lasers de 35% do ATK distribuidos entre inimigos diferentes, cada um critando sozinho.", 35,
        { magic = true, bounce = { 35, 35, 35, 35 } }),
    skill("Ama no Murakumo", "Causa 190% do ATK ignorando 30% da defesa.", 190, { ignoreDef = .30 }),
    skill("Yata no Kagami", "Causa 320% do ATK no alvo e 40% em todos os outros inimigos.", 320, { othersSplash = 40 }),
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
    { "Energia da Multidao", "Cada acao de qualquer personagem em campo concede 1 Empolgacao. A cada 5, ganha +10% de dano permanente." })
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
    skill("Palmas em Sequencia", "Comeca com 2 golpes de 35% do ATK. Cada basico seguido dobra a quantidade: 2, 4, 8, 16, 32 e 64; ao completar 64 reinicia em 2.", 35,
        { gentleFist = 35 }),
    skill("Pirueta Cortante", "Causa 160% do ATK e o alvo perde 20 SP.", 160, { drainSp = 20 }),
    skill("64 Palmas dos Oito Trigramas", "64 golpes de 8% do ATK; cada um rouba 2 SP. Por 2 turnos o alvo nao ganha SP de forma alguma.", 8,
        { sixtyFour = 8, spPerHitDrain = 2, noResource = true }),
    { "Punho Gentil", "Todo dano dela atravessa escudo e ignora 25% da defesa." })
K[20033] = kit("skill",
    skill("Movimento da Dama", "Causa 100% do ATK e pode escolher qualquer inimigo, frente ou fundo.", 100),
    skill("Xeque", "Causa 165% do ATK; contra alvo abaixo de 40% da vida, ignora 40% da defesa.", 165, { lowHpIgnoreDef = .40 }),
    skill("Xeque-Mate", "Causa 320% do ATK mais 90% para cada peca capturada. Se o alvo ficar abaixo de 30% da vida depois do golpe, e eliminado.", 320,
        { perFallen = 90, mateExecute = .30 }),
    { "A Peca Mais Poderosa", "Escolhe qualquer inimigo ignorando a protecao da linha de frente e causa +10% de dano para cada inimigo ja derrotado nesta batalha." })
K[20034] = kit("skill",
    skill("Petalas Cortantes", "Causa 90% do ATK magico.", 90, { magic = true }),
    skill("Sinal Mental", "Causa 150% do ATK magico e a proxima acao do alvo causa 30% menos dano.", 150, { magic = true, weaken = .30 }),
    skill("Shintenshin no Jutsu", "Assume o controle do alvo: ele usa a propria ultimate contra a equipe dele. Ino perde a proxima acao e sofre dano dobrado ate voltar ao corpo.", 0,
        { possess = true }),
    { "Rede Mental Yamanaka", "Enquanto Ino estiver viva, a equipe e imune a confusao, ilusao e controle mental. Cada acao de aliado concede 5 SP a ela." })
K[20119] = kit("skill",
    skill("Uma Lua", "Causa 90% do ATK em todos os inimigos da linha de frente e abre 1 Lua, ate 3.", 90,
        { frontAll = true, moon = 1 }),
    skill("Duas Luas", "Causa 115% do ATK em todos os inimigos e abre mais 1 Lua.", 115, { allEnemies = true, moon = 1 }),
    skill("Kamaitachi: Tres Luas", "Causa 120% do ATK em todos e arranca todos os bonus deles. Com 3 Luas abertas, aumenta o dano em 60% e ninguem pode receber bonus por 2 turnos.", 90,
        { allEnemies = true, stripBuffs = true, moonFinisher = true }),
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
    skill("Jab Incandescente", "Causa 100% do ATK e aplica 1 Brasa no alvo. Ao acumular 3 Brasas, o alvo queima 6% da vida maxima por turno e nao pode ser curado por 2 turnos.", 100,
        { ember = 1 }),
    skill("Cruzado em Chamas", "Causa 175% do ATK e aplica 2 Brasas.", 175, { ember = 2 }),
    skill("Punho da Revolucao", "Causa 360% do ATK e aplica 3 Brasas de uma vez.", 360, { ember = 3 }),
    { "Chamas da Revolucao", "Cada Brasa acesa aumenta em 15% o dano de Sabo contra aquele alvo. A queimadura das 3 Brasas nao pode ser removida." })
K[20106] = kit("atk",
    skill("Toque de Primeira", "Causa 90% do ATK mais 12% para cada aliado vivo.", 90, { perAliveAlly = 12 }),
    skill("Chute Colocado", "Causa 160% do ATK mais 15% para cada aliado vivo.", 160, { perAliveAlly = 15 }),
    skill("Jogada Ensaiada", "Causa 250% do ATK mais 18% por aliado vivo e concede escudo de 10% da vida maxima a toda a equipe.", 250,
        { perAliveAlly = 12, allShield = .08 }),
    { "Time Inteiro em Campo", "Quanto mais aliados vivos, mais forte cada golpe. Sozinho, Sabo e o mais fraco do elenco." })
K[20107] = kit("suporte",
    skill("Ordem Direta", "Causa 85% do ATK e concede 12 SP ao aliado com maior ATK.", 85, { spStrongest = 12 }),
    skill("Plano de Batalha", "Causa 140% do ATK e concede +30% de dano ao aliado com maior ATK por 2 turnos.", 140,
        { buffStrongest = .30 }),
    skill("Chefe de Estado-Maior", "Causa 230% do ATK e enche por completo o SP do aliado com maior ATK. Uma vez por batalha.", 230,
        { royalOrder = true }),
    { "Comando Revolucionario", "Nao busca dano proprio: existe para o carregador da equipe agir antes e mais vezes." })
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
    { "Dono dos Fios", "Cada inimigo que ataca a propria equipe concede 10 SP a Doflamingo." })
K[20014] = kit("tank",
    skill("Linha Parasita", "Causa 90% do ATK e prende o alvo como Parasita por 3 turnos.", 90, { parasite = 3 }),
    skill("Divisao de Dor", "Causa 155% do ATK e renova o Parasita.", 155, { parasite = 3 }),
    skill("Sofra Por Mim", "Causa 220% do ATK e, por 3 rodadas, 60% de todo dano que Doflamingo sofrer e repassado ao Parasita.", 220,
        { parasite = 3, parasiteShare = .60 }),
    { "Parasita", "Enquanto o Parasita viver, 35% do dano recebido por Doflamingo e repassado a ele." })
K[20016] = kit("suporte",
    skill("Nota Desafinada", "Causa 85% do ATK.", 85),
    skill("Abrir o Show", "Nao ataca: toda a equipe recebe +25% de dano e +15% de critico por 2 turnos.", 0,
        { allAtkBuff = .25, allCrit = .15 }),
    skill("Grande Final", "Causa 190% do ATK em todos e renova o show por mais 2 turnos.", 190,
        { allEnemies = true, allAtkBuff = .25, allCrit = .15 }),
    { "Preco do Palco", "O carregado nao causa dano nenhum: o buff da equipe custa o turno inteiro de Doflamingo." })

-- Buggy ------------------------------------------------------
K[20007] = kit("tank",
    skill("Corte em Pedacos", "Causa 95% do ATK.", 95),
    skill("Separacao", "Causa 150% do ATK e cura 8% da vida maxima.", 150, { healDamage = .20, healCap = .10 }),
    skill("Palhaco Imortal", "Causa 240% do ATK e limpa todos os proprios efeitos negativos.", 240, { cleanseSelf = true }),
    { "Corpo em Pedacos", "Sofre 30% menos dano de ataques fisicos diretos. Dano magico, continuo, verdadeiro e percentual passa normalmente." })
K[20008] = kit("assassino",
    skill("Faca da Sorte", "Causa 100% do ATK com 25% de critico adicional.", 100, { critBonus = .25 }),
    skill("Truque Duplo", "Dois golpes de 90% do ATK, cada um com 25% de critico adicional.", 90,
        { hits = { 90, 90 }, critBonus = .25 }),
    skill("Golpe de Mestre", "Causa 300% do ATK com critico garantido.", 300, { forceCrit = true }),
    { "Sorte do Palhaco", "Todos os golpes tem 25% de chance de critico alem do normal. Quando crita, ganha 8 SP." })
K[20009] = kit("assassino",
    skill("Faca Voadora", "Causa 125% do ATK no inimigo com menos vida, em qualquer fileira.", 125),
    skill("Chuva de Facas", "Tres facas de 85% do ATK no inimigo com menos vida.", 85, { hits = { 85, 85, 85 } }),
    skill("Alvo Certeiro", "Causa 380% do ATK no inimigo com menos vida, ignora 30% da defesa e elimina alvo abaixo de 25% da vida.", 380, { ignoreDef = .30, mateExecute = .25 }),
    { "Sempre o Mais Fraco", "Ignora a protecao da linha de frente e persegue sempre o inimigo com menos vida." })

-- Brook ------------------------------------------------------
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
    { "Nao Vale a Pena", "Esquiva por completo do primeiro ataque dos DOIS primeiros inimigos que o atacarem. Cada esquiva concede 12 SP." })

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
    skill("Punho de Fogo", "Causa 100% do ATK e queima 5% da vida maxima por 3 turnos.", 100,
        { burn = { mag = .05, dur = 3 } }),
    skill("Pistola de Fogo", "Causa 170% do ATK e queima 6% da vida maxima por 3 turnos.", 170,
        { burn = { mag = .06, dur = 3 } }),
    skill("Entei", "Causa 300% do ATK e queima 8% da vida maxima por 3 turnos.", 300,
        { burn = { mag = .08, dur = 3 } }),
    { "Fogo que Alastra", "Quando um inimigo queimado morre, a queimadura salta para o inimigo vivo mais proximo com a mesma intensidade." })

-- Zoro -------------------------------------------------------
K[20133] = kit("atk",
    skill("Corte de Asura", "Tres cortes de 42% do ATK, cada um critando sozinho.", 42, { hits = { 42, 42, 42 } }),
    skill("Seis Caminhos de Asura", "Seis cortes de 40% do ATK.", 40, { hits = { 40, 40, 40, 40, 40, 40 } }),
    skill("Ashura: Makyusen", "Nove cortes de 45% do ATK; cada um crita sozinho e o ultimo ignora 40% da defesa.", 45,
        { hits = { 45, 45, 45, 45, 45, 45, 45, 45, 45 }, lastHitIgnoreDef = .40 }),
    { "Tres Cabecas, Seis Bracos", "Cada corte rola critico separadamente, entao critico e acerto multiplo valem o dobro nele." })
K[20134] = kit("assassino",
    skill("Provocacao", "Causa 100% do ATK.", 100),
    skill("Corte do Duelo", "Causa 175% do ATK.", 175),
    skill("Fim do Duelo", "Causa 330% do ATK ignorando 30% da defesa.", 330, { ignoreDef = .30 }),
    { "So Me Interessa Um", "Escolhe um Rival no inicio da batalha: causa +50% de dano contra ele e 20% menos contra todos os outros." })
K[20136] = kit("atk",
    skill("Corte do Ronin", "Causa 100% do ATK.", 100),
    skill("Lamina Sem Mestre", "Causa 170% do ATK.", 170),
    skill("Caminho Solitario", "Causa 340% do ATK ignorando 25% da defesa.", 340, { ignoreDef = .25 }),
    { "Sem Mestre", "Ganha 30% de ATK permanente para cada personagem que cai em campo, dos dois lados." })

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
    skill("Tsunami de Borracha", "Causa 260% do ATK em todos os inimigos.", 260, { allEnemies = true }),
    { "Encharcado", "Sofre 20% mais dano, mas devolve 40% de todo dano recebido ao agressor. Agua conduz nos dois sentidos." })

-- Nami -------------------------------------------------------
K[20088] = kit("suporte",
    skill("Brisa do Mar", "Causa 85% do ATK e concede 10 SP ao aliado com menos SP.", 85, { spLowest = 10 }),
    skill("Guarda-Sol", "Nao ataca: o aliado mais ferido fica imune a proxima ultimate inimiga por 2 rodadas.", 0,
        { parasol = 1 }),
    skill("Toldo da Tripulacao", "Causa 170% do ATK e concede a toda a equipe imunidade a proxima ultimate inimiga por 2 rodadas.", 170,
        { parasolAll = true }),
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
    skill("Chidori de Contato", "Causa 105% do ATK ignorando 60% da defesa, mas so atinge a linha de frente.", 105,
        { ignoreDef = .60 }),
    skill("Chidori Nagashi", "Causa 175% do ATK ignorando toda a defesa.", 175, { ignoreDef = 1 }),
    skill("Kirin", "Causa 265% do ATK ignorando toda a defesa e atravessando escudo.", 265,
        { ignoreDef = .60, bypassShield = true }),
    { "Corrente Direta", "Nenhuma defesa reduz o dano dele, mas ele nunca alcanca a linha de tras inimiga." })
K[20113] = kit("skill",
    skill("Faisca Solar", "Causa 90% do ATK magico e queima 4% da vida maxima por 3 turnos.", 90,
        { magic = true, solarBurn = .04 }),
    skill("Chama Crescente", "Causa 160% do ATK magico e queima 4% por 3 turnos.", 160, { magic = true, solarBurn = .04 }),
    skill("Amaterasu Solar", "Causa 280% do ATK magico e queima 5% por 3 turnos.", 280, { magic = true, solarBurn = .05 }),
    { "Quanto Mais Ferido, Mais Queima", "A queimadura dele causa 0,5% adicional da vida maxima para cada 10% de vida perdida pelo alvo, ate 2%." })
K[20116] = kit("assassino",
    skill("Marca do Odio", "Causa 100% do ATK e marca o alvo como Alvo do Odio.", 100, { hateMark = true }),
    skill("Cortes Encadeados", "Dois golpes de 90% do ATK e renova a marca.", 90, { hits = { 90, 90 }, hateMark = true }),
    skill("Vinganca", "Causa 330% do ATK contra o Alvo do Odio; contra qualquer outro, causa 220%.", 220, { hateStrike = 330 }),
    { "Laco de Odio", "Quando o Alvo do Odio morre, Sasuke recupera toda a vida e todo o SP." })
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
    skill("Santuario Malevolente", "Abre o dominio por 3 rodadas: todos os inimigos sofrem 9% da vida maxima por rodada, automaticamente, sem Sukuna gastar acao.", 0,
        { shrine = 3 }),
    { "Dominio Sem Barreira", "O Santuario corta sozinho a cada rodada, atravessa escudo e defesa e nao pode ser removido. Sukuna continua agindo normalmente enquanto ele estiver aberto." })
K[20018] = kit("atk",
    skill("Golpe Timido", "Causa 80% do ATK.", 80),
    skill("Masenko Hesitante", "Causa 140% do ATK magico.", 140, { magic = true }),
    skill("Potencial Desperto", "Causa 260% do ATK magico.", 260, { magic = true }),
    { "Crianca Relutante", "Comeca com 20% menos ATK. Cada vez que sofre um golpe ganha 16% de ATK permanente, sem teto: quanto mais apanha, mais perigoso fica." })

M.KITS = K

function M.get(id) return K[tonumber(id)] end

-- Quem ignora a protecao da linha de frente na escolha de alvo.
-- Hinata Rainha do Xadrez alcanca qualquer casa; Usopp e sniper e mira o fundo.
local ANY_ROW = { [20033] = "any", [20121] = "back", [20009] = "any", [20112] = "front" }

function M.rowRule(unit) return unit and ANY_ROW[unit.id] or nil end
function M.has(id) return K[tonumber(id)] ~= nil end

local SPECIAL_STATUS = {
    graceMark = { label="Marcado", short="MAR", polarity="negative", color={235,105,90} },
    wetMark = { label="Molhado", short="MOL", polarity="negative", color={90,175,245} },
    damageDown = { label="Dano reduzido", short="DAN", polarity="negative", color={225,105,105} },
    weakenIncoming = { label="Ataque enfraquecido", short="FRA", polarity="negative", color={220,125,125} },
    ultTax = { label="Ultimate mais cara", short="SP+", polarity="negative", color={220,120,120} },
    basicOnly = { label="Somente básico", short="BAS", polarity="negative", color={215,125,100} },
    confused = { label="Confusão", short="CON", polarity="negative", color={210,115,220} },
    devilContract = { label="Contrato", short="CTR", polarity="negative", color={195,80,105} },
    spGainDown = { label="Ganho de SP reduzido", short="SP-", polarity="negative", color={215,115,115} },
    noResource = { label="Sem SP/carga", short="0SP", polarity="negative", color={225,95,95} },
    healDown = { label="Cura reduzida", short="CUR", polarity="negative", color={215,105,105} },
    shieldDown = { label="Escudo reduzido", short="ESC", polarity="negative", color={215,105,105} },
    invertBuff = { label="Próximo buff invertido", short="INV", polarity="negative", color={205,105,190} },
    dodgeNext = { label="Esquiva preparada", short="ESQ", polarity="positive", color={110,205,165} },
    counterGuard = { label="Contra-ataque preparado", short="REV", polarity="positive", color={110,205,165} },
    teamCounter = { label="Proteção por contra-ataque", short="PRO", polarity="positive", color={105,195,225} },
    meditate = { label="Meditação", short="MED", polarity="positive", color={115,205,180} },
    damageBuff = { label="Dano aumentado", short="ATK", polarity="positive", color={120,220,145} },
    amplifyBuff = { label="Buffs ampliados", short="AMP", polarity="positive", color={120,215,155} },
    stealHealing = { label="Roubo de cura", short="RCR", polarity="positive", color={115,215,155} },
    guardianBasic = { label="Interposicao", short="20%", polarity="positive", color={105,195,225} },
    guardianWall = { label="Muralha", short="50%", polarity="positive", color={105,195,225} },
    guardianFortress = { label="Fortaleza", short="100%", polarity="positive", color={95,185,235} },
    plates = { label="Placas", short="PLC", polarity="positive", color={150,195,220} },
    warMachine = { label="Maquina de Guerra", short="80%", polarity="positive", color={225,155,90} },
    bluePressure = { label="Pressao Azul", short="AZL", polarity="positive", color={95,165,240} },
    blueTaunt = { label="Orgulho Blue", short="ATR", polarity="positive", color={95,165,240} },
    -- lote 2026-08-02
    contract = { label="Contrato", short="CTT", polarity="negative", color={120,150,255} },
    temperature = { label="Temperatura", short="TMP", polarity="negative", color={255,140,80} },
    amaterasu = { label="Chama Negra", short="AMT", polarity="negative", color={80,60,90} },
    pacified = { label="Pacificado", short="PAZ", polarity="negative", color={255,180,90} },
    healBlock = { label="Cura bloqueada", short="XCU", polarity="negative", color={215,105,105} },
    shadows = { label="Sombras", short="SMB", polarity="positive", color={110,95,160} },
    mahoraga = { label="Adaptacao", short="ADP", polarity="positive", color={150,130,200} },
    fury = { label="Furia", short="FUR", polarity="positive", color={255,215,80} },
    hype = { label="Empolgacao", short="EMP", polarity="positive", color={255,150,200} },
    sage = { label="Energia Natural", short="NAT", polarity="positive", color={140,220,140} },
    sageMode = { label="Modo Sabio", short="SAB", polarity="positive", color={255,180,90} },
    moons = { label="Luas", short="LUA", polarity="positive", color={190,210,255} },
    dodges = { label="Instinto", short="INS", polarity="positive", color={200,225,255} },
    ssjForm = { label="Super Saiyajin", short="SSJ", polarity="positive", color={255,215,80} },
    concentrate = { label="Concentracao", short="KI+", polarity="positive", color={120,190,255} },
    disguised = { label="Disfarcado", short="DSF", polarity="positive", color={150,200,255} },
    knockdown = { label="Quedas", short="KO", polarity="negative", color={235,120,90} },
    debt = { label="Divida", short="DIV", polarity="negative", color={200,170,90} },
    debtForced = { label="Cobrado", short="COB", polarity="negative", color={200,150,80} },
    cityBoss = { label="Dono da Cidade", short="DON", polarity="positive", color={210,180,100} },
    frankyRebuild = { label="Escudo reserva", short="RES", polarity="positive", color={120,200,230} },
    ember = { label="Brasa", short="BRA", polarity="negative", color={255,130,60} },
    parasite = { label="Parasita", short="PAR", polarity="negative", color={225,120,220} },
    homework = { label="Licao de Casa", short="LIC", polarity="negative", color={230,170,90} },
    parasol = { label="Guarda-Sol", short="SOL", polarity="positive", color={255,220,120} },
    shrine = { label="Santuario", short="SAN", polarity="negative", color={190,60,70} },
    hateMark = { label="Alvo do Odio", short="ODI", polarity="negative", color={200,70,90} },
}

function M.statusList(unit)
    local out = {}
    for key, state in pairs(unit.special or {}) do
        local meta = SPECIAL_STATUS[key]
        if meta and type(state) == "table" and (state.turns == nil or state.turns > 0) then
            out[#out + 1] = {
                key = key, label = meta.label, short = meta.short,
                polarity = meta.polarity, color = meta.color, dur = state.turns,
            }
        end
    end
    table.sort(out, function(a, b) return a.label < b.label end)
    return out
end

local function alive(combat, list) return combat.aliveMembers(list or {}) end

local function lowest(list, score)
    local best, value
    for _, unit in ipairs(list) do
        local current = score(unit)
        if best == nil or current < value then best, value = unit, current end
    end
    return best
end

local function addSp(unit, amount)
    unit.sp = math.max(0, math.min(unit.maxSp or 100, (unit.sp or 0) + amount))
end

local function heal(unit, pct)
    local amount = math.floor((unit.maxHp or 0) * pct)
    if M.adjustHealing then amount = M.adjustHealing(unit, amount) end
    unit.hp = math.min(unit.maxHp, unit.hp + amount)
    return amount
end

local function applyShield(Effects, unit, pct)
    return Effects.apply(unit, "shield", { mag = pct, dur = 2 })
end

local function effect(unit, key, value, turns)
    unit.special = unit.special or {}
    unit.special[key] = { value = value, turns = turns or 1 }
end

local function active(unit, key)
    local value = unit.special and unit.special[key]
    return value and (value.turns == nil or value.turns > 0) and value or nil
end

local NEGATIVE_FX = { stun = true, silence = true, control = true, burn = true,
    poison = true, bleed = true, debuff = true }

-- remove efeitos negativos do alvo; `limit` nil = todos
local function removeNegatives(unit, limit)
    local removed = 0
    for index = #(unit._fx or {}), 1, -1 do
        if NEGATIVE_FX[unit._fx[index].key] then
            table.remove(unit._fx, index)
            removed = removed + 1
            if limit and removed >= limit then break end
        end
    end
    return removed
end

-- Recursos acumulaveis genericos (Sombras, Furia, Empolgacao, Luas, Esquivas...).
-- Guardados como { value = n } sem `turns`, entao nao expiram no tickUnit.
local function stackValue(unit, key)
    local state = unit.special and unit.special[key]
    return state and state.value or 0
end

local function addStack(unit, key, amount, cap)
    if not amount or amount == 0 then return end
    unit.special = unit.special or {}
    local state = unit.special[key]
    if not state then state = { value = 0 }; unit.special[key] = state end
    state.value = state.value + amount
    if cap then state.value = math.min(cap, state.value) end
    if state.value < 0 then state.value = 0 end
end

local function clearStack(unit, key)
    if unit.special then unit.special[key] = nil end
end

-- quantos inimigos do time adversario ja cairam (Hinata Rainha do Xadrez)
local function fallenEnemies(unit)
    local battle = unit._battle
    if not battle then return 0 end
    local foes = unit.team == "player" and battle.enemy or battle.player
    local count = 0
    for _, foe in ipairs(foes) do if foe.hp <= 0 then count = count + 1 end end
    return count
end

-- Pressao Azul (Vegeta SSJ Blue): cargas permanentes, teto de 5
local BLUE_MAX = 5

local function bluePressure(unit)
    local state = unit.special and unit.special.bluePressure
    return state and state.value or 0
end

local function addBluePressure(unit, amount)
    if amount <= 0 then return end
    unit.special = unit.special or {}
    local state = unit.special.bluePressure
    if not state then state = { value = 0 }; unit.special.bluePressure = state end
    state.value = math.min(BLUE_MAX, state.value + amount)
end

local MIND_FX = { confused = true, stun = true, silence = true, control = true }

-- Mente Inabalavel (Luffy Monge): nenhum efeito negativo cola nele, e cada um
-- impedido vira SP e cura -- no maximo uma vez por acao inimiga.
local function monkWard(target, key)
    if target.id ~= 20057 or not NEGATIVE_FX[key] then return false end
    target.special = target.special or {}
    if not target.special.wardUsed then
        target.special.wardUsed = true
        addSp(target, 8)
        target.hp = math.min(target.maxHp, target.hp + math.floor(target.maxHp * .04))
    end
    return true
end

function M.transformEffect(target, key, opts)
    if monkWard(target, key) then return "__blocked", opts end
    -- Mahoraga: adaptacao permanente ao ultimo tipo sofrido
    local adapted = target.special and target.special.mahoraga
    if adapted and adapted.value == key then return "__blocked", opts end
    if target.special then target.special.lastDebuffKey = key end
    -- Rede Mental Yamanaka: a equipe da Ino nao sofre tecnica mental
    if MIND_FX[key] and target._battle then
        local allies = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20034 and ally.hp > 0 then return "__blocked", opts end
        end
    end
    if target.id == 20130 and (active(target, "guardianWall") or active(target, "guardianFortress"))
            and (key == "stun" or key == "silence" or key == "control") then
        return "__blocked", opts
    end
    if (key == "buff" or key == "crit") and active(target, "invertBuff") then
        local original = key
        target.special.invertBuff = nil
        key = "debuff"
        opts.stat = opts.stat or (original == "crit" and "crit" or "atk")
    end
    if key == "buff" and target._battle then
        local allies = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(allies) do
            local amp = active(ally, "amplifyBuff")
            if amp then opts.mag = (opts.mag or 0) * (1 + amp.value); break end
        end
    end
    return key, opts
end

function M.adjustHealing(target, amount)
    -- Rasenshuriken: corte que nao cicatriza
    if active(target, "healBlock") then return 0 end
    local down = active(target, "healDown")
    if down then amount = math.floor(amount * (1 - down.value)) end
    -- Gojo Onsen: cada Temperatura reduz 10% da cura
    local temp = stackValue(target, "temperature")
    if temp > 0 then amount = math.floor(amount * math.max(.4, 1 - temp * .08)) end
    -- Megumi: cacador de mortos-vivos
    local battle = target._battle
    if battle then
        local foes = target.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.id == 20076 and foe.hp > 0 then amount = math.floor(amount * .55); break end
        end
    end
    if amount > 0 then
        target.special = target.special or {}
        target.special.healedThisRound = true
    end
    local battle = target._battle
    if battle and amount > 0 then
        local enemy = target.team == "player" and battle.enemy or battle.player
        for _, nami in ipairs(enemy) do
            if nami.id == 20085 and nami.hp > 0 then
                local allies = nami.team == "player" and battle.player or battle.enemy
                local recipient = lowest(alive({ aliveMembers = function(list) return list end }, allies), function(unit) return unit.hp / unit.maxHp end)
                if recipient then
                    local share = active(nami, "stealHealing") and .30 or .50
                    recipient.hp = math.min(recipient.maxHp, recipient.hp + math.floor(amount * share))
                end
                break
            end
        end
    end
    return amount
end

function M.adjustShield(target, amount)
    local down = active(target, "shieldDown")
    return down and math.floor(amount * (1 - down.value)) or amount
end

function M.prepareBattle(battle)
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            local custom = M.get(unit.id)
            unit.special = {}
            if custom then
                unit.type = custom.class or unit.type
                local cost = custom.ultimate.spCost or 100
                unit.maxSp = cost
                unit.sp = math.min(unit.sp or 0, cost)
                if unit.id == 20064 then unit.special.muayMult = .25 end
                if unit.id == 20046 then unit.special.capoeiraStep = 1 end
                if unit.id == 20049 then unit.special.freedom = 0 end
                if unit.id == 20065 then unit.special.gifts = 0 end
                if unit.id == 20126 then unit.special.preyThreshold = 8 end
                if unit.id == 20132 then
                    unit.special.plates = { value = 6 }
                    unit.special.modularArmed = true
                end
                if unit.id == 20032 then unit.special.gentleStep = 1 end
                if unit.id == 20018 then
                    unit.special.gohanBase = unit.atk or 0
                    unit.atk = math.floor((unit.atk or 0) * .80)
                end
                if unit.id == 20134 then
                    local foes = unit.team == "player" and battle.enemy or battle.player
                    local pick
                    for _, foe in ipairs(foes) do
                        if foe.hp > 0 and (not pick or (foe.atk or 0) > (pick.atk or 0)) then pick = foe end
                    end
                    unit.special.rivalSlot = pick and pick.slot or nil
                end
                if unit.id == 20108 then
                    local allies = unit.team == "player" and battle.player or battle.enemy
                    local best
                    for _, ally in ipairs(allies) do
                        if ally ~= unit and ally.hp > 0 and (not best or (ally.atk or 0) > (best.atk or 0)) then best = ally end
                    end
                    if best then
                        unit.special.bondSlot = best.slot
                        unit.special.bondAtk = best.atk or 0
                        unit.atk = (unit.atk or 0) + math.floor((best.atk or 0) * .25)
                    end
                end
                if unit.id == 20055 then unit.special.lives = { value = 3 } end
                if unit.id == 20017 then
                    unit._shield = math.floor(unit.maxHp * .25)
                    unit._shieldTurns = 99
                    unit.special.frankyArmed = true
                end
                if unit.id == 20101 then
                    -- Par definido UMA vez, pelo slot vizinho; nunca refeito depois
                    local allies = unit.team == "player" and battle.player or battle.enemy
                    local best
                    for _, ally in ipairs(allies) do
                        if ally ~= unit and ally.hp > 0 then
                            local distance = math.abs((ally.slot or 0) - (unit.slot or 0))
                            if not best or distance < best.distance
                                    or (distance == best.distance and (ally.slot or 0) < best.slot) then
                                best = { slot = ally.slot, distance = distance }
                            end
                        end
                    end
                    unit.special.pairSlot = best and best.slot or nil
                end
                if unit.id == 20019 then unit.special.disguised = { value = 1 } end
                if unit.id == 20029 then
                    -- Lenda dos Saiyajins: comeca 15% mais fraco, fora de forma
                    unit.special.ssjBaseAtk = unit.atk or 0
                    unit.atk = math.floor((unit.atk or 0) * 1)
                end
                if unit.id == 20118 then unit.special.catalogSlot = nil end
                if unit.id == 20123 then
                    -- bases guardadas para o ganho permanente do Principe Inabalavel
                    unit.special.blueBaseAtk = unit.atk or 0
                    unit.special.blueBaseDefP = unit.defPhysical or unit.def or 0
                    unit.special.blueBaseDefM = unit.defMagical or unit.def or 0
                    unit.special.blueLastHp = unit.hp
                    unit.special.blueLoss = 0
                end
            end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        local frontDef = 0
        for _, unit in ipairs(team) do
            if unit.slot <= 3 and unit.id ~= 20127 and unit.hp > 0 then
                frontDef = frontDef + (unit.defPhysical or unit.def or 0)
            end
        end
        for _, unit in ipairs(team) do
            if unit.id == 20127 then
                local borrowed = math.floor(frontDef * .25)
                unit.defPhysical = (unit.defPhysical or unit.def or 0) + borrowed
                unit.defMagical = (unit.defMagical or unit.def or 0) + borrowed
                unit.def = unit.defPhysical
                unit.atk = unit.atk + math.floor(borrowed * .40)
            end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            if unit.id == 20126 then
                local foes = unit.team == "player" and battle.enemy or battle.player
                local candidates = {}
                for _, foe in ipairs(foes) do if foe.hp > 0 then candidates[#candidates + 1] = foe end end
                if #candidates > 0 then unit.special.preySlot = candidates[math.random(#candidates)].slot end
            end
        end
    end
end

-- Par fixo do Naruto Valentine: definido uma unica vez, nunca refeito.
function M.pairedAlly(battle, unit)
    if not unit.special then return nil end
    local slot = unit.special.pairSlot
    if not slot then return nil end
    local allies = unit.team == "player" and battle.player or battle.enemy
    for _, ally in ipairs(allies) do
        if ally.slot == slot and ally.hp > 0 then return ally end
    end
    return nil
end

-- Efeitos de inicio/fim de turno do lote 2026-08-02 (dano continuo, regeneracao
-- e custos proprios). Roda no tickUnit, antes das duracoes serem decrementadas.
local function tickNewKits(unit)
    if unit.hp <= 0 then return end
    unit.special = unit.special or {}
    unit.special.healedThisRound = nil
    unit.special.knockedLast = nil
    unit.special.wardUsed = nil
    unit.special.debtPaidThisAction = nil
    if unit.id == 20131 then unit.special.infinityUsed = nil end
    if unit.id == 20037 then unit.special.lightUsed = nil end

    -- Santuario Malevolente: o dominio corta sozinho, toda rodada, sem acao.
    if active(unit, "shrine") then
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .09))
    end
    -- Licao de Casa: quem age sem ter estudado, paga na hora de responder.
    if active(unit, "homework") then
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .04))
    end

    -- Gojo Onsen: Temperatura queima e o dono se cura de parte
    local temp = stackValue(unit, "temperature")
    if temp > 0 then
        local burn = math.floor(unit.maxHp * .010 * temp)
        unit.hp = math.max(1, unit.hp - burn)
        local battle = unit._battle
        if battle then
            local foes = unit.team == "player" and battle.enemy or battle.player
            for _, foe in ipairs(foes) do
                if foe.id == 20025 and foe.hp > 0 then
                    foe.hp = math.min(foe.maxHp, foe.hp + math.floor(burn * .05)); break
                end
            end
        end
    end
    -- Itachi: Chamas Negras dobram a cada rodada e nao saem
    local flames = stackValue(unit, "amaterasu")
    if flames > 0 then
        local mult = unit.special.amaterasuMult or 1
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .04 * flames * mult))
        unit.special.amaterasuMult = math.min(16, mult * 2)
    end
    if unit.id == 20035 then
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .06))  -- doenca terminal
    end
    if unit.id == 20100 and unit.hp / unit.maxHp <= .50 then
        unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .10))
    end
    if unit.id == 20029 then
        if active(unit, "ssjForm") then
            unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .01))
        elseif (unit.sp or 0) >= math.floor((unit.maxSp or 100) * .60) or unit.hp / unit.maxHp < .70 then
            effect(unit, "ssjForm", true, 99)
            unit.atk = math.floor((unit.special.ssjBaseAtk or unit.atk) * 1)
        end
    end
end

function M.tickUnit(unit)
    tickNewKits(unit)
    local fortress = active(unit, "guardianFortress")
    if fortress and fortress.turns == 1 then
        unit.hp = math.min(unit.maxHp, unit.hp + math.floor((fortress.damageReceived or 0) * .30))
        unit._shield = math.max(unit._shield or 0, math.floor(unit.maxHp * .15))
        unit._shieldTurns = math.max(unit._shieldTurns or 0, 2)
    end
    for key, state in pairs(unit.special or {}) do
        if type(state) == "table" and state.turns then
            state.turns = state.turns - 1
            if state.turns <= 0 then unit.special[key] = nil end
        end
    end
end

function M.outgoingMultiplier(attacker, target)
    local mult = 1
    if attacker.id == 20040 then
        mult = mult * (1 + math.floor((1 - attacker.hp / attacker.maxHp) * 10 + .0001) * .10)
    elseif attacker.id == 20064 then
        mult = mult * (attacker.special.muayMult or .25)
    elseif attacker.id == 20067 and (target.type == "suporte" or target.type == "skill") then
        mult = mult * (target.hp / target.maxHp < .5 and 1.45 or 1.30)
    elseif attacker.id == 20070 and attacker.hp / attacker.maxHp > .70 then
        mult = mult * 1.08
    elseif attacker.id == 20123 then
        mult = mult * (1 + bluePressure(attacker) * .05)
    elseif attacker.id == 20020 then
        mult = mult * (1 + stackValue(attacker, "fury") * .10)          -- Gohan SSJ2
    elseif attacker.id == 20093 then
        mult = mult * (1 + stackValue(attacker, "hypeBonus") * .10)     -- Naruto Carnaval
    elseif attacker.id == 20100 then
        mult = mult * (attacker.hp / attacker.maxHp > .50 and 1.30 or 1) -- Seis Caminhos
    elseif attacker.id == 20033 then
        mult = mult * (1 + fallenEnemies(attacker) * .10)               -- Hinata Xadrez
    elseif attacker.id == 20118 then
        mult = mult * (1 + stackValue(attacker, "catalog") * .06)       -- Tashigi
    elseif attacker.id == 20027 and target.type == "skill" then
        mult = mult * 1.25                                              -- Duelo de Rajadas
    end
    if attacker.id == 20029 and active(attacker, "ssjForm") then mult = mult * 1.70 end
    if attacker.id == 20105 then mult = mult * (1 + stackValue(target, "ember") * .15) end
    if attacker.id == 20134 and attacker.special then
        mult = mult * (target.slot == attacker.special.rivalSlot and 1.50 or .80)
    end
    if attacker.id == 20116 and active(target, "hateMark") then mult = mult * 1.15 end
    if attacker.id == 20099 and active(attacker, "sageMode") then mult = mult * 1.25 end
    if attacker.id == 20099 then mult = mult * ((target._shield or 0) > 0 and 1.35 or 1.12) end
    if active(attacker, "concentrate") then
        local state = attacker.special.concentrate
        mult = mult * (1 + (state.value or 1.20))
        attacker.special.concentrate = nil
    end
    if active(attacker, "pacified") then mult = mult * .60 end
    -- Divida do Crocodile: o devedor bate menos nos ALIADOS dele, nunca nele.
    local debts = stackValue(attacker, "debt")
    if debts > 0 and target.id ~= 20012 and attacker._battle then
        local defenders = target.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(defenders) do
            if ally.id == 20012 and ally.hp > 0 then
                mult = mult * math.max(.50, 1 - debts * .05)
                if not attacker.special.debtPaidThisAction then
                    attacker.special.debtPaidThisAction = true
                    addSp(ally, 5)
                    ally.hp = math.min(ally.maxHp, ally.hp + math.floor(ally.maxHp * .015 * debts))
                end
                break
            end
        end
    end
    -- Contrato Aberto (Gojo Mafia): a equipe inteira bate mais no alvo marcado
    if active(target, "contract") and attacker._battle then
        local allies = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20023 and ally.hp > 0 and active(ally, "contractOpen") then
                mult = mult * 1.50; break
            end
        end
    end
    if active(target, "graceMark") then mult = mult * 1.20 end
    if active(target, "wetMark") then mult = mult * 1.15 end
    if active(attacker, "damageBuff") then mult = mult * (1 + active(attacker, "damageBuff").value) end
    if active(attacker, "damageDown") then mult = mult * (1 - active(attacker, "damageDown").value) end
    if target._battle and (attacker.sp or 0) >= 30 then
        local defenders = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(defenders) do
            if ally.id == 20090 and ally.hp > 0 then mult = mult * .90; break end
        end
    end
    return mult
end

function M.incomingMultiplier(target, attacker, action, actionToken)
    local mult = 1
    local enemyCount = 0
    if target.id == 20039 then mult = mult end
    if target.id == 20125 and target._battle then
        for _, unit in ipairs(target.team == "player" and target._battle.enemy or target._battle.player) do
            if unit.hp > 0 then enemyCount = enemyCount + 1 end
        end
        mult = mult * math.max(.72, 1 - math.max(0, enemyCount - 1) * .03)
    end
    if target.id == 20123 then
        mult = mult * math.max(.20, 1 - bluePressure(target) * .04)
        if active(target, "blueTaunt") and action ~= "dot" then addSp(target, 8) end
    end
    if target.id == 20019 and active(target, "disguised") then mult = mult * .70 end
    if target.id == 20007 and action ~= "dot" then mult = mult * .70 end
    if target.id == 20056 and action ~= "dot" and action ~= "counter" then
        mult = mult * 1.20
        actionToken = actionToken or {}
        if attacker and attacker.hp > 0 and not actionToken._wetThorns then
            actionToken._wetThorns = true
            attacker.hp = math.max(0, attacker.hp - math.floor((target.atk or 0) * .40))
        end
    end
    if target.id == 20014 and target._battle and action ~= "dot" then
        local share = active(target, "parasiteShare") and .60 or .35
        local foes = target.team == "player" and target._battle.enemy or target._battle.player
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and active(foe, "parasite") then
                actionToken = actionToken or {}
                if not actionToken._parasite then
                    actionToken._parasite = true
                    foe.hp = math.max(0, foe.hp - math.floor((target.atk or 0) * share))
                end
                mult = mult * (1 - share * .5)
                break
            end
        end
    end
    if target.id == 20018 and action ~= "dot" and target.special then
        actionToken = actionToken or {}
        if not actionToken._gohanRage then
            actionToken._gohanRage = true
            target.atk = (target.atk or 0) + math.floor((target.special.gohanBase or 0) * .16)
        end
    end
    -- Ninguem Toca no Chefe: quem bate no Gojo Mafia sai marcado
    if target.id == 20023 and attacker and attacker.hp > 0 then effect(attacker, "contract", true, 3) end
    if target.id == 20034 and active(target, "possessing") then mult = mult * 2 end
    if active(target, "pairLink") then mult = mult * (1 - (active(target, "pairLink").value or .30)) end
    -- Modo Sabio: revida cada ataque recebido, uma vez por acao do agressor.
    if target.id == 20099 and active(target, "sageMode") and attacker and attacker.hp > 0
            and action ~= "counter" and action ~= "dot" then
        actionToken = actionToken or {}
        if not actionToken._sageCounter then
            actionToken._sageCounter = true
            attacker.hp = math.max(0, attacker.hp - math.floor((target.atk or 0) * .80))
        end
    end
    local meditating = active(target, "meditate")
    if meditating then mult = mult * (1 - (meditating.value or .40)) end
    if active(target, "weakenIncoming") then mult = mult * (1 - active(target, "weakenIncoming").value) end
    if target._battle then
        local allies = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20039 and ally.hp > 0 then mult = mult * .94; break end
        end
    end
    if target.id == 20132 and action ~= "dot" and action ~= "counter" then
        local plates = target.special and target.special.plates
        actionToken = actionToken or {}
        actionToken._kaidoPlates = actionToken._kaidoPlates or {}
        local actionReduction = actionToken._kaidoPlates[target]
        if actionReduction then
            mult = mult * actionReduction
        elseif plates and plates.value > 0 then
            plates.value = plates.value - 1
            target.special.lostPlate = true
            local war = active(target, "warMachine")
            actionReduction = war and .35 or .55
            actionToken._kaidoPlates[target] = actionReduction
            mult = mult * actionReduction
            if war and attacker and attacker.hp > 0 then
                attacker.hp = math.max(0, attacker.hp - math.floor(target.atk * .60))
            end
            if plates.value == 0 and target.special.modularArmed then
                target.special.modularArmed = false
                target.hp = math.min(target.maxHp, target.hp + math.floor(target.maxHp * .10))
                addSp(target, 15)
                target.special.modularBasic = true
                for index, state in ipairs(target._fx or {}) do
                    if state.key == "stun" or state.key == "silence" or state.key == "control"
                            or state.key == "burn" or state.key == "poison" or state.key == "bleed"
                            or state.key == "debuff" then
                        table.remove(target._fx, index)
                        break
                    end
                end
            end
        end
    end
    return mult
end

function M.splitIncomingDamage(target, raw)
    local battle = target._battle
    if not battle or raw <= 0 then return nil end
    -- Meditacao Absoluta guarda o dano que deixou de sofrer para devolver na ultimate.
    local meditating = active(target, "meditate")
    if meditating and target.id == 20057 then
        local value = meditating.value or .40
        if value > 0 and value < 1 then
            target.special.stored = (target.special.stored or 0) + math.floor(raw * value / (1 - value))
        end
    end
    local team = target.team == "player" and battle.player or battle.enemy
    local guardian
    for _, ally in ipairs(team) do
        if ally.id == 20130 and ally.hp > 0 and ally ~= target then guardian = ally; break end
    end
    if not guardian then return nil end
    local transfer, reduction, source
    local fortress = active(guardian, "guardianFortress")
    local wall = active(guardian, "guardianWall")
    local basic = active(guardian, "guardianBasic")
    if fortress then transfer, reduction, source = 1, .65, fortress
    elseif wall and wall.slots and wall.slots[target.slot] then transfer, reduction, source = .50, .50, wall
    elseif basic and basic.slot == target.slot then transfer, reduction, source = .20, .50, basic end
    if not transfer then return nil end
    local redirected = math.max(1, math.floor(raw * transfer * (1 - reduction)))
    if wall then addSp(guardian, 5) end
    if fortress then fortress.damageReceived = (fortress.damageReceived or 0) + redirected end
    return { guardian = guardian, targetDamage = math.floor(raw * (1 - transfer)),
        guardianDamage = redirected, immortal = fortress ~= nil }
end

-- Modo Sabio: le o ataque antes dele sair, entao nada nele e critico.
function M.blocksCrit(target)
    return target and target.id == 20099 and active(target, "sageMode") ~= nil
end

-- Corpo sob Edo Tensei: continua no slot original, mas nao conta como membro
-- vivo do time dele para a condicao de vitoria.
function M.isReanimated(unit)
    return unit and unit.hp > 0 and active(unit, "edoTensei") ~= nil
end

function M.beforeAction(battle, unit, action, combat)
    local contract = active(unit, "devilContract")
    if contract and (action == "charged" or action == "ultimate") then
        local pct = action == "ultimate" and .15 or .08
        unit.hp = math.max(0, unit.hp - math.floor(unit.maxHp * pct))
        if unit.hp <= 0 then return false, "contract" end
    end
    -- Ino esta com a mente fora do corpo: perde a proxima acao.
    if active(unit, "possessing") then return false, "possessing" end
    -- Velocidade da Luz: Kizaru dispara antes da ultimate inimiga sair.
    if action == "ultimate" and combat then
        local foes = unit.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.id == 20037 and foe.hp > 0 and not (foe.special or {}).lightUsed then
                foe.special = foe.special or {}
                foe.special.lightUsed = true
                combat.strike(foe, unit, 150, false, { battle = battle, action = "interrupt" })
                if unit.hp <= 0 then return false, "interrompido" end
                break
            end
        end
    end
    return true
end

function M.targetOverride(battle, attacker, action)
    if action == "basic" or action == "charged" then
        local foes = attacker.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and foe.id == 20132 and active(foe, "warMachine") then return foe end
        end
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and foe.id == 20123 and active(foe, "blueTaunt") then return foe end
        end
        if active(attacker, "debtForced") then
            for _, foe in ipairs(foes) do
                if foe.hp > 0 and foe.id == 20012 then return foe end
            end
        end
    end
    -- Reanimado pelo Edo Tensei ataca o proprio time, sem sair do slot.
    if active(attacker, "edoTensei") then
        local former = attacker.team == "player" and battle.player or battle.enemy
        local candidates = {}
        for _, ally in ipairs(former) do
            if ally.hp > 0 and ally ~= attacker and not active(ally, "edoTensei") then
                candidates[#candidates + 1] = ally
            end
        end
        if #candidates > 0 then
            return lowest(candidates, function(unit) return unit.hp / unit.maxHp end)
        end
    end
    -- Identidade Secreta: enquanto disfarcado, o Gohan Escolar nao e escolhido
    -- como alvo de ultimate por ninguem.
    if action == "ultimate" then
        local foes = attacker.team == "player" and battle.enemy or battle.player
        local hidden, others = nil, {}
        for _, foe in ipairs(foes) do
            if foe.hp > 0 then
                if foe.id == 20019 and active(foe, "disguised") then hidden = foe
                else others[#others + 1] = foe end
            end
        end
        if hidden and #others > 0 then
            return lowest(others, function(unit) return unit.hp / unit.maxHp end)
        end
    end
    if action ~= "ultimate" and active(attacker, "confused") then
        local allies = attacker.team == "player" and battle.player or battle.enemy
        local candidates = {}
        for _, ally in ipairs(allies) do
            if ally.hp > 0 and ally ~= attacker then candidates[#candidates + 1] = ally end
        end
        if #candidates > 0 then return candidates[math.random(#candidates)] end
    end
    return nil
end

-- Reacoes de equipe do lote 2026-08-02: Furia do Gohan, Empolgacao do Carnaval,
-- regeneracao da Sakura, morte do Par e sobrevivencias unicas.
local function afterActionNewKits(battle)
    battle._fallOrder = battle._fallOrder or 0
    local orochimaruAlive = { player = false, enemy = false }
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            if unit.id == 20102 and unit.hp > 0 then orochimaruAlive[unit.team] = true end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            if not unit.special then unit.special = {} end
            -- ordem de queda: o Edo Tensei levanta o PRIMEIRO caido do campo
            if unit.hp <= 0 and not unit.special.fellAt then
                battle._fallOrder = battle._fallOrder + 1
                unit.special.fellAt = battle._fallOrder
            end
            -- o corpo reanimado cai de novo no fim do prazo ou com o invocador
            if unit.special.edoMaster and unit.hp > 0 then
                if not active(unit, "edoTensei") or not orochimaruAlive[unit.special.edoMaster] then
                    unit.hp = 0
                    unit.special.edoMaster = nil
                end
            end
            -- Empolgacao: qualquer acao no campo alimenta o Naruto Carnaval
            if unit.id == 20093 and unit.hp > 0 then
                addStack(unit, "hype", 1)
                local total = (unit.special.hypeTotal or 0) + 1
                unit.special.hypeTotal = total
                if total % 5 == 0 then addStack(unit, "hypeBonus", 1) end
            end
            -- Gohan: sofre pelos aliados
            if unit.id == 20020 and unit.hp > 0 then
                for _, ally in ipairs(team) do
                    if ally ~= unit then
                        local last = unit.special["gohanHp" .. ally.slot]
                        if last and ally.hp < last then addStack(unit, "fury", 2, 12) end
                        if last and last > 0 and ally.hp <= 0 then addStack(unit, "fury", 4, 12) end
                        unit.special["gohanHp" .. ally.slot] = ally.hp
                    end
                end
            end
            -- Sakura: regeneracao dos aliados muito feridos
            if unit.id == 20109 and unit.hp > 0 then
                for _, ally in ipairs(team) do
                    if ally.hp > 0 and ally.hp / ally.maxHp < .40 then
                        ally.hp = math.min(ally.maxHp, ally.hp + math.floor(ally.maxHp * .05))
                    end
                end
            end
            -- Franky: escudo pessoal quebrado vira cura, SP e presente dobrado
            if unit.id == 20017 and unit.special.frankyArmed and (unit._shield or 0) <= 0 then
                unit.special.frankyArmed = nil
                unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .08))
                addSp(unit, 15)
                unit.special.giftDouble = true
            end
            -- General Franky Noel: primeiro escudo destruido de cada aliado volta
            local rebuild = active(unit, "frankyRebuild")
            if rebuild and (unit._shield or 0) <= 0 and unit.hp > 0 then
                unit._shield = rebuild.value or 0
                unit._shieldTurns = math.max(unit._shieldTurns or 0, 2)
                unit.special.frankyRebuild = nil
                for _, ally in ipairs(team) do
                    if ally.id == 20017 and ally.hp > 0 then addSp(ally, 8); break end
                end
            end
            -- Ino: cada acao aliada alimenta a Rede Mental
            if unit.id == 20034 and unit.hp > 0 then addSp(unit, 5) end
            -- Naruto Valentine: perda do Par vira raiva permanente
            if unit.id == 20101 and unit.hp > 0 and not unit.special.pairLost then
                local slot = unit.special.pairSlot
                if slot then
                    local found
                    for _, ally in ipairs(team) do if ally.slot == slot then found = ally end end
                    if found and found.hp <= 0 then
                        unit.special.pairLost = true
                        unit.atk = math.floor((unit.atk or 0) * 1.60)
                    end
                end
            end
            -- Zoro Ronin Negro: cada queda em campo o deixa mais forte
            if unit.id == 20136 and unit.hp > 0 then
                local fallen = 0
                for _, side in ipairs({ battle.player, battle.enemy }) do
                    for _, other in ipairs(side) do if other.hp <= 0 then fallen = fallen + 1 end end
                end
                local counted = unit.special.roninCounted or 0
                if fallen > counted then
                    unit.special.roninBase = unit.special.roninBase or unit.atk or 0
                    unit.special.roninCounted = fallen
                    unit.atk = (unit.atk or 0) + math.floor((unit.special.roninBase or 0) * .30 * (fallen - counted))
                end
            end
            -- Sabo Valentine: a queda do Irmao vira heranca
            if unit.id == 20108 and unit.hp > 0 and not unit.special.bondLost and unit.special.bondSlot then
                for _, ally in ipairs(team) do
                    if ally.slot == unit.special.bondSlot and ally.hp <= 0 then
                        unit.special.bondLost = true
                        unit.atk = (unit.atk or 0) + math.floor((unit.special.bondAtk or 0) * .30)
                    end
                end
            end
            -- Sasuke Valentine: a morte do Alvo do Odio restaura tudo
            if unit.id == 20116 and unit.hp > 0 and unit.special.hateSlot then
                local foes = unit.team == "player" and battle.enemy or battle.player
                for _, foe in ipairs(foes) do
                    if foe.slot == unit.special.hateSlot and foe.hp <= 0 then
                        unit.special.hateSlot = nil
                        unit.hp = unit.maxHp
                        unit.sp = unit.maxSp or 100
                    end
                end
            end
            -- Ace: a queimadura salta do morto para o vizinho vivo
            if unit.id == 20002 and unit.hp > 0 then
                local foes = unit.team == "player" and battle.enemy or battle.player
                for _, foe in ipairs(foes) do
                    if foe.hp <= 0 and foe.special and foe.special.burnedByAce and not foe.special.burnSpread then
                        foe.special.burnSpread = true
                        local closest, dist
                        for _, other in ipairs(foes) do
                            if other.hp > 0 then
                                local d = math.abs((other.slot or 0) - (foe.slot or 0))
                                if not closest or d < dist then closest, dist = other, d end
                            end
                        end
                        if closest then
                            closest._fx = closest._fx or {}
                            closest._fx[#closest._fx + 1] = { key = "burn", mag = .06, dur = 3 }
                        end
                    end
                end
            end
            -- Luffy Miau: sete vidas, cada uma cobra 20% do ATK
            if unit.id == 20055 and unit.hp <= 0 and stackValue(unit, "lives") > 0 then
                addStack(unit, "lives", -1)
                unit.hp = 1
                unit.atk = math.floor((unit.atk or 0) * .80)
            end
            -- Sobrevivencias de uma vez: Usopp mente, Orochimaru troca de corpo
            if unit.hp <= 0 and not unit.special.cheatedDeath then
                if unit.id == 20121 then
                    unit.special.cheatedDeath = true
                    unit.hp = 1
                elseif unit.id == 20102 then
                    unit.special.cheatedDeath = true
                    unit.hp = math.floor(unit.maxHp * .30)
                    removeNegatives(unit)
                end
            end
            -- Naruto Doceria: abate restaura folego
            if unit.id == 20094 and unit.hp > 0 then
                local foes = unit.team == "player" and battle.enemy or battle.player
                local dead = 0
                for _, foe in ipairs(foes) do if foe.hp <= 0 then dead = dead + 1 end end
                if dead > (unit.special.mealsCounted or 0) then
                    unit.special.mealsCounted = dead
                    unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .20))
                    unit.charge = unit.maxCharge
                end
            end
        end
    end
end

function M.afterAction(battle, event)
    afterActionNewKits(battle)
    -- Vegeta SSJ Blue: converte vida perdida acumulada em DEF/ATK permanentes
    for _, team in ipairs({ battle.player, battle.enemy }) do
        for _, unit in ipairs(team) do
            if unit.id == 20123 and unit.special then
                local last = unit.special.blueLastHp or unit.hp
                if unit.hp < last then
                    unit.special.blueLoss = (unit.special.blueLoss or 0) + (last - unit.hp)
                end
                unit.special.blueLastHp = unit.hp
                local step = math.max(1, math.floor(unit.maxHp * .10))
                while (unit.special.blueLoss or 0) >= step do
                    unit.special.blueLoss = unit.special.blueLoss - step
                    unit.defPhysical = (unit.defPhysical or unit.def or 0) + math.floor((unit.special.blueBaseDefP or 0) * .04)
                    unit.defMagical = (unit.defMagical or unit.def or 0) + math.floor((unit.special.blueBaseDefM or 0) * .04)
                    unit.def = unit.defPhysical
                    unit.atk = (unit.atk or 0) + math.floor((unit.special.blueBaseAtk or 0) * .03)
                end
                if not unit.special.bluePride and unit.hp > 0 and unit.hp / unit.maxHp < .30 then
                    unit.special.bluePride = true
                    removeNegatives(unit)
                    unit._shield = math.max(unit._shield or 0, math.floor(unit.maxHp * .15))
                    unit._shieldTurns = math.max(unit._shieldTurns or 0, 2)
                end
            end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        local angel
        for _, unit in ipairs(team) do
            if unit.id == 20039 and unit.hp > 0 and not unit.special.reviveUsed then angel = unit; break end
        end
        if angel then
            for _, ally in ipairs(team) do
                if ally.hp <= 0 and ally ~= angel then
                    ally.hp = math.max(1, math.floor(ally.maxHp * .25))
                    ally._shield = math.floor(ally.maxHp * .15)
                    ally._shieldTurns = 2
                    angel.special.reviveUsed = true
                    if event then event.revived = ally.name end
                    break
                end
            end
        end
    end
    for _, team in ipairs({ battle.player, battle.enemy }) do
        local guardian
        for _, unit in ipairs(team) do if unit.id == 20130 and unit.hp > 0 then guardian = unit; break end end
        if guardian then
            guardian.special.lastShield = guardian.special.lastShield or {}
            for _, ally in ipairs(team) do
                if ally ~= guardian and ally.hp > 0 and ally.hp / ally.maxHp < .40
                        and not guardian.special.lastShield[ally.slot] then
                    guardian.special.lastShield[ally.slot] = true
                    ally._shield = math.max(ally._shield or 0, math.floor(guardian.maxHp * .12))
                    ally._shieldTurns = math.max(ally._shieldTurns or 0, 2)
                    for index, state in ipairs(ally._fx or {}) do
                        if state.key == "stun" or state.key == "silence" or state.key == "control"
                                or state.key == "burn" or state.key == "poison" or state.key == "bleed"
                                or state.key == "debuff" then table.remove(ally._fx, index); break end
                    end
                    addSp(guardian, 10)
                end
            end
        end
    end
end

function M.beforeIncoming(battle, attacker, target, action)
    -- Roxo do Gojo Batalha nao pode ser esquivado nem anulado
    -- Mihawk nunca erra: esquiva, bloqueio e anulacao nao funcionam contra ele.
    local unstoppable = (attacker.id == 20131 and action == "ultimate") or attacker.id == 20077
    -- Guarda-Sol da Nami Praia: anula a proxima ultimate inimiga.
    if action == "ultimate" and active(target, "parasol") then
        target.special.parasol = nil
        local battle_ = target._battle
        if battle_ then
            local allies = target.team == "player" and battle_.player or battle_.enemy
            for _, ally in ipairs(allies) do
                if ally.id == 20088 and ally.hp > 0 then addSp(ally, 20) end
                if ally.hp > 0 then ally.hp = math.min(ally.maxHp, ally.hp + math.floor(ally.maxHp * .08)) end
            end
        end
        return { prevented = true, reason = "parasol" }
    end
    -- Brook Sans esquiva o PRIMEIRO ataque de cada inimigo, uma vez por inimigo.
    if not unstoppable and target.id == 20006 and attacker then
        target.special = target.special or {}
        target.special.sansSeen = target.special.sansSeen or {}
        local key = tostring(attacker.team) .. "_" .. tostring(attacker.slot)
        local used = target.special.sansCount or 0
        if not target.special.sansSeen[key] and used < 2 then
            target.special.sansSeen[key] = true
            target.special.sansCount = used + 1
            addSp(target, 12)
            return { prevented = true, reason = "sans" }
        end
    end
    -- Infinito: o primeiro ataque de cada rodada simplesmente nao chega
    if not unstoppable and target.id == 20131 and not (target.special or {}).infinityUsed then
        target.special = target.special or {}
        target.special.infinityUsed = true
        if math.random() < .70 then
            addSp(target, 10)
            return { prevented = true, reason = "infinity" }
        end
    end
    -- Instinto Superior: esquiva que cresce a cada esquiva
    if not unstoppable and target.id == 20030 and attacker.id ~= 20099 then
        local chance = math.min(.45, .20 + stackValue(target, "dodges") * .05)
        if math.random() < chance then
            addStack(target, "dodges", 1)
            target.special.dodgedRecently = true
            addSp(target, 15)
            return { prevented = true, reason = "instinto" }
        end
    end
    if active(target, "dodgeNext") and math.random() < active(target, "dodgeNext").value then
        target.special.dodgeNext = nil
        if target.id == 20030 then addStack(target, "dodges", 1); target.special.dodgedRecently = true end
        return { prevented = true, reason = "dodge", counterBy = target,
            counterRatio = target.id == 20030 and 100 or nil }
    end
    local guard = active(target, "counterGuard")
    if guard and action == "basic" then
        target.special.counterGuard = nil
        return { prevented = true, counterRatio = guard.counterRatio or 100 }
    end
    local team = target.team == "player" and battle.player or battle.enemy
    for _, ally in ipairs(team) do
        local teamCounter = active(ally, "teamCounter")
        if teamCounter and (action == "basic" or action == "charged") then
            return { prevented = true, counterRatio = 40, counterBy = ally }
        end
    end
    return nil
end

local function consume(attacker, action, skill, Config)
    if action == "ultimate" then
        attacker.sp = math.max(0, attacker.sp - (skill.spCost or attacker.maxSp or 100))
    elseif action == "charged" then
        attacker.charge = 0
        if not active(attacker, "noResource") then
            local factor = 1 - (active(attacker, "spGainDown") and active(attacker, "spGainDown").value or 0)
            if attacker.id == 20080 then factor = factor * 1.25 end
            addSp(attacker, Config.spPerCharged * factor)
        end
    else
        if not active(attacker, "noResource") then
            local factor = 1 - (active(attacker, "spGainDown") and active(attacker, "spGainDown").value or 0)
            attacker.charge = math.min(attacker.maxCharge, attacker.charge + Config.chargePerBasic * factor)
            if attacker.id == 20080 then factor = factor * 1.25 end
            addSp(attacker, Config.spPerBasic * factor)
        end
    end
end

local function customRatio(attacker, target, action, sk, combat)
    local ratio = sk.ratio or 0
    if sk.alternating then
        local step = attacker.special.capoeiraStep or 1
        ratio = sk.alternating[step]
        attacker.special.capoeiraStep = step == #sk.alternating and 1 or step + 1
    end
    if sk.consumeFreedom then
        ratio = ratio + (attacker.special.freedom or 0) * sk.consumeFreedom
        attacker.special.freedom = 0
    end
    if sk.perAliveAlly then ratio = ratio + math.max(0, #alive(combat, combat.teamOf(attacker._battle, attacker.team)) - 1) * sk.perAliveAlly end
    if sk.perAliveEnemy then ratio = ratio + #alive(combat, combat.enemyTeamOf(attacker._battle, attacker.team)) * sk.perAliveEnemy end
    if sk.targetAtk then ratio = ratio + ((target.atk or 0) / math.max(1, attacker.atk or 1)) * sk.targetAtk * 100 end
    if sk.allyAtk then
        local allies = alive(combat, combat.teamOf(attacker._battle, attacker.team))
        local strongest = lowest(allies, function(unit) return -(unit.atk or 0) end)
        ratio = ratio + ((strongest and strongest.atk or 0) / math.max(1, attacker.atk)) * sk.allyAtk * 100
    end
    if sk.defRatio then ratio = ratio + ((attacker.defPhysical or attacker.def or 0) / math.max(1, attacker.atk)) * sk.defRatio * 100 end
    -- Kamehameha: rajada feita para furar tank
    if sk.tankRatio and target.type == "tank" then ratio = sk.tankRatio end
    -- Goku SSJ: valores proprios enquanto transformado
    if sk.ssjRatio and active(attacker, "ssjForm") then ratio = sk.ssjRatio end
    -- Instinto Superior: basico mais forte logo apos esquivar
    if sk.afterDodge and attacker.special and attacker.special.dodgedRecently then
        ratio = sk.afterDodge
        attacker.special.dodgedRecently = nil
    end
    if sk.consumeDodges then
        ratio = ratio + stackValue(attacker, "dodges") * sk.consumeDodges
        clearStack(attacker, "dodges")
    end
    if sk.consumeShadows then
        ratio = ratio + stackValue(attacker, "shadows") * sk.consumeShadows
    end
    if sk.consumeFury then
        ratio = ratio + stackValue(attacker, "fury") * sk.consumeFury
        clearStack(attacker, "fury")
    end
    if sk.consumeHype then
        ratio = ratio + stackValue(attacker, "hype") * sk.consumeHype
        clearStack(attacker, "hype")
    end
    if sk.perFallen then ratio = ratio + fallenEnemies(attacker) * sk.perFallen end
    if sk.petrify then
        local hasBuff = false
        for _, state in ipairs(target._fx or {}) do
            if state.key == "buff" or state.key == "crit" or state.key == "shield" then hasBuff = true; break end
        end
        if not hasBuff then ratio = sk.petrify end
    end
    if sk.hateStrike and active(target, "hateMark") then ratio = sk.hateStrike end
    if sk.avenge and attacker.special and attacker.special.bondLost then ratio = sk.avenge end
    if sk.gokuBond and attacker._battle then
        local allies = attacker.team == "player" and attacker._battle.player or attacker._battle.enemy
        for _, ally in ipairs(allies) do
            local base = ally.baseCharacter or ""
            if ally.hp > 0 and ally ~= attacker and (base == "Goku" or ally.id == 20029 or ally.id == 20030 or ally.id == 20027) then
                ratio = ratio * (1 + sk.gokuBond); break
            end
        end
    end
    return ratio
end

-- Dano do golpe que ACABOU de ser registrado. `event.damage` so e preenchido no
-- fim de resolveAction, entao ler event.damage aqui devolvia nil e desligava
-- silenciosamente muayScale, healDamage e o roubo de vida das marcas.
local function lastHitDamage(event)
    local hit = event.hits and event.hits[#event.hits]
    return (hit and hit.damage) or 0
end

local function applyAfterHit(combat, Effects, battle, attacker, target, action, sk, event)
    if sk.trueMaxHp and target.hp > 0 then
        local extra = math.floor(target.maxHp * sk.trueMaxHp)
        target.hp = math.max(0, target.hp - extra)
        event.damage = (event.damage or 0) + extra
        event.trueDamage = (event.trueDamage or 0) + extra
    end
    if sk.elbafBasic then
        local key = "elbaf_" .. tostring(target.team) .. "_" .. tostring(target.slot)
        attacker.special[key] = (attacker.special[key] or 0) + 1
        if attacker.special[key] % 3 == 0 and target.hp > 0 then
            local extra = math.floor(target.maxHp * .12)
            target.hp = math.max(0, target.hp - extra)
            event.damage = (event.damage or 0) + extra
            event.trueDamage = (event.trueDamage or 0) + extra
        end
    end
    if sk.freedom then attacker.special.freedom = math.min(5, (attacker.special.freedom or 0) + sk.freedom) end
    if sk.gifts then
        attacker.special.gifts = (attacker.special.gifts or 0) + sk.gifts
        while attacker.special.gifts >= 3 do
            attacker.special.gifts = attacker.special.gifts - 3
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
            if ally then applyShield(Effects, ally, .12); addSp(ally, 15) end
        end
    end
    -- ---- lote 2026-08-02 ----
    if sk.contract then effect(target, "contract", true, sk.contract) end
    if sk.contractOpen then effect(attacker, "contractOpen", true, sk.contractOpen) end
    if sk.contractDrain and active(target, "contract") then
        addSp(target, -sk.contractDrain)
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local ally = lowest(allies, function(unit) return unit.sp or 0 end)
        if ally then addSp(ally, sk.contractDrain) end
    end
    if sk.ember then
        addStack(target, "ember", sk.ember, 6)
        if stackValue(target, "ember") >= 3 and not active(target, "emberBurn") then
            effect(target, "emberBurn", true, 3)
            effect(target, "healBlock", true, 2)
            Effects.apply(target, "burn", { mag = .06, dur = 3 })
        end
    end
    if sk.spStrongest or sk.buffStrongest or sk.royalOrder then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local best
        for _, ally in ipairs(allies) do
            if ally ~= attacker and (not best or (ally.atk or 0) > (best.atk or 0)) then best = ally end
        end
        if best then
            if sk.spStrongest then addSp(best, sk.spStrongest) end
            if sk.buffStrongest then effect(best, "damageBuff", sk.buffStrongest, 2) end
            if sk.royalOrder and not attacker.special.royalUsed then
                attacker.special.royalUsed = true
                best.sp = best.maxSp or 100
                event.royalOrder = best.name
            end
        end
    end
    if sk.healBond then
        for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do
            if ally.slot == (attacker.special or {}).bondSlot then heal(ally, sk.healBond) end
        end
    end
    if sk.parasite then effect(target, "parasite", true, sk.parasite) end
    if sk.parasiteShare then effect(attacker, "parasiteShare", sk.parasiteShare, 3) end
    if sk.homework then effect(target, "homework", true, sk.homework) end
    if sk.parasol then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
        if ally then effect(ally, "parasol", true, 3) end
    end
    if sk.parasolAll then
        for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do
            effect(ally, "parasol", true, 3)
        end
    end
    if sk.shrine then
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            effect(foe, "shrine", true, sk.shrine)
        end
        event.shrine = true
    end
    if sk.hateMark then
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do
            if foe.special then foe.special.hateMark = nil end
        end
        effect(target, "hateMark", true, 99)
        attacker.special.hateSlot = target.slot
    end
    if sk.solarBurn and target.hp > 0 then
        local missing = 1 - (target.hp / target.maxHp)
        Effects.apply(target, "burn", { mag = sk.solarBurn + math.min(4, math.floor(missing * 10)) * .005, dur = 3 })
    end
    if sk.petrify or sk.petrifyAll then
        local list = sk.petrifyAll and alive(combat, combat.enemyTeamOf(battle, attacker.team)) or { target }
        for _, foe in ipairs(list) do
            local hasBuff = false
            for _, state in ipairs(foe._fx or {}) do
                if state.key == "buff" or state.key == "crit" or state.key == "shield" then hasBuff = true; break end
            end
            if hasBuff then Effects.apply(foe, "stun", { dur = 1 }) end
        end
    end
    if sk.debt then addStack(target, "debt", sk.debt, 4) end
    if sk.debtEnforce and stackValue(target, "debt") >= 4 then effect(target, "debtForced", true, 2) end
    if sk.superGift then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
        if ally then
            local pct = sk.superGift * (attacker.special.giftDouble and 2 or 1)
            attacker.special.giftDouble = nil
            ally._shield = math.min(math.floor(attacker.maxHp * .12),
                (ally._shield or 0) + math.floor(attacker.maxHp * pct))
            ally._shieldTurns = math.max(ally._shieldTurns or 0, 2)
        end
    end
    if sk.workshop then
        for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do
            if (ally._shield or 0) > 0 then ally._shield = math.floor(ally._shield * 1.30)
            else ally._shield = math.floor(attacker.maxHp * sk.workshop) end
            ally._shieldTurns = math.max(ally._shieldTurns or 0, 2)
        end
    end
    if sk.franky then
        for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do
            ally._shield = math.max(ally._shield or 0, math.floor(attacker.maxHp * sk.franky))
            ally._shieldTurns = math.max(ally._shieldTurns or 0, 2)
            if sk.rebuild then effect(ally, "frankyRebuild", math.floor(attacker.maxHp * .05), sk.rebuild) end
        end
    end
    if sk.cityBoss then effect(attacker, "cityBoss", true, 2) end
    if sk.temperature then addStack(target, "temperature", sk.temperature, 4) end
    if sk.detonateTemp then
        local stacks = stackValue(target, "temperature")
        if stacks > 0 and target.hp > 0 then
            local extra = math.floor(target.maxHp * sk.detonateTemp * stacks)
            target.hp = math.max(0, target.hp - extra)
            event.damage = (event.damage or 0) + extra
            event.trueDamage = (event.trueDamage or 0) + extra
            clearStack(target, "temperature")
        end
    end
    if sk.amaterasu then
        addStack(target, "amaterasu", sk.amaterasu, 9)
        target.special.amaterasuMult = target.special.amaterasuMult or 1
    end
    if sk.shadows then addStack(attacker, "shadows", sk.shadows, 5) end
    if sk.consumeShadows and not event._shadowsSpent then
        event._shadowsSpent = true
        if sk.mahoraga and stackValue(attacker, "shadows") >= 5 and attacker.special.lastDebuffKey then
            attacker.special.mahoraga = { value = attacker.special.lastDebuffKey }
        end
        clearStack(attacker, "shadows")
    end
    if sk.vsHealed and target.special and target.special.healedThisRound and target.hp > 0 then
        local extra = math.floor(target.maxHp * sk.vsHealed)
        target.hp = math.max(0, target.hp - extra)
        event.damage = (event.damage or 0) + extra
        event.trueDamage = (event.trueDamage or 0) + extra
    end
    if sk.healBlock then effect(target, "healBlock", true, sk.healBlock) end
    if sk.pacify then effect(target, "pacified", true, sk.pacify) end
    if sk.hype then addStack(attacker, "hype", sk.hype) end
    if sk.sageEnergy then addStack(attacker, "sage", sk.sageEnergy, 3) end
    if sk.sageMode and stackValue(attacker, "sage") >= 2 then
        effect(attacker, "sageMode", true, 99)
        clearStack(attacker, "sage")
    end
    if sk.moon then addStack(attacker, "moons", sk.moon, 3) end
    if sk.stripBuffs then
        for index = #(target._fx or {}), 1, -1 do
            local key = target._fx[index].key
            if key == "buff" or key == "crit" or key == "shield" or key == "rage" then table.remove(target._fx, index) end
        end
    end
    if sk.atkSteal and target.hp > 0 then
        local stolen = math.floor((target.atk or 0) * sk.atkSteal)
        if stolen > 0 then
            target.atk = math.max(1, target.atk - stolen)
            attacker.atk = (attacker.atk or 0) + stolen
            addStack(target, "disarmed", 1)
        end
    end
    if sk.meitoSteal and stackValue(target, "disarmed") >= 3 and target.hp > 0 then
        local stolen = math.floor((target.atk or 0) * sk.meitoSteal)
        target.atk = math.max(1, target.atk - stolen)
        attacker.atk = (attacker.atk or 0) + stolen
    end
    if attacker.id == 20118 then
        -- Catalogo: acumula no mesmo alvo, zera ao trocar
        if attacker.special.catalogSlot ~= target.slot then
            attacker.special.catalogSlot = target.slot
            clearStack(attacker, "catalog")
        end
        addStack(attacker, "catalog", 1)
    end
    if sk.knockdown and target.hp > 0 then
        local previous = stackValue(target, "knockdown")
        local chance = sk.knockdown + previous * .20
        if not target.special.knockedLast and math.random() <= chance then
            Effects.apply(target, "stun", { dur = 1 })
            addStack(target, "knockdown", 1)
            target.special.knockedLast = true
            event.knockdown = true
        else
            target.special.knockedLast = nil
        end
    end
    if sk.koExecute and stackValue(target, "knockdown") >= sk.koExecute and target.hp > 0 then
        target.hp = 0
        event.executed = true
    end
    if sk.drainCharge and target.hp > 0 then
        target.charge = math.max(0, (target.charge or 0) - math.floor((target.maxCharge or 100) * sk.drainCharge))
    end
    if sk.spPerHitDrain then addSp(target, -sk.spPerHitDrain) end
    if sk.burn then
        Effects.apply(target, "burn", { mag = sk.burn.mag, dur = sk.burn.dur })
        if attacker.id == 20002 then
            target.special = target.special or {}
            target.special.burnedByAce = true
        end
    end
    if sk.poison then Effects.apply(target, "poison", { mag = sk.poison.mag, dur = sk.poison.dur }) end
    if sk.mateExecute and target.hp > 0 and target.hp / target.maxHp < sk.mateExecute then
        target.hp = 0
        event.executed = true
    end
    if sk.chargeOnKill and target.hp <= 0 then attacker.charge = attacker.maxCharge end
    if sk.reveal and active(attacker, "disguised") then
        clearStack(attacker, "disguised")
        attacker.atk = math.floor((attacker.atk or 0) * 1.40)
    end
    if sk.markGrace then effect(target, "graceMark", true, 2) end
    if sk.markWet then effect(target, "wetMark", true, 2) end
    if sk.devilContract then effect(target, "devilContract", true, 2) end
    if sk.confuse or (sk.confuseChance and math.random() <= sk.confuseChance) then
        effect(target, "confused", true, 2)
    end
    if sk.spGainDown then effect(target, "spGainDown", sk.spGainDown, 2) end
    if sk.noResource then effect(target, "noResource", true, 1) end
    if sk.classDebuff then
        if target.type == "tank" then Effects.apply(target, "debuff", { stat="def", mag=.20, dur=1 })
        elseif target.type == "atk" then Effects.apply(target, "debuff", { stat="atk", mag=.15, dur=1 })
        elseif target.type == "assassino" then Effects.apply(target, "debuff", { stat="crit", mag=.20, dur=1 })
        else addSp(target, -20) end
    end
    if sk.stealBuff then
        local stolen = 0
        for index = #(target._fx or {}), 1, -1 do
            local state = target._fx[index]
            if state.key == "buff" or state.key == "crit" then
                table.remove(target._fx, index)
                attacker._fx[#attacker._fx + 1] = state
                stolen = stolen + 1
                if stolen >= sk.stealBuff then break end
            end
        end
    end
    if sk.ultTax then target.maxSp = target.maxSp + sk.ultTax end
    if sk.drainSp then
        addSp(target, -sk.drainSp)
        if attacker.id == 20004 then addSp(attacker, math.floor(sk.drainSp * .5)) end
    end
    if sk.weaken then effect(target, "damageDown", sk.weaken, 1) end
    if sk.reflectWeaken then effect(target, "weakenIncoming", sk.reflectWeaken, 2) end
    if sk.dodgeNext then effect(attacker, "dodgeNext", sk.dodgeNext, 2) end
    if sk.counterGuard then effect(attacker, "counterGuard", sk.counterRatio or 100, 3); attacker.special.counterGuard.counterRatio = sk.counterRatio end
    if sk.teamCounter then effect(attacker, "teamCounter", true, 6) end
    if sk.meditate then effect(attacker, "meditate", sk.meditate, 2) end
    if sk.preyThreshold and target.slot == attacker.special.preySlot then
        attacker.special.preyThreshold = math.min(40, (attacker.special.preyThreshold or 8) + sk.preyThreshold)
    end
    if sk.preyExecute and target.slot == attacker.special.preySlot and target.hp / target.maxHp <= (attacker.special.preyThreshold or 8) / 100 then
        target.hp = 0; event.executed = true; heal(attacker, .25); addSp(attacker, 50)
    end
    if sk.executeReset and target.hp <= 0 then
        attacker.sp = attacker.maxSp
        attacker.charge = attacker.maxCharge
        event.extraAction = true
    end
    if sk.swapTarget and target then
        local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
        for _, other in ipairs(foes) do
            if other ~= target and ((other.slot <= 3) ~= (target.slot <= 3)) then
                target.slot, other.slot = other.slot, target.slot
                target.row = target.slot <= 3 and "front" or "back"
                other.row = other.slot <= 3 and "front" or "back"
                break
            end
        end
    end
    -- efeitos proprios que valem UMA vez por acao (applyAfterHit roda por golpe)
    if not event._selfApplied then
        event._selfApplied = true
        if sk.selfShield then
            local pct = sk.selfShield
            if sk.selfShieldLow and attacker.hp / attacker.maxHp < .50 then pct = sk.selfShieldLow end
            applyShield(Effects, attacker, pct)
        end
        if sk.selfHealOnce then heal(attacker, sk.selfHealOnce) end
        if sk.bluePressure then addBluePressure(attacker, sk.bluePressure) end
        if sk.bluePressureLow and attacker.hp / attacker.maxHp < .50 then
            addBluePressure(attacker, sk.bluePressureLow)
        end
        if sk.blueTaunt then effect(attacker, "blueTaunt", true, 2) end
        if sk.selfSp then addSp(attacker, sk.selfSp) end
        if sk.remeditate then heal(attacker, .10); effect(attacker, "meditate", sk.remeditate, 2) end
        if sk.concentrate then effect(attacker, "concentrate", 1.20, 3) end
        if sk.cleanseSelf then removeNegatives(attacker) end
        if sk.cleanseAll then
            for _, ally in ipairs(alive(combat, combat.teamOf(battle, attacker.team))) do removeNegatives(ally) end
        end
        if sk.cleanseLowest then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
            if ally then removeNegatives(ally, sk.cleanseLowest) end
        end
        if sk.pairBuff or sk.pairLink then
            local mate = M.pairedAlly(battle, attacker)
            if mate then
                if sk.pairBuff then
                    applyShield(Effects, mate, .12)
                    effect(mate, "damageBuff", .15, 2)
                end
                if sk.pairLink then
                    effect(mate, "pairLink", .30, 3)
                    effect(attacker, "pairLink", .30, 3)
                    effect(mate, "damageBuff", .25, 3)
                    effect(attacker, "damageBuff", .25, 3)
                end
            end
        end
        if sk.pacifyTop then
            local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
            table.sort(foes, function(a, b) return (a.sp or 0) > (b.sp or 0) end)
            for index = 1, math.min(sk.pacifyTop, #foes) do effect(foes[index], "pacified", true, 2) end
        end
        -- Shintenshin: o alvo dispara a propria ultimate contra o time dele.
        if sk.possess and target and target.hp > 0 then
            local former = target.team == "player" and battle.player or battle.enemy
            local candidates = {}
            for _, ally in ipairs(former) do
                if ally.hp > 0 and ally ~= target then candidates[#candidates + 1] = ally end
            end
            if #candidates > 0 then
                local victim = lowest(candidates, function(unit) return unit.hp / unit.maxHp end)
                local borrowed = target.kit and target.kit.ultimate
                local ratio = (borrowed and borrowed.ratio) or 220
                local hit = combat.strike(target, victim, ratio, borrowed and borrowed.magic,
                    { battle = battle, action = "ultimate", actionToken = event })
                event.hits[#event.hits + 1] = hit
                event.damage = (event.damage or 0) + (hit.damage or 0)
                event.possessed = target.name
                target.sp = 0
            end
            effect(attacker, "possessing", true, 2)
        end
        -- Edo Tensei: levanta o primeiro caido do campo, no proprio slot dele.
        if sk.edoTensei then
            local best
            for _, team in ipairs({ battle.enemy, battle.player }) do
                for _, unit in ipairs(team) do
                    if unit.hp <= 0 and not (unit.special or {}).edoUsed then
                        local order = (unit.special or {}).fellAt or math.huge
                        if not best or order < best.order then best = { unit = unit, order = order } end
                    end
                end
            end
            if best then
                local raised = best.unit
                raised.special = raised.special or {}
                raised.special.edoUsed = true
                raised.special.edoMaster = attacker.team
                raised.hp = math.floor(raised.maxHp * .50)
                raised.sp = 0
                raised.charge = 0
                removeNegatives(raised)
                effect(raised, "edoTensei", true, sk.edoTensei)
                event.reanimated = raised.name
            end
        end
    end
    if attacker.id == 20097 then addSp(attacker, 3) end  -- Multidao de Um So
    if sk.selfHeal then heal(attacker, sk.selfHeal) end
    local dealt = lastHitDamage(event)
    if sk.healDamage and dealt > 0 then
        local amount = math.min(math.floor(dealt * sk.healDamage), math.floor(attacker.maxHp * (sk.healCap or 1)))
        attacker.hp = math.min(attacker.maxHp, attacker.hp + amount)
    end
    -- Ritmo do Nak Muay: cada ACAO ofensiva que acerta dobra a escala (uma vez
    -- por acao, nao por golpe -- ver regra de contagem em KITS_LUFFY_COMPLETOS.md).
    if attacker.id == 20064 and sk.muayScale and dealt > 0 and not event._muayScaled then
        event._muayScaled = true
        attacker.special.muayMult = (attacker.special.muayMult or .25) * 2
    end
    if active(target, "graceMark") and dealt > 0 then attacker.hp = math.min(attacker.maxHp, attacker.hp + math.floor(dealt * .10)) end
    if active(target, "wetMark") and dealt > 0 then attacker.hp = math.min(attacker.maxHp, attacker.hp + math.floor(dealt * .08)); addSp(attacker, 6) end
    if sk.guardianBasic or sk.guardianWall then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local candidates = {}
        for _, ally in ipairs(allies) do if ally ~= attacker then candidates[#candidates + 1] = ally end end
        table.sort(candidates, function(a, b) return a.hp / a.maxHp < b.hp / b.maxHp end)
        if sk.guardianBasic and candidates[1] then
            attacker.special.guardianBasic = { turns = 2, slot = candidates[1].slot }
        elseif sk.guardianWall then
            local slots = {}
            if candidates[1] then slots[candidates[1].slot] = true end
            if candidates[2] then slots[candidates[2].slot] = true end
            attacker.special.guardianWall = { turns = 2, slots = slots }
        end
    end
    if sk.guardianFortress then
        attacker.special.guardianFortress = { turns = 2, damageReceived = 0 }
    end
    if attacker.id == 20132 then
        local plates = attacker.special.plates or { value = 0 }
        attacker.special.plates = plates
        local restore = sk.restorePlates or 0
        if sk.plateBasic then
            if attacker.special.lostPlate then
                restore = attacker.special.modularBasic and 2 or 1
                attacker.special.lostPlate = nil
                attacker.special.modularBasic = nil
            else
                applyShield(Effects, attacker, .05)
            end
        end
        if restore > 0 then
            local excess = math.max(0, plates.value + restore - 6)
            plates.value = math.min(6, plates.value + restore)
            if plates.value > 0 then attacker.special.modularArmed = true end
            if excess > 0 then applyShield(Effects, attacker, excess * .08) end
        end
        if sk.warMachine then attacker.special.warMachine = { turns = 2 } end
    end
end

local function teamEffects(combat, Effects, battle, attacker, sk)
    local allies = alive(combat, combat.teamOf(battle, attacker.team))
    local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
    for _, ally in ipairs(allies) do
        if sk.allHeal then heal(ally, sk.allHeal) end
        if sk.allSp then addSp(ally, sk.allSp) end
        if sk.allShield then applyShield(Effects, ally, sk.allShield) end
        if sk.allAtkBuff then effect(ally, "damageBuff", sk.allAtkBuff, 2) end
        if sk.allCrit then Effects.apply(ally, "crit", { mag = sk.allCrit, dur = 2 }) end
    end
    if sk.spLowest then
        local ally = lowest(allies, function(unit) return unit.sp or 0 end)
        if ally then addSp(ally, sk.spLowest) end
    end
    if sk.shieldLowest then
        local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
        if ally then applyShield(Effects, ally, sk.shieldLowest) end
    end
    for _, foe in ipairs(foes) do
        if sk.enemySp then addSp(foe, sk.enemySp) end
        if sk.allEnemyWeaken then effect(foe, "damageDown", sk.allEnemyWeaken, 2) end
        if sk.aliceLock then effect(foe, "basicOnly", true, 2) end
        if sk.allConfuse then effect(foe, "confused", true, 2) end
        if sk.allDevilContract then effect(foe, "devilContract", true, 2) end
        if sk.spGainDown then effect(foe, "spGainDown", sk.spGainDown, 2) end
        if sk.noResource then effect(foe, "noResource", true, 1) end
    end
end

function M.overrideAction(unit, action)
    if active(unit, "basicOnly") and action ~= "basic" then return "basic", true end
    return action, false
end

function M.resolveAction(combat, Effects, Config, battle, attacker, action, forcedTarget)
    local custom = M.get(attacker.id)
    if not custom then return nil end
    local sk = action == "ultimate" and custom.ultimate or (action == "charged" and custom.charged or custom.basic)
    local event = { actor = attacker.name, actorTeam = attacker.team, actorSlot = attacker.slot,
        action = action, skillName = sk.name, hits = {}, custom = true }
    attacker._battle = battle
    local target = M.targetOverride(battle, attacker, action)
        or combat.pickTarget(battle, attacker, forcedTarget)
    if sk.holdIfNoDebuff or sk.holdIfNoHeal then
        local allies = alive(combat, combat.teamOf(battle, attacker.team))
        local canUse = sk.holdIfNoHeal and lowest(allies, function(unit) return unit.hp / unit.maxHp end).hp / lowest(allies, function(unit) return unit.hp / unit.maxHp end).maxHp < (sk.healBelow or .6)
        if sk.holdIfNoDebuff then
            canUse = false
            for _, ally in ipairs(allies) do if #(ally._fx or {}) > 0 then canUse = true; break end end
        end
        if not canUse then action = "basic"; sk = custom.basic; event.action = action; event.skillName = sk.name end
    end
    local targets = {}
    if sk.allEnemies then targets = alive(combat, combat.enemyTeamOf(battle, attacker.team))
    elseif target then targets[1] = target end
    if #targets == 0 and (sk.ratio or 0) > 0 then event.noTarget = true; return event end
    local total = 0
    local ratios = sk.hits or { sk.ratio or 0 }
    if sk.bounce then ratios = sk.bounce end
    if sk.comboChances then
        ratios = { sk.ratio }
        for _, chance in ipairs(sk.comboChances) do if math.random() <= chance then ratios[#ratios + 1] = 90 else break end end
    end
    if sk.bounce then
        local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
        targets = {}
        for i = 1, #ratios do targets[i] = foes[((i - 1) % #foes) + 1] end
    end
    -- Respingos posicionais: nenhum deles MOVE personagem, so escolhe quem sofre.
    if sk.frontAll or sk.othersSplash or sk.adjacentSplash or sk.columnSplash then
        local foes = alive(combat, combat.enemyTeamOf(battle, attacker.team))
        local picked, values = {}, {}
        if sk.frontAll then
            for _, foe in ipairs(foes) do
                if (foe.slot or 1) <= 3 then picked[#picked + 1] = foe; values[#values + 1] = sk.ratio end
            end
            if #picked == 0 then
                for _, foe in ipairs(foes) do picked[#picked + 1] = foe; values[#values + 1] = sk.ratio end
            end
        elseif target then
            picked[1], values[1] = target, sk.ratio
            for _, foe in ipairs(foes) do
                if foe ~= target then
                    local extra
                    if sk.othersSplash then extra = sk.othersSplash
                    elseif sk.adjacentSplash and math.abs((foe.slot or 1) - (target.slot or 1)) == 1 then
                        extra = sk.adjacentSplash
                    elseif sk.columnSplash and (foe.slot or 0) == (target.slot or 0) + 3 then
                        extra = sk.columnSplash
                    end
                    if extra then picked[#picked + 1] = foe; values[#values + 1] = extra end
                end
            end
        end
        if #picked > 0 then targets, ratios = picked, values end
    end
    -- Hinata Patins: a sequencia de palmas dobra a cada basico (2,4,8,16,32,64).
    if sk.gentleFist then
        local step = attacker.special.gentleStep or 1
        local count = math.min(64, 2 ^ step)
        ratios = {}
        for i = 1, count do ratios[i] = sk.gentleFist / math.max(1, count / 2) end
        attacker.special.gentleStep = count >= 64 and 1 or step + 1
        targets = {}
        for i = 1, #ratios do targets[i] = target end
    end
    -- Luffy Monge: a palma depois da meditacao vale mais e quebra o transe.
    if sk.meditateBonus and active(attacker, "meditate") then
        for index = 1, #ratios do ratios[index] = sk.meditateBonus end
        attacker.special.meditate = nil
        heal(attacker, .05)
    end
    -- Retorno do Espirito: devolve parte do dano guardado durante o transe.
    if sk.spendStored then
        local stored = (attacker.special or {}).stored or 0
        if stored > 0 and attacker.atk and attacker.atk > 0 then
            ratios[1] = ratios[1] + (stored * sk.spendStored / attacker.atk) * 100
        end
        attacker.special.stored = 0
    end
    -- Kamaitachi com as tres luas abertas: o leque inteiro de uma vez.
    if sk.moonFinisher and stackValue(attacker, "moons") >= 3 then
        for index = 1, #ratios do ratios[index] = ratios[index] * 1.60 end
        clearStack(attacker, "moons")
        event.moonFinisher = true
    end
    if sk.sixtyFour then
        ratios = {}
        for i = 1, 64 do ratios[i] = sk.sixtyFour end
        targets = {}
        for i = 1, 64 do targets[i] = target end
    end
    if (sk.ratio or 0) > 0 or sk.hits or sk.bounce or sk.comboChances then
        for index, hitRatio in ipairs(ratios) do
            local hitTarget = sk.allEnemies and nil or targets[index] or targets[1]
            local hitTargets = sk.allEnemies and targets or { hitTarget }
            for _, victim in ipairs(hitTargets) do
                if victim and victim.hp > 0 then
                    local first = index == 1
                    local ratio = customRatio(attacker, victim, action, { ratio = hitRatio,
                        alternating = sk.alternating, consumeFreedom = first and sk.consumeFreedom or nil,
                        perAliveAlly = sk.perAliveAlly, perAliveEnemy = sk.perAliveEnemy,
                        targetAtk = sk.targetAtk, allyAtk = sk.allyAtk, defRatio = sk.defRatio,
                        tankRatio = first and sk.tankRatio or nil, ssjRatio = sk.ssjRatio,
                        afterDodge = first and sk.afterDodge or nil,
                        consumeDodges = first and sk.consumeDodges or nil,
                        consumeShadows = first and sk.consumeShadows or nil,
                        consumeFury = first and sk.consumeFury or nil,
                        consumeHype = first and sk.consumeHype or nil,
                        perFallen = first and sk.perFallen or nil,
                        petrify = sk.petrify, hateStrike = sk.hateStrike, avenge = sk.avenge,
                        gokuBond = sk.gokuBond }, combat)
                    local hitIgnoreDef = sk.ignoreDef
                    if sk.ssjIgnoreDef and active(attacker, "ssjForm") then hitIgnoreDef = sk.ssjIgnoreDef end
                    if sk.lowHpIgnoreDef and victim.hp / victim.maxHp < .40 then hitIgnoreDef = sk.lowHpIgnoreDef end
                    if sk.lastHitIgnoreDef and index == #ratios then hitIgnoreDef = sk.lastHitIgnoreDef end
                    if attacker.id == 20032 then hitIgnoreDef = math.max(hitIgnoreDef or 0, .25) end
                    local incoming = M.beforeIncoming(battle, attacker, victim, action)
                    local hit
                    if incoming and incoming.prevented then
                        hit = { damage = 0, prevented = true }
                        local counter = incoming.counterBy or victim
                        if counter and counter.hp > 0 then combat.strike(counter, attacker, incoming.counterRatio or 100, false, { battle = battle, action = "counter" }); addSp(counter, 10) end
                    else
                        hit = combat.strike(attacker, victim, ratio, sk.magic, { battle = battle, action = action,
                            actionToken = event,
                            ignoreDef = hitIgnoreDef,
                            bypassShield = sk.bypassShield or attacker.id == 20032,
                            forceCrit = sk.forceCrit, critMult = sk.critMult, critBonus = sk.critBonus })
                    end
                    event.hits[#event.hits + 1] = hit
                    total = total + (hit.damage or 0)
                    applyAfterHit(combat, Effects, battle, attacker, victim, action, sk, event)
                end
            end
        end
        if sk.returnHit and target and target.hp > 0 then
            local hit = combat.strike(attacker, target, sk.returnHit, sk.magic,
                { battle=battle, action=action, actionToken=event, bypassShield=true })
            event.hits[#event.hits + 1] = hit; total = total + hit.damage
        end
    else
        if sk.stun and target then Effects.apply(target, "stun", { dur = sk.stun }) end
        if sk.selfHeal then heal(attacker, sk.selfHeal) end
        if sk.healLowest then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local ally = lowest(allies, function(unit) return unit.hp / unit.maxHp end)
            if ally then heal(ally, sk.healLowest) end
        end
        if sk.transferDebuff and target then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            for _, ally in ipairs(allies) do
                if #(ally._fx or {}) > 0 then
                    local state = table.remove(ally._fx, 1)
                    target._fx[#target._fx + 1] = state
                    break
                end
            end
        end
        if sk.repeatAllyUlt and target then
            local allies = alive(combat, combat.teamOf(battle, attacker.team))
            local candidates = {}
            for _, ally in ipairs(allies) do if ally ~= attacker then candidates[#candidates + 1] = ally end end
            if #candidates > 0 then
                local singer = candidates[math.random(#candidates)]
                local copied = singer.kit and singer.kit.ultimate
                local ratio = ((copied and (copied.ratio or combat.actionRatio("ultimate", copied))) or 220) * sk.repeatAllyUlt
                local hit = combat.strike(singer, target, ratio, copied and copied.magic, { battle=battle, action="ultimate" })
                event.hits[#event.hits + 1] = hit
                event.damage = (event.damage or 0) + hit.damage
                event.copiedUltimate = singer.name
            end
        end
        if sk.enemyAtkShield then
            local totalAtk = 0
            for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do totalAtk = totalAtk + foe.atk end
            attacker._shield = math.max(attacker._shield or 0, math.floor(totalAtk * sk.enemyAtkShield))
            attacker._shieldTurns = 2
        end
        applyAfterHit(combat, Effects, battle, attacker, target or attacker, action, sk, event)
    end
    event.damage = math.max(total, event.damage or 0)
    event.target = target and target.name or attacker.name
    event.targetSlot = target and target.slot or attacker.slot
    teamEffects(combat, Effects, battle, attacker, sk)
    if sk.teamInvert then
        for _, foe in ipairs(alive(combat, combat.enemyTeamOf(battle, attacker.team))) do effect(foe, "invertBuff", true, 2) end
        effect(attacker, "amplifyBuff", sk.amplifyBuff or .25, 1)
    elseif sk.invertBuff and target then
        effect(target, "invertBuff", true, 2)
    end
    if sk.stealHealing then effect(attacker, "stealHealing", sk.stealHealing, 2) end
    consume(attacker, action, sk, Config)
    if target and target.hp > 0 and event.damage > 0 then addSp(target, Config.spWhenHit) end
    event.targetDead = target and target.hp <= 0 or false
    return event
end

return M
