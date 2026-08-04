# Pedidos de UI e sistemas — passe de 2026-08-03

> Documento de trabalho, escrito em conjunto pelo usuário e por Claude, destinado
> ao Codex. Vai crescer: as telas são revisadas aos poucos e cada uma vira um item
> aqui. O que já está escrito abaixo é definitivo; o que estiver em
> "Telas ainda não revisadas" ainda não foi olhado.

## Como ler este documento

Cada pedido tem quatro campos. O que fecha o assunto é o **aceite** — é por ele
que se confirma que ficou pronto, sem depender de opinião.

- **Estado atual** — o que está errado hoje, de forma observável
- **Esperado** — o que deve acontecer, com número quando couber
- **Onde** — arquivo ou módulo, quando conhecido
- **Aceite** — como verificar

## Regras que valem para todos os itens

1. **Nada hardcoded.** Conteúdo, números e listas vivem em arquivo de dados ou config.
2. **Fonte única de verdade.** Se o valor já existe em algum módulo, leia de lá em vez de redigitar.
3. **Lógica não conhece a tela; a tela não calcula regra.**
4. **Alterou comportamento, ajuste o teste** correspondente em `tools/validate_game.py`.
5. **Mudou formato de save, escreva a migração** e garanta que save antigo abre.
6. **Toda lista tem estado vazio desenhado.**
7. **Não misture refatoração com feature** no mesmo commit.

## Contrato visual já existente

`docs/AUDITORIA_VISUAL_TELAS_2026-07-30.md` define os componentes compartilhados
(`ui.topBar`, `ui.backButton`, `ui.mangaPanel`, `ui.sectionBand`, `ui.actionButton`,
`app.fonts`) e a regra de cor: **texto em superfície creme é preto; branco fica
reservado a faixas escuras e fundos ilustrados**.

Vários itens abaixo são violações desse contrato, não pedidos novos. Onde for o
caso, está marcado — e a correção deve ir para o componente compartilhado, não
para a cena isolada, senão o problema reaparece na próxima tela.

---

# 0. O que JÁ FOI FEITO — não refazer

Esta seção existe para evitar trabalho duplicado. Tudo abaixo já está no `master`,
validado por `tools/validate_game.py` e com smoke da `BattleScene`. **Nenhum item
desta seção precisa de ação.**

| Commit | O que entrou |
|---|---|
| `8884d34` | `combatHpMultiplier` 1.5 → 3.0 e `maxRounds` 20 → 32. A partida foi de 7,2 para ~12 rodadas. Medido antes: com teto 20, 95% das lutas de chefe batiam no limite e eram decididas por comparação de vida. |
| `8884d34` | 11 kits buffados a pedido do usuário (Muay Thaii, Gohan SSJ2, Sasuke Valentine, Luffy Angry, Naruto Carnaval, Vegeta Blue, Goku UI, Gojo Batalha, Zoro Ronin, Sabo Boxe, Gohan Original). |
| `5c143a9` | Ultimate do Muay Thaii passou a custar 200 SP. `Combat` e `CharacterKits` propagam `reason` no golpe anulado. |
| `4441cd4` | **Feedback de esquiva**: som (`sfx_swing`), FX (`speed_trail`), deslize para trás, clarão azul e rótulo na tela (ESQUIVOU / INFINITO / NÃO VALE A PENA / GUARDA-SOL / CONTRA-ATAQUE). Sasuke Valentine ganhou Marca Coletiva e Ódio que Encadeia. |
| `cd93cae` | Gojo Muay Thai removido do elenco. |
| `ac7ec28` | Lote de kits de 03/08 (Goku SSJ, Vegeta Blue, Sasuke Praia refeito, Kizaru, Luffy Egghead/Elbaf/Futebol/Molhado, Zoro Asura/Capa Negra, Sabo Realeza/Boxe) e seis personagens movidos para futuros. |

## Duas pastas fora de `cliente/res` que o Codex precisa conhecer

Nenhuma das duas é carregada pelo jogo nem entra no pacote, mas ambas são
versionadas.

- **`cliente/_arquivo_elenco/`** — descartados. 41 personagens (os 40 genéricos
  mais o Gojo Muay Thai), com arte, quadros e um `trechos_removidos.lua` contendo
  os blocos originais na ordem em que saíram.
- **`cliente/_personagens_futuros/`** — **vão voltar**. Hinata Rainha do Xadrez,
  Buggy Grimm, Buggy Trobio 2, os dois Doflamingo Trobio e Sabo Futebol. Arte,
  animação e kit intactos.

Ao remover ou devolver personagem, os contratos de teste precisam acompanhar:
quantidade de perfis animados (`10_characters.lua`) e totais do elenco
(`40_economy_and_modes.lua`). Hoje: **257 no elenco, 117 skins curadas**.

---

# A. Itens transversais

Estes aparecem em mais de uma tela. Corrigir no componente resolve telas que
ainda nem foram revisadas.

## A1. Contraste insuficiente — violação do contrato visual

**Status 2026-08-03:** concluído no commit `268a2c1`.

**Estado atual:** há texto e ícones claros sobre fundo claro, ilegíveis.
Confirmados até agora em duas telas:

- **DisassembleScene** — as setas de navegar entre personagens são brancas sobre fundo claro
- **ShopScene / Market** — bloco de texto na parte inferior, fonte e fundo ambos claros

**Esperado:** razão de contraste mínima de **4,5:1** entre texto/ícone e o fundo
imediatamente atrás. A correção **não é trocar a cor do elemento**: é dar a ele
uma camada de separação (container escuro semitransparente, contorno ou sombra),
para continuar legível quando o fundo mudar.

**Onde:** preferencialmente nos componentes de `ui.lua`, não nas cenas.

**Aceite:** trocando o personagem/fundo exibido, o elemento continua legível em
todos os casos. Uma varredura nas demais cenas não encontra outras ocorrências do
mesmo padrão.

