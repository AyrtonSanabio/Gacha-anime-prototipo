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
    { "Segunda Chance", "Uma vez por batalha, revive o primeiro aliado derrotado com 35% da vida e escudo de 15%. Enquanto vivo, aliados sofrem 10% menos dano." })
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
K[20057] = kit("atk", skill("Palma Serena", "Causa 95% do ATK.", 95),
    skill("Meditacao", "Nao ataca: cura 15% da vida e reduz em 40% o dano ate a proxima acao.", 0, { selfHeal = .15, meditate = .40 }),
    skill("Despertar", "Causa 250% do ATK.", 250),
    { "Mente Vazia", "Nao pode sofrer efeitos negativos." })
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

-- Tanks especiais
K[20130] = kit("tank",
    skill("Golpe de Interposicao", "Causa 75% do ATK. Ate a proxima acao, protege o aliado mais ferido: transfere 20% do dano e reduz a parcela transferida em 50%.", 75, { guardianBasic = true }),
    skill("Muralha Inquebravel", "Nao causa dano. Ate a proxima acao, protege os dois aliados mais feridos: transfere 50% do dano, reduz a parcela em 60% e ganha 5 SP por transferencia. Fica imune a controle.", 0, { guardianWall = true }),
    skill("Fortaleza Absoluta", "Ate a proxima acao, transfere para si todo dano dos aliados e reduz a parcela em 65%, sem poder cair abaixo de 1 HP. Ao terminar, cura 30% do dano recebido e ganha escudo de 15% da vida maxima.", 0, { guardianFortress = true }),
    { "Ultimo Escudo", "Na primeira queda de cada aliado abaixo de 40% da vida, concede escudo de 12% da vida maxima de Barba Branca, remove um efeito negativo e ganha 10 SP." })
K[20132] = kit("tank",
    skill("Manutencao de Combate", "Causa 90% do ATK. Se perdeu Placa desde a ultima acao, recupera uma; caso contrario, ganha escudo de 5% da vida maxima.", 90, { plateBasic = true }),
    skill("Blindagem Reforcada", "Causa 160% do ATK e recupera 2 Placas. Cada Placa que excederia o limite de 6 vira escudo de 8% da vida maxima.", 160, { restorePlates = 2 }),
    skill("Maquina de Guerra", "Restaura 6 Placas. Ate a proxima acao, basicos e carregados priorizam Kaido, cada Placa reduz 80% do dano e revida 60% do ATK sem critico.", 0, { restorePlates = 6, warMachine = true }),
    { "Estrutura Modular", "Comeca com 6 Placas. Cada acao de dano consome uma e sofre reducao de 65%. Ao perder a ultima, remove um efeito negativo, cura 10%, ganha 15 SP e fortalece a proxima manutencao." })

