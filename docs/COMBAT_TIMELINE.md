# Timeline de combate

## Objetivo

Sincronizar pose, deslocamento, som, contato, reacao do alvo, camera e efeitos
por tempo. A logica de dano continua em `BattleEngine`; a timeline apenas
apresenta um resultado que ja foi calculado.

## Fonte canonica

- dados: `cliente/res/data/combat_move_timelines.json`;
- carregador: `cliente/src/app/logic/CombatMoveDefinitions.lua`;
- compilador: `cliente/src/app/logic/CombatMoveCompiler.lua`;
- agenda pura: `cliente/src/app/logic/CombatTimelineScheduler.lua`;
- executor: `cliente/src/app/logic/CombatTimelinePlayer.lua`;
- coordenacao: `cliente/src/app/logic/CombatPresentationController.lua`;
- diretores: `CombatCameraDirector.lua`, `CombatScreenFxDirector.lua` e
  `CombatVfxDirector.lua`;
- reacoes e morte: `cliente/src/app/logic/CombatReactionPlayer.lua`;
- integracao: `cliente/src/app/combat_animation.lua` e `BattleScene.lua`.

O preview usa `combat_move_timelines.js`, gerado a partir do JSON:

```powershell
python tools/export_combat_move_timelines.py
```

## Esquema v4

- `duration`: duracao logica, sem somar os congelamentos de impacto;
- `phases`: intervalos de `startup`, `active` e `recovery`;
- `poses`: instante irregular e quadro visual;
- `motion`: deslocamento, altura, escala, rotacao e `easing`;
- `events/contact`: contato, intensidade, reacao, FX, `hitstop` e contato
  primario;
- `events/fx`: antecipacao, impacto ou residuo visual;
- `events/fx_window`: efeito persistente entre o inicio e a duracao declarada;
- `events/camera`: pulso de camera, zoom, intensidade e duracao;
- `events/hold`: pausa de antecipacao sem contato, dano ou reacao;
- `events/camera` com `mode: "shot"`: tomada delimitada, com foco no ator,
  alvo ou ponto medio e tempos independentes de entrada e saida;
- `events/screen_fx`: flash branco ou escurecimento sobre o palco, abaixo do HUD;
- `events/audio_group`: sons simultaneos associados aos quadros auditados.
- `timeDomain: "animation"`: marcador acompanha `hold` e `hitstop` (padrao);
- `timeDomain: "real"`: marcador usa relogio continuo, util para flashes e
  elementos de interface que nao devem atrasar junto da pose.

Camera, reacao e hitstop aceitam presets centralizados em
`CombatPresentationPresets.lua`. O compilador expande os presets, valida fases,
dominios, contatos primarios e janelas antes de o Cocos receber a definicao.
O preset composto `IMPACT` deriva do mesmo nivel (`light`, `medium`, `heavy` ou
`ultimate`) o hitstop, o pulso de camera e o flash. Isso impede que cada camada
do impacto seja afinada com intensidades contraditorias.

Em `motion.x`, `0` e a marca inicial e `1` e a distancia total recebida pelo
executor. O sinal e invertido automaticamente para o time inimigo.

O `hitstop` e o `hold` congelam pose e movimento sem alterar o tempo logico dos
marcadores seguintes. O `hold` serve para leitura de antecipacao; ele nunca
dispara contato. O executor converte o tempo logico em tempo de reproducao. Um contato
com `primary: true` determina quando o dano total aparece; contatos secundarios
causam reacao, FX e audio sem repetir o numero.

O contato primario tambem e o unico ponto de commit visual do resultado:

- a barra principal de HP cai ou sobe;
- a barra residual acompanha com atraso curto;
- o numero de dano, cura ou status aparece;
- o contador de sobreviventes muda;
- uma morte letal inicia sua saida depois do hitstop.

O HP logico continua sendo resolvido antes pela simulacao. `BattleScene` mantem
um `visualHp` separado durante a apresentacao para que a interface nunca revele
o resultado antes da pose de contato. Dano em area confirma todas as barras
alteradas no mesmo contato primario.

## Estados e interrupcao

Cada acao percorre `startup`, `active`, `recovery` e `idle`. O executor devolve
um handle cancelavel. Troca de acao e morte cancelam todos os eventos pendentes,
evitando audio, FX ou retorno ao idle depois da interrupcao. A morte e uma
reacao formal e remove a figura do palco.