## A2. Respiro vertical abaixo da linha amarela

**Status 2026-08-03:** concluído no commit `27dac5c`.

**Estado atual:** em **CrewScene**, o bloco que lista os personagens obtidos
encosta na linha amarela do `ui.topBar`, sem respiro.

**Esperado:** afastamento de **16px** entre a linha amarela e o primeiro conteúdo
abaixo dela, definido como **token de espaçamento** no módulo de layout e aplicado
por todas as cenas que usam `ui.topBar`.

**Aceite:** com 1 e com 30 itens na lista o respiro é o mesmo; alterar o token
move todas as telas que usam o componente.

---

# B. Pedidos por tela

## B1. FormationScene — exibir os bônus de fileira

**Status 2026-08-03:** concluído nos commits `adf721a` (regra centralizada) e
`6722b03` (regra exibida na interface).

**Estado atual:** frente e retaguarda têm efeitos diferentes no combate, mas a
interface não informa nada. A regra existe e é invisível ao jogador.

**Esperado:** exibir o bônus de cada fileira junto dos slots correspondentes. Os
valores devem ser **lidos do módulo de configuração de combate**. Se hoje a regra
estiver espalhada em condicionais de slot em vez de existir como dado nomeado,
**centralizar primeiro**, exibir depois.

**Aceite:** alterar o valor no config muda o texto da tela sem tocar na tela.

## B2. FormationScene — aba de dados

**Status 2026-08-03:** concluído nos commits `659413a` (estado e migração),
`c6c7244` (consumo de recursos), `7020762` (acumulador de combate) e `289af28`
(aba de dados). Gastos sem histórico anterior e os contadores da Parte 2 começam
nesta versão; os contadores legados disponíveis foram preservados na migração.

Aba nova com contadores. **São contadores e marcas, não análise** — nenhum insight,
nenhuma recomendação, apenas números acumulados.

### Parte 1 — sai do save atual, sem tocar no combate

- Batalhas travadas
- Dano total no World Boss
- Moedas, diamantes, energia e comida consumidas
- Dias desde a criação da conta
- Contadores de coleção: quantos por raridade e quantos por anime

### Parte 2 — precisa de acumulador novo

- Quem dá mais dano por batalha
- Quem recebe mais dano por batalha
- Dano médio da equipe por batalha
- Vitórias e derrotas
- Maior dano num único golpe, e quem fez
- Batalha mais longa
- Maior sequência de vitórias

**Ponto de partida:** `logic/BattleReport.lua` **já calcula** `damageDealt` e
`damageReceived` por personagem durante a batalha e descarta no fim. O acumulador
deve somar esses valores no save ao encerrar o combate.

**Esperado:** a acumulação vive em módulo próprio, separado da tela — quem soma
não sabe que existe uma aba. Os recordes (maior golpe, batalha mais longa,
sequência) saem do mesmo lugar, comparando e guardando o maior.

**Aceite:** save antigo abre sem erro e começa os contadores em zero; a aba exibe
estado vazio explícito ("sem dados ainda") em vez de zeros ambíguos; migração de
save escrita e coberta por teste.

> Observação para o usuário: os contadores da Parte 2 **começam do zero** no dia em
> que o acumulador entrar. Nada do que já foi jogado foi gravado.

## B3. ShopScene / Market — arte das ofertas

**Status 2026-08-03:** concluido no commit `0ff209c`.

**Estado atual:** algumas ofertas aparecem coloridas e outras em preto e branco.

**Antes de alterar, verificar se o cinza é semântico.** O projeto já usa
tratamento em cinza para indicar "não possuído" (existe `res/hud/crew_gray`). Se
o mesmo padrão estiver em uso aqui, o cinza carrega informação e removê-lo apaga
um significado.

**Esperado:**
- Se for apenas inconsistência de arte: padronizar todas coloridas.
- Se for semântico: manter o significado e passar a comunicá-lo por outro meio
  (opacidade, selo ou moldura), deixando todas coloridas.

**Aceite:** nenhuma oferta fica em preto e branco; se havia significado, ele
continua legível por outro recurso visual.

## B4. ShopScene / Market — fundo e personagem rotativos

**Status 2026-08-03:** concluido com vitrine orientada a dados, rodizio por entrada
e fallback de corpo inteiro para personagens sem sequencia animada dedicada.

**Estado atual:** o fundo e a personagem em destaque (hoje a Nami, com o que
parece ser a animação de ataque dela) são fixos.

**Esperado:** ambos alternam a cada entrada na tela. A lista de personagens vive
em **arquivo de dados** — id do personagem e qual sequência de animação usar —
nunca codificada na cena.

**Critério do elenco:** personagens femininas, incluindo as várias versões da
Nami, Sakura, Nico Robin, Hinata, Temari e Boa Hancock.

**Aceite:** acrescentar uma personagem ao arquivo de dados a faz entrar no rodízio
sem alteração de código.

## B5. MailScene — sistema de e-mail

**Status 2026-08-03:** concluido em quatro entregas independentes. O modelo
versionado migra as quatro mensagens legadas, a tela possui leitura real e
pastas, o ciclo de vida remove expiradas e os modelos/gatilhos vivem fora da
MailScene. Contrato tecnico em `docs/MAIL_SYSTEM.md`.

O maior item deste passe. É sistema, não tela, e deve ser entregue em quatro
partes independentes.

### Parte 1 — modelo de mensagem

Uma mensagem passa a ter: id, remetente, assunto, **corpo**, data, anexos,
**estado** (não lida / lida / arquivada / lixeira) e **prazo de expiração**.
Hoje existe apenas lido/não lido.

### Parte 2 — leitura

Clicar na mensagem abre o corpo numa view de leitura. Hoje o clique apenas marca
como lida e o conteúdo é decorativo.

### Parte 3 — ciclo de vida