-- Zoro
K[14] = kit("atk", skill("Tres Cortes", "Tres cortes de 35% do ATK; cada um pode critar.", 35, { hits={35,35,35} }), skill("Investida", "Causa 160% do ATK.",160), skill("Oni Giri", "Tres cortes de 90% do ATK.",90,{hits={90,90,90}}), {"Espadachim Iniciante","Cada critico do ataque basico concede 5 SP."})
K[56] = kit("atk", skill("Ciclo das Tres Espadas", "Alterna Wado 100% sem erro, Kitetsu 100% com +20% critico e Enma 120% ignorando 20% da defesa.",100,{zoroCycle=true}), skill("Santoryu", "Causa 190% e herda o efeito da espada atual.",190), skill("Ashura", "Causa 350%, ignora 25% da defesa e recebe +20% critico.",350,{ignoreDef=.25,critBonus=.20}), {"Wado, Kitetsu e Enma","Os ataques basicos percorrem um ciclo fixo de tres espadas."})
K[20124] = kit("atk", skill("Corte de Ano Novo", "Causa 100% do ATK.",100), skill("Postura de Revide", "Prepara um contra-ataque: reduz o proximo dano em 40% e responde com 180% do ATK.",0,{counterGuard=true,counterRatio=180,counterReduction=.40}), skill("Muralha de Contra-Ataques", "Custa 150 SP. Por uma rodada, anula ataques basicos e carregados contra toda a equipe e contra-ataca cada agressor por 40% do ATK.",0,{spCost=150,teamCounter=true}), {"Foco do Duelista","Cada contra-ataque concede 10 SP."})
K[20125] = kit("atk", skill("Corte da Multidao", "Causa 80% do ATK mais 10% para cada inimigo vivo.",80,{perAliveEnemy=10}), skill("Ala Cortante", "Causa 170% ao alvo e 70% a outro inimigo da mesma linha.",170,{lineSplash=70}), skill("Desfile de Laminas", "Causa 120% a todos; o alvo escolhido recebe mais 100% e mais 25% para cada outro inimigo atingido.",120,{allEnemies=true,selectedBonus=100,perOtherHit=25}), {"No Meio da Multidao","Recebe 4% menos dano para cada inimigo vivo alem do primeiro."})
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
K[20085] = kit("suporte", skill("Servir Cha", "Causa 75% do ATK.",75), skill("Cha Restaurador", "So e consumido se um aliado estiver abaixo de 60%: cura 12% da vida e remove um efeito negativo.",0,{healBelow=.60,healLowest=.12,cleanse=true,holdIfNoHeal=true}), skill("Hora do Cha", "Custa 80 SP. Por 2 rodadas, 30% de toda cura recebida por inimigos e dividida entre aliados.",0,{spCost=80,stealHealing=.30}), {"Etiqueta Reversa","Quando um inimigo e curado, o aliado com menos vida recebe cura igual a 50% desse valor."})
K[20087] = kit("skill", skill("Truque Elemental", "Causa 90% do ATK.",90), skill("Selo de Classe", "Causa 140% e aplica uma penalidade conforme a classe do alvo.",140,{classDebuff=true}), skill("Circulo das Cinco Classes", "Causa 180% a todos e aplica por 1 turno uma penalidade especifica a cada classe.",180,{allEnemies=true,classDebuff=true}), {"Leitura de Arquétipo","Tank perde defesa; Ataque perde ATK; Skill/Suporte perde SP; Assassino perde critico."})
K[20090] = kit("skill", skill("Calor Sufocante", "Causa 100%; o alvo recebe 25% menos SP ate agir.",100,{spGainDown=.25}), skill("Seca", "Causa 170%; o alvo nao ganha SP/carga e recebe 40% menos cura por 1 turno.",170,{noResource=true,healDown=.40}), skill("Onda de Calor", "Causa 220% a todos; por 2 turnos recebem 50% menos SP/carga, 30% menos cura e 30% menos escudo.",220,{allEnemies=true,spGainDown=.50,healDown=.30,shieldDown=.30}), {"Pressao do Verao","Inimigos com pelo menos 30 SP causam 15% menos dano."})

M.KITS = K

function M.get(id) return K[tonumber(id)] end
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

function M.transformEffect(target, key, opts)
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
    local down = active(target, "healDown")
    if down then amount = math.floor(amount * (1 - down.value)) end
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

function M.tickUnit(unit)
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
    end
    if active(target, "graceMark") then mult = mult * 1.20 end
    if active(target, "wetMark") then mult = mult * 1.15 end
    if active(attacker, "damageBuff") then mult = mult * (1 + active(attacker, "damageBuff").value) end
    if active(attacker, "damageDown") then mult = mult * (1 - active(attacker, "damageDown").value) end
    if target._battle and (attacker.sp or 0) >= 30 then
        local defenders = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(defenders) do
            if ally.id == 20090 and ally.hp > 0 then mult = mult * .85; break end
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
        mult = mult * math.max(.60, 1 - math.max(0, enemyCount - 1) * .04)
    end
    if active(target, "meditate") then mult = mult * .60 end
    if active(target, "weakenIncoming") then mult = mult * (1 - active(target, "weakenIncoming").value) end
    if target._battle then
        local allies = target.team == "player" and target._battle.player or target._battle.enemy
        for _, ally in ipairs(allies) do
            if ally.id == 20039 and ally.hp > 0 then mult = mult * .90; break end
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
            actionReduction = war and .20 or .35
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
    elseif wall and wall.slots and wall.slots[target.slot] then transfer, reduction, source = .50, .60, wall
    elseif basic and basic.slot == target.slot then transfer, reduction, source = .20, .50, basic end
    if not transfer then return nil end
    local redirected = math.max(1, math.floor(raw * transfer * (1 - reduction)))
    if wall then addSp(guardian, 5) end
    if fortress then fortress.damageReceived = (fortress.damageReceived or 0) + redirected end
    return { guardian = guardian, targetDamage = math.floor(raw * (1 - transfer)),
        guardianDamage = redirected, immortal = fortress ~= nil }