O agendador do turno usa a duracao real devolvida pela apresentacao como piso.
Assim, o modo rapido nao inicia outra acao enquanto a timeline anterior ainda
esta em `recovery`. O adaptador legado sintetiza um contato no instante do FX
antigo para receber as mesmas garantias de HP, flash, tremor e morte.

## Personagens migrados

As tres acoes dos seguintes personagens usam o esquema v4:

- Sabo Boxe (`20105`);
- Sasuke Muay Thai (`20112`);
- Zoro Ano Novo (`20124`);
- Goku Super Saiyajin (`20029`).
- Luffy Box (`20044`), Egghead (`20049`), Elbaf (`20050`), Monge (`20057`) e
  Parkour (`20067`);
- Zoro Carnaval (`20125`), Cavaleiro Sombrio (`20126`) e Natal (`20128`);
- Nami Alice (`20078`), Bruxa (`20079`), Devil (`20081`) e Praia (`20088`).

Sao 16 personagens e 48 movimentos declarativos. Os demais continuam no
adaptador `CombatTimelinePlayer.fromLegacy`, sem perder as animacoes atuais.

## Oficina de Batalha

O preview local exibe uma timeline por ataque com pistas para fases, poses,
movimento, pausas, contatos, FX pontual, janela de FX, efeitos de tela, camera e
audio. Os marcadores podem ser arrastados; a
duracao pode ser escalada; `Restaurar` recupera a definicao canonica e
`Exportar timelines` baixa o JSON editado. O preview soma `hitstop`, portanto o
ritmo visto ali corresponde ao runtime. Alterar a versao do esquema invalida o
rascunho antigo do navegador para impedir que uma definicao antiga esconda os novos
eventos.

## Validacao

```powershell
python tools/export_combat_move_timelines.py
python tools/test_combat_move_timelines.py
python tools/validate_game.py
python tools/smoke_scenes.py BattleScene --save-novo
```

O ensaio de impacto executa a cena real com Sabo Boxe e percorre ataque basico,
carregado e ultimate sobre uma copia isolada do save. Ele mede o preparo da
apresentacao, confirma o contato primario e grava GIF, trace e capturas em
`_test_output/combat_impact_sabo`:

```powershell
python tools/test_combat_impact.py --allow-visible-window
```

**Esse comando e invasivo:** abre o simulador e assume o foco para capturar o
backbuffer OpenGL. Nunca deve ser executado sem autorizacao explicita de quem
esta usando o computador. Sem `--allow-visible-window`, a ferramenta aborta.

As definicoes das 12 unidades da batalha sao compiladas ao criar o controlador,
antes da primeira escolha do jogador. No ensaio de Sabo, isso reduziu o preparo
do primeiro ataque de aproximadamente 2,5 s para 17 ms; carregado e ultimate
ficaram abaixo de 25 ms.

## World Boss

A incursao reutiliza `CombatAnimation.playStageAttack` em vez de trocar texturas
manualmente. As seis unidades ficam visiveis numa faixa de retratos, mas apenas
o atacante atual ocupa a area de foco. A proxima ultimate so comeca quando a
timeline anterior conclui, eliminando sobreposicao.

O enquadramento e reaplicado pelo callback `onPose` depois de cada troca de
quadro. Isso confina inclusive folhas geradas com canvases diferentes. Como o
mesmo `CombatTimelinePlayer` da batalha e usado, voz, grupos sonoros por quadro,
contato e FX tambem sao preservados no World Boss.

## Garantias

- a timeline nao calcula dano;
- o mesmo JSON alimenta jogo e preview;
- velocidade escala pose, movimento, hitstop e audio juntos;
- eventos em `real` permanecem independentes das pausas da animacao;
- VFX reutilizam sprites por cue, com limite de pool e cancelamento explicito;
- tomadas sempre retornam a camera ao enquadramento neutro;
- efeitos de tela ficam abaixo do HUD e nao escondem a leitura das barras;
- flashes de contato cobrem o palco sem formar uma faixa retangular e possuem
  opacidade limitada para preservar a leitura das poses;
- HP, numero, reacao, flash, camera e morte partem do mesmo contato primario;
- a barra residual torna o tamanho do dano legivel sem atrasar a simulacao;
- o intervalo entre turnos nunca e menor que a duracao real da apresentacao;
- personagens nao migrados continuam no adaptador legado;
- o time inimigo reutiliza a timeline com direcao invertida;
- morte e nova acao cancelam callbacks pendentes.