- Lixeira, com ação de esvaziar
- Expiração automática por prazo — mensagem lida não fica para sempre
- Filtro/ordenação por mais recentes

### Parte 4 — origem das mensagens

As mensagens passam a ser **geradas por gatilhos**, a partir de modelos em arquivo
de dados: login diário, início e fim de evento, recado dos desenvolvedores, marco
alcançado. **A origem fica fora da MailScene** — o sistema de eventos dispara, o
e-mail apenas recebe.

**Aceite:** save antigo migra sem perder mensagens; cadastrar um evento novo em
dados gera e-mail sem tocar na tela; mensagem expirada some sozinha.

## B6. ProfileScene — poder e nível dinâmicos

**Status 2026-08-03:** concluído. O perfil passou a ler o poder da formação por
`Progression.teamPower` e exibe o nível médio derivado do progresso dos membros,
sem estado paralelo nem número escrito na tela.

**Estado atual:** poder da equipe e nível estão hardcoded.

**Esperado:** ambos **derivados**. O poder deve usar **a mesma função que o
combate usa** para calcular poder da formação atual; o nível vem da progressão.

**Aceite:** trocar um personagem na formação altera o poder exibido no perfil
imediatamente. Nenhum valor de poder aparece escrito na tela.

> Sem a exigência de "a mesma função do combate", o risco é o perfil ganhar um
> cálculo próprio e o jogo passar a ter dois poderes diferentes.

## B7. ProfileScene — Áudio e Aparência sem efeito

**Status 2026-08-03:** concluído. O histórico confirmou que as duas seções já
estavam reunidas em `SettingsScene`, aberta por Configurações no perfil. Faixa,
fundo e volumes são aplicados imediatamente e persistem em `settings`; a suíte
agora cobre explicitamente esses campos no merge de save antigo.

**Estado atual:** os botões Áudio e Aparência não abrem nada. Segundo o usuário,
ali era possível trocar a música do jogo e o fundo.

**Primeiro passo:** verificar no histórico do Git se a funcionalidade
**regrediu** (existia e quebrou) ou nunca foi ligada. Restaurar é mais barato que
reescrever e evita duas implementações concorrentes.

**Esperado:** as duas seções abrem e funcionam; a escolha de música e de fundo
**persiste no save** e continua valendo após reabrir o jogo.

**Aceite:** escolher música e fundo, fechar o jogo, reabrir e a escolha continua.

## B8. InventoryScene — exibir os recursos no topo

**Status 2026-08-03:** concluído. `ResourceStrip` centraliza ícone, formatação e
leitura de saldo. A Mochila mostra diamante, stamina e comida; Recruit reutiliza
o mesmo componente para moedas e diamantes.

**Estado atual:** a mochila não mostra os recursos do jogador.

**Esperado:** exibir diamante, stamina (energia) e comida no topo da tela, lendo de
`playerCurrency`. Usar o mesmo componente de exibição de recurso já usado em outras
telas; se não existir, criar um e aplicar nas duas.

**Aceite:** gastar energia em outra tela e voltar à mochila mostra o valor atualizado.

## B9. RecruitScene — selo "NOVO" falso

**Status 2026-08-03:** concluído. A regra e os cards já distinguiam duplicata;
o falso positivo vinha da cinematográfica, que tinha `NOVO HEROI` fixo. O reveal
agora recebe o status real e mostra `DUPLICATA` com a quantidade de fragmentos.

**Estado atual:** o jogador possui **todos os 264 personagens recrutáveis**
(verificado no save: `ownedCharacters` tem 264 de 264) e mesmo assim o resultado da
invocação exibe "NOVO".

**Investigação já feita — não repetir:**

- `CharacterData.grant` está **correto**. Simulado com os 264 possuídos: devolve
  `dup` para todos os 264 e `new` para nenhum.
- `CharacterCollectionService.grant` apenas delega e devolve o mesmo resultado.
- Os **dois** pontos que desenham o selo (`RecruitBannerScene.lua:110` e `:156`)
  estão corretamente condicionados a `r.status == "new"`.

**Conclusão:** o defeito não está na regra nem na renderização — está entre as duas.
Ou o `shared` que chega ao `grant` tem a lista de possuídos vazia/desatualizada no
momento da invocação, ou o id sorteado pelo pool não corresponde ao id guardado em
`ownedCharacters`.

**Próximo passo:** instrumentar `Recruit.performOne` para registrar, numa única
invocação, o id sorteado, o tamanho de `shared.ownedCharacters` e o status
retornado. Um pull resolve.

**Aceite:** com todos os personagens possuídos, nenhuma invocação exibe "NOVO";
todas mostram fragmentos de duplicata. Coberto por teste de regressão.

## B10. RecruitScene — antecipação antes do resultado

**Status 2026-08-03:** concluído. Pity, cor/som por raridade e contagem do grátis
já existiam. Foram adicionados progresso derivado da coleção por anime e uma
etapa real de silhueta antes da revelação, sem interferir no sorteio.

**Estado atual:** o resultado aparece sem construção de expectativa.

**Esperado:** sinais de antecipação escalonados. Todos leem a raridade **já
sorteada** — nenhum decide resultado.

Em ordem de custo:

1. **Barra de pity visível** — quantas invocações faltam para o raro garantido.
   O dado já existe em `gachaPity`. É o mais honesto e o mais eficaz.
2. **Progresso de coleção por anime** — "faltam 4 para completar Naruto".
3. **Escalonamento de cor e som durante a animação**, com timbre por raridade.
4. **Revelação em duas etapas** — silhueta primeiro, personagem depois.
5. **Invocação diária grátis com contagem regressiva visível** — já existe
   `recruit.freeAt`, hoje sem destaque.

> Nota: "quase acertou" e cronômetro de escassez funcionam e são manipulativos.
> Num jogo pessoal, pity visível e progresso de coleção entregam o mesmo
> engajamento sem esse custo. Decisão do usuário.