end

function M.beforeAction(battle, unit, action)
    local contract = active(unit, "devilContract")
    if contract and (action == "charged" or action == "ultimate") then
        local pct = action == "ultimate" and .15 or .08
        unit.hp = math.max(0, unit.hp - math.floor(unit.maxHp * pct))
        if unit.hp <= 0 then return false, "contract" end
    end
    return true
end

function M.targetOverride(battle, attacker, action)
    if action == "basic" or action == "charged" then
        local foes = attacker.team == "player" and battle.enemy or battle.player
        for _, foe in ipairs(foes) do
            if foe.hp > 0 and foe.id == 20132 and active(foe, "warMachine") then return foe end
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

function M.afterAction(battle, event)
    for _, team in ipairs({ battle.player, battle.enemy }) do
        local angel
        for _, unit in ipairs(team) do
            if unit.id == 20039 and unit.hp > 0 and not unit.special.reviveUsed then angel = unit; break end
        end
        if angel then
            for _, ally in ipairs(team) do
                if ally.hp <= 0 and ally ~= angel then
                    ally.hp = math.max(1, math.floor(ally.maxHp * .35))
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
    if active(target, "dodgeNext") and math.random() < active(target, "dodgeNext").value then
        target.special.dodgeNext = nil
        return { prevented = true, reason = "dodge" }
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
    return ratio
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
    if sk.drainSp then addSp(target, -sk.drainSp) end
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
    if sk.selfHeal then heal(attacker, sk.selfHeal) end
    if sk.healDamage and event.damage then
        local amount = math.min(math.floor(event.damage * sk.healDamage), math.floor(attacker.maxHp * (sk.healCap or 1)))
        attacker.hp = math.min(attacker.maxHp, attacker.hp + amount)
    end
    if attacker.id == 20064 and sk.muayScale and event.damage and event.damage > 0 then attacker.special.muayMult = (attacker.special.muayMult or .25) * 2 end
    if active(target, "graceMark") and event.damage then attacker.hp = math.min(attacker.maxHp, attacker.hp + math.floor(event.damage * .10)) end
    if active(target, "wetMark") and event.damage then attacker.hp = math.min(attacker.maxHp, attacker.hp + math.floor(event.damage * .08)); addSp(attacker, 6) end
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
    if (sk.ratio or 0) > 0 or sk.hits or sk.bounce or sk.comboChances then
        for index, hitRatio in ipairs(ratios) do
            local hitTarget = sk.allEnemies and nil or targets[index] or targets[1]
            local hitTargets = sk.allEnemies and targets or { hitTarget }
            for _, victim in ipairs(hitTargets) do
                if victim and victim.hp > 0 then
                    local ratio = customRatio(attacker, victim, action, { ratio = hitRatio,
                        alternating = sk.alternating, consumeFreedom = index == 1 and sk.consumeFreedom or nil,
                        perAliveAlly = sk.perAliveAlly, perAliveEnemy = sk.perAliveEnemy,
                        targetAtk = sk.targetAtk, allyAtk = sk.allyAtk, defRatio = sk.defRatio }, combat)
                    local incoming = M.beforeIncoming(battle, attacker, victim, action)
                    local hit
                    if incoming and incoming.prevented then
                        hit = { damage = 0, prevented = true }
                        local counter = incoming.counterBy or victim
                        if counter and counter.hp > 0 then combat.strike(counter, attacker, incoming.counterRatio or 100, false, { battle = battle, action = "counter" }); addSp(counter, 10) end
                    else
                        hit = combat.strike(attacker, victim, ratio, sk.magic, { battle = battle, action = action,
                            actionToken = event,
                            ignoreDef = sk.ignoreDef, bypassShield = sk.bypassShield,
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
