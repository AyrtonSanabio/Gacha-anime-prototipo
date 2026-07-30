# Auditoria visual de telas - 2026-07-30

## Objetivo

Este passe unifica a apresentacao das 45 cenas do cliente sem substituir artes
existentes nem alterar regras de jogo. O sistema visual agora usa componentes
redimensionaveis em Lua, portanto os paineis e botoes continuam adaptaveis a
resolucoes diferentes.

## Contrato visual compartilhado

- `ui.topBar`: titulo, sombra, linha amarela e marcas editoriais.
- `ui.backButton`: retorno com acento amarelo e hitbox preservada.
- `ui.mangaPanel`: painel creme, sombra, borda dupla e faixa de titulo opcional.
- `ui.sectionBand`: separador escuro com acento amarelo.
- `ui.actionButton`: botao principal/secundario com tamanho e tipografia uniformes.
- `app.fonts`: fonte de titulo e corpo do projeto; Arial fica apenas como fallback
  interno do engine ou em campos nativos que nao aceitam `cc.Label`.
- Texto em superficie creme deve ser preto. Texto branco fica reservado para
  faixas escuras, fundos ilustrados e estados de alto contraste.

## Cobertura das cenas

### Combate e equipe

- `BattleScene.lua`: composicao de combate ja especializada; recebe o novo
  cabecalho global sem alterar timeline, audio ou hitstop.
- `FormationScene.lua`: composicao em perspectiva, slots e seletor ja especializados.
- `RosterScene.lua`: grade manga, filtros e selecao ja especializados.
- `CharacterDetailScene.lua`: composicao esquerda preservada; painel direito e
  modal de habilidades mantidos; tipografia do fechamento foi padronizada.
- `EquipmentScene.lua`: painel do personagem, arsenal, cards e CTA reorganizados.
- `BondsScene.lua`: resumo, estados ativos e paginacao ganharam hierarquia.
- `DisassembleScene.lua`: composicao de desmontagem existente preservada.

### Modos e progressao

- `ModesScene.lua`: hub diagonal ilustrado preservado.
- `ArenaScene.lua`: status, rivais, risco e CTA padronizados.
- `CampaignScene.lua`: progresso, capitulos e nos receberam leitura editorial.
- `CampaignCutsceneScene.lua`: placa de confronto e dialogo cinematografico.
- `TrialTowerScene.lua`: painel de progresso e CTA consolidados.
- `WorldBossScene.lua`: relatorio, ataque e resgate separados por prioridade.
- `FactionWarScene.lua`: painel de comando e acoes principal/secundaria.
- `ExploreScene.lua`: hub de aventura centralizado existente preservado.

### Economia e colecao

- `MainScene.lua`: HUD principal especializado preservado.
- `InventoryScene.lua`: mochila e inspecao de itens ja especializados.
- `ShopScene.lua`: vitrine existente preservada e integrada ao cabecalho global.
- `BellyMarketScene.lua`: modal tematico recebeu identificacao global.
- `MiningScene.lua`: recompensas, tentativas e escavacao foram reorganizadas.
- `GalleryScene.lua`: galeria ilustrada existente preservada.
- `RecruitScene.lua`: selecao de anime existente preservada.
- `RecruitBannerScene.lua`: pools, pity e resultados especializados preservados.

### Eventos e recompensas

- `EventsScene.lua`: agenda visual existente preservada.
- `EventDiceScene.lua`: duelo, resultado e CTA separados.
- `EventEggsScene.lua`: instrucao transformada em faixa de leitura.
- `EventFindPrizeScene.lua`: status de embaralhamento em painel proprio.
- `EventHammerScene.lua`: instrucao e cards de bau reforcados.
- `EventHiLoScene.lua`: carta, dock de acoes e fonte do projeto.
- `EventLuckyCatScene.lua`: resultado em superficie legivel.
- `EventRouletteScene.lua`: hierarquia de premios reforcada.
- `EventRpsScene.lua`: escolha principal explicitada.
- `EventTreasureScene.lua`: risco e controles agrupados.
- `MonthlyLoginScene.lua`: ciclo mensal e CTA padronizados.
- `WeeklyLoginScene.lua`: calendario existente preservado; atalho sem Arial.
- `QuestsScene.lua`: paineis de missoes e cadeias existentes preservados.

### Social e sistema

- `ProfileScene.lua`: perfil editorial existente preservado.
- `SettingsScene.lua`: audio e aparencia reunidos num painel responsivo.
- `LoginScene.lua`: acesso ao servidor virou uma composicao unica e legivel.
- `ChatScene.lua`: entrada, fonte e retorno padronizados.
- `FriendsScene.lua`: retorno e notificacoes tipograficas padronizados.
- `GuildScene.lua`: operacoes receberam separador e navegacao global.
- `MailScene.lua`: retorno e notificacoes tipograficas padronizados.
- `RankingScene.lua`: retorno global; poder dinamico preservado.
- `PlayScene.lua`: tela legada usa a fonte de titulo do projeto.

## Regras para novos ajustes

1. Nao criar retangulos brancos soltos se `ui.mangaPanel` resolver o caso.
2. Nao montar manualmente um CTA comum; usar `ui.actionButton`.
3. Nao usar Arial diretamente em novos `cc.Label`.
4. Preservar composicoes especializadas de Crew, Formation, Recruit e Battle.
5. Validar com `python tools/validate_game.py` antes de qualquer commit.
6. Nao abrir o simulador automaticamente; a verificacao visual e manual pelo usuario.