## B11. CharacterDetailScene — ícones de habilidade com arte

**Status 2026-08-03:** pipeline concluído. A tela deriva o caminho de cada ícone
por id e slot e usa fallback seguro enquanto o PNG não foi produzido. O contrato
de nome, recorte e prompt-base está em `docs/SKILL_ICON_PIPELINE.md`.

**Estado atual:** as habilidades aparecem sem ilustração.

**Esperado:** quatro ícones quadrados pequenos por personagem — básico, carregado,
ultimate e passiva — com arte própria da habilidade.

**Elegibilidade:** só personagens que **já têm animação completa** e **kit próprio**
(poderes não genéricos). Levantamento de hoje: **76 personagens elegíveis, 304
ícones**. O único com animação e sem kit é o id 20015 (arte duplicada, fora do elenco).

**Pipeline:** os prompts são específicos por habilidade — nome e descrição saem do
`KitCatalog`. Gerar em lote seguindo `PROMPTS_ARTE_REFERENCIA.md` (STYLE LOCK,
fundo chroma). O caminho do ícone deve ser **derivado do id e do slot**, nunca uma
tabela escrita à mão.

**Aceite:** personagem sem ícone gerado cai em placeholder sem quebrar a tela.

## B12. CharacterDetailScene — navegar entre membros da equipe

**Status 2026-08-03:** concluído. Setas contrastadas percorrem os slots ocupados
na ordem da formação, ignoram vazios e dão a volta nas extremidades.

**Estado atual:** para ver outro personagem é preciso voltar e clicar de novo.

**Esperado:** setas de anterior/próximo percorrendo a **formação atual**, sem sair
da tela. Mesmo padrão de contraste do item A1.

**Aceite:** a navegação respeita a ordem dos slots e dá a volta no fim.

## B13. CharacterDetailScene e MainScene — evidenciar a classe

**Status 2026-08-03:** concluído. Definições de classe agora incluem cor, além
de ícone e rótulo. O detalhe ganhou faixa destacada e a HUD mostra o ícone ao
lado do nome; ambas consultam `CharacterRegistry.classDefinition`.

**Estado atual:** a classe (Tank, Ataque, Skill, Assassino, Suporte) tem pouco
destaque; na HUD principal não aparece ao lado do nome.

**Esperado:**

- Em CharacterDetailScene: destaque real para a classe (ícone maior e cor própria).
- Na MainScene: **ícone da classe ao lado do nome**, em tamanho próximo ao da fonte
  do nome.
- Os ícones já existem — `type_tank.png`, `type_atk.png`, `type_skill.png`,
  `type_assassino.png`, `type_suporte.png` — declarados em `CharacterData.CLASSES`.

**Aceite:** trocar a classe no dado muda ícone e cor nas duas telas.

## B14. TrialTowerScene — bênçãos visíveis e continuação paga

**Status 2026-08-03:** concluído. A tela lista cada bênção ativa e seu nível;
uma derrota zera os bônus, guarda uma restauração pendente e oferece continuar
no mesmo andar. O custo crescente está em `TrialTowerConfig.CONTINUATION`.

**Estado atual:** as bênçãos acumuladas não são exibidas e não há opção de
continuar após perder.

**Esperado:**

1. Exibir as bênçãos ativas acumuladas, com o efeito de cada uma.
2. Ao perder um andar, as bênçãos são **zeradas**; o jogador pode pagar em diamantes
   para **continuar do andar atual** mantendo-as.
3. O preço vem de config e escala com o andar — nunca fixo no código.

**Aceite:** perder sem pagar zera as bênçãos e mantém o andar; pagar preserva as
bênçãos; alterar o config muda o preço.

## B15. WorldBossScene — chefe rotativo e equipe própria

**Status 2026-08-03:** concluído. O chefe diário vem do rodízio curado em
`WorldBossData.BOSSES`. O modo possui seis slots próprios, migrados inicialmente
da equipe principal e editáveis na mesma tela de Formação sem alterar o time comum.

**Estado atual:** o chefe é fixo e usa a mesma formação das outras batalhas.

**Esperado:**

1. **Chefe rotativo**, sorteado de lista em arquivo de dados. Critério: raridade
   alta e personagens relevantes — nada de unidade genérica do lote extraído.
2. **Formação dedicada ao World Boss**, salva à parte. A mecânica premia dano
   concentrado, então o jogador quer trocar tanques e suportes por atacantes sem
   desmontar o time principal.

**Aceite:** mudar a formação do World Boss não altera a principal; acrescentar um
chefe ao arquivo de dados o coloca no rodízio sem tocar em código.

## B16. ArenaScene — desafiar um personagem, não uma equipe

**Status 2026-08-03:** concluído. Cada opção enfrenta apenas o personagem do
card. Chaves, rótulos, cores e multiplicadores estão em `ArenaConfig`; o poder
do desafio é determinístico para a mesma equipe e dificuldade.

**Estado atual:** o desafio é contra uma equipe inteira.

**Esperado:** o confronto passa a ser contra **o personagem escolhido**, com
atributos escalados conforme a dificuldade selecionada. A escala vem de config.

**Aceite:** a mesma dificuldade produz o mesmo poder de forma reproduzível; alterar
o multiplicador no config muda o desafio.

## B17. CampaignScene — fundos de paisagem rotativos

**Status 2026-08-03:** concluído. A campanha alterna deterministicamente entre
os dois grupos do pool em `CampaignBackgroundData`; novos registros entram no
rodízio sem código. Os prompts para novas artes estão em
`docs/PROMPTS_PAISAGENS_CAMPANHA.md`.

**Estado atual:** fundo fixo.

