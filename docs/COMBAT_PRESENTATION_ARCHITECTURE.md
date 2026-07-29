# Arquitetura de apresentacao do combate

## Limite de responsabilidade

`Combat` e `Skills` calculam a acao e produzem o resultado. A apresentacao nao
altera dano, alvo, custo, SP, status ou ordem de turno. Ela recebe uma acao ja
resolvida e a torna legivel.

```text
Combat/Skills -> evento resolvido -> BattleScene
BattleScene -> CombatPresentationController -> diretores visuais
JSON -> CombatMoveCompiler -> CombatTimelineScheduler -> CombatTimelinePlayer
```

## Modulos

- `CombatMoveDefinitions`: encontra a definicao por personagem e acao;
- `CombatMoveCompiler`: valida e expande presets antes da reproducao;
- `CombatTimelineScheduler`: converte tempo logico em agenda deterministica;
- `CombatTimelinePlayer`: traduz a agenda em `cc.Action`;
- `CombatPresentationController`: coordena cancelamento e callbacks;
- `CombatCameraDirector`: enquadramento, zoom e retorno neutro;
- `CombatScreenFxDirector`: flash e escurecimento abaixo do HUD;
- `CombatVfxDirector`: folhas de FX, janelas persistentes e pool de sprites;
- `CombatReactionPlayer`: stagger, knockback, launch, knockdown, guard, armor,
  execution e morte;
- `CombatAudio`: voz e camadas sonoras sincronizadas por evento/quadro.

## Agenda deterministica

O scheduler e Lua puro e nao depende do Cocos. `schedule()` produz a ordem de
execucao; `trace()` gera uma lista serializavel com tempo logico, tempo visivel,
dominio e ordem original. Assim o mesmo movimento pode ser comparado no teste,
na Oficina e no runtime sem depender de FPS.

`animation` acumula `hold` e `hitstop`. `real` ignora essas pausas. Eventos no
mesmo instante preservam a ordem escrita no JSON.

## Interrupcao

Nova acao e morte cancelam a timeline atual. O controlador restaura camera e
tela; o diretor de VFX encerra efeitos ativos; o player invalida callbacks e
devolve o personagem ao estado correto. Nenhum callback de uma acao antiga deve
vazar para o turno seguinte.

## Extensao segura

Para criar uma coreografia, edite apenas o JSON ou use a Oficina. Para criar um
novo tipo de reacao, altere presets e `CombatReactionPlayer`. Para trocar camera
ou VFX, altere o diretor correspondente. `BattleScene` so deve mudar quando o
contrato entre esses sistemas mudar.

## Lote atual

O esquema v4 cobre 16 personagens e 48 movimentos. Personagens restantes usam
o adaptador legado. A migracao pode ser incremental porque ambos devolvem o
mesmo handle cancelavel ao chamador.
