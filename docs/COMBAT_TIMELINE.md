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

Em `motion.x`, `0` e a marca inicial e `1` e a distancia total recebida pelo
executor. O sinal e invertido automaticamente para o time inimigo.

O `hitstop` e o `hold` congelam pose e movimento sem alterar o tempo logico dos
marcadores seguintes. O `hold` serve para leitura de antecipacao; ele nunca
dispara contato. O executor converte o tempo logico em tempo de reproducao. Um contato
com `primary: true` determina quando o dano total aparece; contatos secundarios
causam reacao, FX e audio sem repetir o numero.

## Estados e interrupcao

Cada acao percorre `startup`, `active`, `recovery` e `idle`. O executor devolve
um handle cancelavel. Troca de acao e morte cancelam todos os eventos pendentes,
evitando audio, FX ou retorno ao idle depois da interrupcao. A morte e uma
reacao formal e remove a figura do palco.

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

## Garantias

- a timeline nao calcula dano;
- o mesmo JSON alimenta jogo e preview;
- velocidade escala pose, movimento, hitstop e audio juntos;
- eventos em `real` permanecem independentes das pausas da animacao;
- VFX reutilizam sprites por cue, com limite de pool e cancelamento explicito;
- tomadas sempre retornam a camera ao enquadramento neutro;
- efeitos de tela ficam abaixo do HUD e nao escondem a leitura das barras;
- personagens nao migrados continuam no adaptador legado;
- o time inimigo reutiliza a timeline com direcao invertida;
- morte e nova acao cancelam callbacks pendentes.