**Esperado:** paisagens alternando, vindas de **pool em arquivo de dados**. Dois
grupos: paisagens genéricas de gacha (nevado, montanhas, floresta, deserto, costa) e
locais reconhecíveis dos animes do elenco — Konoha e outras regiões de Naruto,
cenários de Dragon Ball, One Piece e Jujutsu Kaisen.

**A gerar:** prompts de paisagem no padrão do projeto. Sem personagens, e compostos
para ficar atrás da UI — área central limpa e contraste baixo.

**Aceite:** acrescentar uma paisagem ao arquivo a coloca no rodízio sem código.

## B18. BattleScene — legibilidade dos estados

**Status 2026-08-03:** concluido. Keywords e estados especiais agora carregam
icone, polaridade e cor na fonte de dados; atordoamento/silencio possuem leitura
propria, o retrato destaca a polaridade e seis familias de marcas sao desenhadas
sobre o alvo sem tabela paralela na cena.

**Estado atual:** buff, debuff, atordoamento e marcas passam despercebidos. O jogo
tem hoje mais de 60 estados declarados em `characters/CharacterStatusCatalog.lua`,
todos renderizados do mesmo jeito.

**Esperado:**

1. Estado identificável **sem ler texto**: cor por polaridade, ícone e destaque no
   retrato.
2. Atordoamento e silêncio com leitura própria, não apenas mais um chip.
3. **Marcas ganham arte dedicada aplicada sobre o inimigo marcado** — começando pela
   Marca do Ódio (Sasuke Valentine) e valendo para Contrato (Gojo Máfia), Dívida
   (Crocodile), Parasita (Doflamingo), Brasa (Sabo) e Lição de Casa (Nami Professora).
4. O catálogo já traz `label`, `short`, `polarity` e `color` de cada estado — a
   apresentação consome isso, não redefine.

**Aceite:** com quatro estados simultâneos no mesmo personagem ainda é possível
identificar cada um; estado novo aparece sem exigir alteração de tela.

## B19. BattleScene — feedback de crítico e de erro

**Status 2026-08-03:** concluído. O contato crítico acrescenta assinatura sonora
e rótulo próprio; golpe integralmente anulado toca somente a assinatura de erro
e mostra ERROU, sem reproduzir impacto de um acerto inexistente.

**Estado atual:** crítico e erro não têm leitura própria.

**Esperado:**

- **Crítico:** som distinto e a palavra "CRÍTICO" na tela.
- **Erro/esquiva:** som distinto e a palavra "ERROU".

O caminho já está aberto: `Combat` propaga `reason` no golpe anulado e o feedback de
esquiva implementado em 2026-08-03 já consome esse campo. Este item estende o mesmo
mecanismo, e entra também na aba de efeitos especiais do preview.

**Aceite:** acerto normal, crítico e erro são distinguíveis de olhos fechados, só
pelo som.

## B20. Eventos — legibilidade e mecânica confusa (transversal aos minijogos)

**Status 2026-08-03:** concluído. Dados, martelo, gato da sorte, tesouro e
maior/menor compartilham uma faixa legível com regra curta e prêmios derivados
das mesmas tabelas que creditam a recompensa. Tentativas e resultado nomeado
permanecem visíveis em cada fluxo, usando as artes reais já presentes no jogo.

**Estado atual:** os minijogos de evento têm dois problemas recorrentes.

*Legibilidade:*

- **EventDiceScene** — fonte e fundo sem contraste
- **EventHammerScene** (esmaga baú) — só uma imagem branca
- **EventLuckyCatScene** (gato da sorte) — mesma coisa
- **EventTreasureScene** (caça ao tesouro) — mesma coisa
- **EventHiLoScene** (maior/menor) — imagem branca **e o número não é exibido**,
  então é impossível dar o palpite

*Compreensão:* mesmo funcionando, não se entende **o que se ganha** nem **por quê**.
O usuário relata não saber se esmagar o baú deu alguma coisa.

**Esperado, para todo minijogo de evento:**

1. Corrigir o contraste pelo mesmo critério do item A1 (mínimo 4,5:1).
2. Substituir os placeholders brancos por arte de verdade.
3. **HiLo: exibir a carta/número atual** — sem isso o minijogo não é jogável.
4. Cada minijogo deve deixar explícito, na própria tela:
   - **o que está em jogo** (a lista de prêmios possíveis, antes de jogar);
   - **quantas tentativas restam**;
   - **o resultado da jogada**, com o prêmio nomeado e a animação de ganho.
5. O texto de regra do minijogo deve caber numa linha, visível sem abrir ajuda.

**Aceite:** uma pessoa que nunca viu o minijogo entende, sem perguntar, o que
ganha e quantas tentativas tem.

## B21. Eventos — missões de recompensa por persistência

**Status 2026-08-03:** concluído. Cada evento registra tentativas acumuladas,
faz um sorteio ponderado de personagem no intervalo declarado e concede uma
garantia na meta longa. Intervalos, pesos, elenco e garantias vivem em dados;
saves antigos são migrados de forma preguiçosa e o guia mostra o progresso.

**Estado atual:** os minijogos não têm objetivo de médio prazo. Jogar muitas vezes
não constrói nada.

**Esperado:** duas camadas de missão, por evento.

**Camada 1 — sorteio após tentativas.** A cada X tentativas acumuladas no evento,
o jogador ganha uma chance de receber **um personagem aleatório**. Personagens
fortes podem sair, mas com probabilidade baixa. As taxas ficam em arquivo de
dados, com pity próprio se o usuário quiser.

**Camada 2 — missão difícil com garantia.** Uma missão deliberadamente exigente
que, ao ser concluída, **garante um personagem forte** — sem sorteio. É o objetivo
de longo prazo do evento.

**Esperado da implementação:** as duas camadas são declaradas em dados (condição,
recompensa, taxas), não codificadas por evento. Um evento novo cadastra suas
missões sem alterar código.

**Aceite:** alterar a taxa ou o número de tentativas no arquivo muda o
comportamento sem tocar em Lua de tela; o progresso persiste entre sessões.

## B22. RecruitBannerScene — banners temáticos

**Status 2026-08-03:** concluído. O Recruit ganhou um hub com oito eventos
temáticos, arte, destaque, elenco cruzando animes e período semanal. O catálogo,
ordem do rodízio, cores, capas e ids vivem em dados; cadastrar outra entrada a
inclui na tela e no sorteio sem editar a cena.

**Estado atual:** os banners não têm identidade temática nem arte própria.

**Esperado:** banners como **evento com tema**, cada um com arte, elenco em
destaque e período. O elenco em destaque deve sair de arquivo de dados.

Temas sugeridos (o usuário escolhe e complementa):

| Tema | Elenco em destaque | Observação |
|---|---|---|
| Dia dos Namorados | Naruto Valentine, Sasuke Valentine, Sabo Valentine, Nami Devil | as skins Valentine já existem no elenco |
| Natal | Zoro Natal, Luffy Natal, Chopper Natal, Franky Natal, Robin Natal, Naruto Natal, Brook Natal | é o tema com mais skins prontas do jogo |
| Verão / Praia | Nami Verão, Luffy Praia, Sasuke Praia, Sakura Praia, Ace Verão, Naruto Praia | |
| Esportes | Luffy Box, Luffy Futebol, Luffy Vôlei, Luffy Taekwondo, Gojo Muay Thai, Sasuke Muay Thai, Naruto Muay Thai, Sabo Boxe, Hinata Patins | agrupa por **tema**, não por classe |
| Realeza e Fantasia | Sabo Realeza, Hinata Rainha do Xadrez, Temari Elfa, Boa Hancock Maga, Mihawk Cavaleiro, Zoro Cavaleiro Sombrio | |
| Máfia | Crocodile Mafioso, Doflamingo Máfia, Gojo Máfia | três skins, banner pequeno |
| Terror / Halloween | Nami Halloween, Nami Bruxa, Law Drácula, Buggy Grimm, Megumi Caçador de Vampiros, Tashigi Caçadora | |
| Transformações | Goku SSJ, Goku Instinto Superior, Gohan SSJ2, Vegeta SSJ Blue, Naruto Seis Caminhos | banner de poder puro |

> Um **banner por classe** (só tanques, só suportes) é uma variação possível, mas
> tende a ser menos atraente que o tema — o jogador se conecta com "Natal", não
> com "Suporte". Vale como banner secundário.

**Aceite:** cadastrar um banner novo em dados o faz aparecer com seu elenco e
período, sem alteração de código.

## B23. Login diário — recompensa inconsistente e navegação errada

**Status 2026-08-03:** concluído. Calendário semanal e visão mensal consomem o
mesmo catálogo de personagens iniciantes e recompensas diárias. O elenco fica
em dados, e voltar de qualquer uma das duas telas retorna à MainScene.

**Estado atual:** três problemas.

1. **Inconsistência:** a tela anuncia um personagem como recompensa, mas ao abrir
   a visão do mês aparecem outros. Uma das duas fontes está errada.
2. **Elenco não escolhido:** o usuário quer definir quais personagens compõem a
   recompensa para iniciantes.
3. **Bug de navegação:** ao entrar em Sign In e clicar em voltar, retorna para
   **EventsScene**. Deve retornar para a **MainScene**.

**Esperado:**

1. A recompensa exibida e a do calendário devem ler **a mesma fonte** — sintoma
   clássico de duas listas. Unificar.
2. O elenco da recompensa vem de arquivo de dados.
3. Corrigir a pilha de navegação. Vale varrer as demais cenas: se Sign In errou,
   é provável que outras telas alcançadas por atalho tenham o mesmo problema.

**Sugestão de elenco para iniciante** — o critério deve ser **carregar o começo
sem definir o teto**: úteis, fáceis de entender e não dominantes.

| Dia | Personagem | Por quê |
|---|---|---|
| 1 | Naruto (Forma Padrão) | kit-base honesto, ensina o básico sem truque |
| 7 | Sakura (Praia) | a única curandeira pura; ensina que suporte importa |
| 14 | Luffy (Base) | kit deliberadamente simples, bom para comparar |
| 21 | Vegeta (SSJ Blue) | tanque que ensina a mecânica de acúmulo |
| 28 | Um Roxo de escolha do usuário | a recompensa que fecha o mês |

> Evitar dar os do topo (Muay Thaii, Kaido, Sakura no nível atual) logo no dia 1:
> o jogador que ganha o melhor personagem na primeira semana perde a razão de
> continuar invocando.

**Aceite:** a recompensa anunciada é sempre a mesma que o calendário mostra;
voltar de Sign In leva à MainScene.

## B24. FriendsScene — batalha e presentes

**Implementado em 2026-08-03:** a lista agora descobre os outros slots locais,
usa a formação salva deles no confronto amistoso sem recompensa econômica e
entrega presentes diretamente no save destinatário. Limites global e por amigo,
reset diário, caixa de entrada e estado pendente/resgatado ficam em `friends`
com migração do formato legado. Perfis demonstrativos continuam preenchendo a
lista quando ainda não existem duas contas locais.

**Estado atual:** a tela de amigos não tem interação.

**Esperado:**

1. **Batalhar contra a equipe do amigo** — usa a formação salva dele como time
   inimigo. Sem recompensa que desequilibre a economia; é confronto de vitrine.
2. **Enviar presente** a um amigo, com limite diário.
3. **Resgatar presentes** recebidos, com lista e estado (pendente / resgatado).

**Esperado da implementação:** presentes têm limite por dia e por amigo, definidos
em config. O estado dos presentes vive no save e precisa de migração.

**Aceite:** enviar, receber e resgatar funcionam entre duas contas locais; o limite
diário é respeitado e reseta na virada do dia.

## B25. Redução do elenco

**Estado atual:** 264 personagens ativos, muitos sem kit próprio e sem animação,
o que aumenta o custo de tudo — arte, balanceamento, telas e testes.

**Material de decisão gerado em 2026-08-03:**
`A:/Projetos/gacha-materiais/REVISAO_ELENCO_2026-08-03/`

- uma imagem por personagem, nomeada `<id>__<nome>.png`, separada por anime
- `ELENCO.csv` com id, nome, anime, raridade, estrelas, classe, base, skin,
  **se tem kit próprio**, **se tem animação** e coluna `EXCLUIR` em branco
- `EXCLUIR.txt` com um id por linha, para o usuário apagar quem quer manter

Distribuição atual: One Piece 156 · Naruto 90 · Dragon Ball 10 · Jujutsu Kaisen 8.

**Esperado, depois que o usuário devolver a lista:** remover do **elenco ativo**,
sem apagar dados de progresso — o `shared_state` já faz isso por
`filterActiveCharacterIds`, que remove do save quem sai do catálogo mantendo o
resto intacto. A remoção deve ser no roster, não no save.

**Aceite:** save de conta que possuía um personagem removido continua abrindo; a
formação limpa o slot em vez de quebrar; `validate_game.py` passa.

## B26. EquipmentScene — artefatos individuais com nível próprio

**Implementado em 2026-08-03:** artefatos agora são instâncias persistentes com
`id`, `key`, `level` e `owner`. Inventário fungível e `charEquip` por chave são
migrados no boot; tiers globais viram peças individuais com o bônus legado
absorvido e são aposentados. Loja, recompensas, mochila, detalhe do personagem,
desmontagem, perfil, formação e combate usam a mesma fonte. A tela de equipamentos
permite escolher o personagem da formação e evoluir cada peça separadamente.

O usuário escolheu o modelo de **peças individuais**: cada artefato é um objeto
com nível próprio, que se equipa em um personagem específico, para concentrar
investimento em quem mais compensa.

### O que existe hoje — dois sistemas em paralelo

Antes de qualquer coisa, é preciso saber que o jogo tem **duas** camadas de
equipamento, e elas não conversam:

**1. `shared.equipment` — por slot, valendo para a conta inteira.**
Seis slots (`Weapon`, `Armor`, `Helmet`, `Boots`, `Accessory`, `Ring`), cada um
com `tier` 0–18 e `awaken` 0–5. `Equipment.getTotalBonus` soma tudo e a
`BattleScene` **divide o resultado pelo tamanho da equipe**, distribuindo o bônus
igualmente entre os seis personagens. Não há escolha de em quem investir.

**2. `shared.charEquip` — por personagem, com itens do inventário.**
Mapeia `charEquip[idDoPersonagem][slot] = chaveDoItem`. O bônus vem de
`Progression.equipBonusPct`, em porcentagem conforme a raridade do item.

O ponto crítico: **o inventário é fungível**. `shared.inventory[chave] = quantidade`
— cinco espadas iguais são o número 5, não cinco objetos. Sem identidade
individual, não existe onde guardar "o nível desta espada".

### O que muda

O trabalho central **não é a mecânica de upgrade — é dar identidade às peças.**
De contagem por chave para instâncias.

**Modelo novo:** cada peça é uma instância com `id` único, `chave` do catálogo,
`nivel`, e `dono` (id do personagem ou nulo). O `charEquip` passa a apontar para
`id` de instância, não para chave de catálogo.

**Evolução:** subir o nível consome moeda e/ou material, por curva definida em
config. O bônus da peça passa a ser função de `raridade × nível`.

**Migração obrigatória:** `inventory[chave] = N` vira **N instâncias de nível 1**;
cada entrada de `charEquip` vira referência à instância correspondente. Save
antigo tem que abrir sem perder nada — nenhum item pode sumir na conversão.

### Decisão tomada: o tier por slot é absorvido

O sistema de tier por slot (`shared.equipment`) **é aposentado**. Todo o bônus de
equipamento passa a vir das peças individuais.

A razão é a própria motivação do pedido: escolher em quem investir só tem peso
quando não existe um bônus de conta diluído igualmente entre os seis. Enquanto o
tier por slot existisse, metade do poder de equipamento continuaria distribuída em
partes iguais e a decisão valeria menos.

### Conversão — o que precisa ser preservado

O save atual do usuário tem, no sistema de conta:

| Slot | Tier | Coeficiente |
|---|---:|---:|
| Weapon | 5 | 96,79 |
| Armor | 4 | 67,73 |
| Helmet | 3 | 42,75 |
| Boots | 2 | 22,34 |
| Accessory | 1 | 7,37 |
| Ring | 0 | 0,00 |

Total hoje: **ATK 96,8 · DEF 132,8 · HP 73,7** — distribuídos igualmente entre os
seis personagens da formação. O teto da curva é tier 18 = 751,5, então o
investimento atual está no início dela.

O `charEquip` do save já tem artefatos em três personagens (ids 95, 20044 e 9), e o
inventário está vazio — ou seja, tudo que existe hoje está equipado.

**Regra da conversão:** o poder total do jogador **não pode cair**. O bônus somado
das peças individuais depois da migração tem que ser maior ou igual ao que ele tinha
com o sistema de conta. Se a conversão gerar sobra, é aceitável — perda não é.

**Sugestão de forma:** converter o coeficiente acumulado de cada slot em nível
inicial da peça equivalente já equipada, e, quando não houver peça naquele slot,
gerar uma peça de nível correspondente e colocá-la no inventário. Assim ninguém
perde e o jogador ganha a decisão de realocar.

### Aceite

- Save antigo abre; nenhum item desaparece na conversão; o poder total do jogador
  não cai.
- Equipar e desequipar a mesma peça em personagens diferentes preserva o nível.
- Duas peças da mesma chave podem ter níveis diferentes e conviver no inventário.
- Subir o nível altera o poder exibido no perfil e na formação, pelo mesmo
  cálculo que o combate usa.
- `validate_game.py` cobre a migração com um save de exemplo do formato antigo.

---

# B-anexo. Economia de SP — referência para balanceamento

Valores atuais, lidos do código. Serve de base para os ajustes do usuário.

## Base (`logic/BattleConfig.lua`)

| Parâmetro | Valor | Significado |
|---|---:|---|
| `initialSpRatio` | 0,50 | começa com **50% do custo da própria ultimate** |
| `spPerBasic` | 24 | SP por ataque básico |
| `spPerCharged` | 34 | SP por ataque carregado |
| `spWhenHit` | 10 | SP ao **sofrer** dano |
| `chargePerBasic` | 50 | carga por básico |
| `chargeMax` | 100 | carregado dispara a cada **2 básicos** |

O custo da ultimate é o `maxSp` do personagem — padrão **100**, e usá-la zera o SP.
`initialSp = 50` existe mas fica inativo enquanto `initialSpRatio` estiver definido.

**Ciclo padrão:** começa em 50 → básico (74) → básico (98, carga cheia) → carregado
(100, capado) → ultimate por volta da 3ª ou 4ª ação. Apanhar acelera.

## Custos de ultimate fora do padrão

| Personagem | Custo |
|---|---:|
| Luffy (Muay Thaii) | 200 |
| Luffy (Taekwondo) · Zoro (Ano Novo) · Nami (Halloween) | 150 |
| Nami (Alice) | 130 |
| Zoro (Gutts) · Nami (Devil) | 120 |
| Nami (Cantora) · Nami (Hora do Chá) | 80 |

## Multiplicadores e bloqueios

| Efeito | Quem | Impacto |
|---|---|---|
| Ganho ×1,25 | Nami (Cantora) | todo SP que ela ganha |
| `spGainDown` | Nami (Verão) 35%, Brook (Cavaleiro) 40% | reduz ganho do alvo |
| `noResource` | Nami (Verão) | zera ganho de SP **e** de carga |
| `ultTax` | Luffy (Astronauta) | +25 no custo da próxima ultimate do alvo |
| Fases de chefe | — | +20 SP na fase 2, +35 na fase 3 |

## Ganhos por evento (kits)

| Evento | SP |
|---|---:|
| Contra-ataque bem-sucedido (qualquer um) | +10 |
| Goku (Instinto Superior) — por esquiva | +15 |
| Brook (Sans) — por esquiva | +12 |
| Gojo (Batalha) — por anulação do Infinito | +10 |
| Nami (Praia) — por ultimate anulada pelo Guarda-Sol | +20 |
| Vegeta (SSJ Blue) — por golpe recebido durante a provocação | +8 |
| Kaido — ao perder a última Placa | +15 |
| Barba Branca — por aliado protegido | +10 |
| Franky (Natal) — por escudo reconstruído | +8 |
| Ino (Páscoa) — por ação de aliado | +5 |
| Naruto (Muay Thai) — por golpe individual | +3 |
| Crocodile (Mafioso 2) — por ataque de devedor | +5 |
| Zoro (Cavaleiro Sombrio) — ao executar a presa | +50 |
| Sasuke (Valentine) — ao matar o Alvo do Ódio | SP cheio |
| Sabo (Realeza) — no aliado de maior ATK | SP cheio |

## Drenos

| Efeito | Quem | SP |
|---|---|---:|
| Palmas dos Oito Trigramas | Hinata (Patins de Gelo) | −2 por palma (64 palmas na ultimate) |
| Lâmina Gélida | Brook (Cavaleiro) | −15 / −25 / −30, e **metade volta para ele** |
| Proposta Irrecusável | Gojo (Máfia) | −25, repassado ao aliado com menos SP |
| Selo de Classe | Nami (Magaa) | −20 contra Skill e Suporte |

---

# C. Telas ainda não revisadas

O usuário está varrendo as cenas com esta grade fixa:

1. Tem algum texto que eu não consigo ler?
2. Tem algum elemento colado em outro ou na borda?
3. Tem botão que não faz nada?
4. Tem número que parece fixo e deveria mudar?
5. O que acontece quando está vazio / zerado?
6. Alguma regra do jogo acontece aqui e não está escrita na tela?

Pendentes: BattleScene · RosterScene · CharacterDetailScene · EquipmentScene ·
BondsScene · ModesScene · ArenaScene · CampaignScene · CampaignCutsceneScene ·
TrialTowerScene · WorldBossScene · FactionWarScene · ExploreScene · MainScene ·
InventoryScene · MiningScene · GalleryScene · RecruitScene · RecruitBannerScene ·
EventsScene · EventDiceScene · EventEggsScene · EventFindPrizeScene ·
EventHammerScene · EventHiLoScene · EventLuckyCatScene · EventRouletteScene ·
EventRpsScene · EventTreasureScene · MonthlyLoginScene · WeeklyLoginScene ·
QuestsScene · SettingsScene · LoginScene · ChatScene · FriendsScene · GuildScene ·
RankingScene · PlayScene

---

# D. Ordem sugerida de execução

1. **A1 e A2** — transversais, corrigidos no componente compartilhado, beneficiam
   telas que ainda nem foram revisadas
2. **B6 e B7** — Profile; pequenos, e B7 pode ser só restauração
3. **B3 e B4** — Market; B3 depende da verificação sobre o cinza
4. **B1** — bônus de fileira; pode exigir centralizar a regra antes
5. **B2** — aba de dados; a Parte 1 é imediata, a Parte 2 depende do acumulador
6. **B5** — e-mail; maior item, quatro entregas independentes

O que estiver bloqueado por decisão do usuário (o cinza do Market, por exemplo)
deve ser perguntado antes de implementar, não decidido no meio do caminho.
