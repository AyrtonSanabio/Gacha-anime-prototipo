# Sistema canonico de personagens

## Regra de dependencia

Consumidores novos consultam `app.characters.CharacterRegistry`. Uma tela nao
deve montar um personagem fazendo `require` separado de roster, kit, audio, rig
e limites de arte.

```lua
local Characters = require("app.characters.CharacterRegistry")
local definition = Characters.get(characterId)

definition.identity             -- nome, anime, arte e stats base
definition.progression          -- raridade, estrelas e disponibilidade
definition.combat.kit           -- basico, carregado, ultimate e passiva
definition.combat.hasCustomKit  -- distingue kit autoral do fallback
definition.presentation         -- fullbody, portrait, rig e limites alfa
definition.audio                -- voz e franquia sonora
```

Telas de lista devem preferir as leituras leves, que nao montam kit, audio e
rig para os 264 personagens:

```lua
Characters.identity(characterId)
Characters.roster()
Characters.byAnime(animeName)
Characters.animes()
Characters.classes()
```

Posse, concessao e fragmentos de duplicata pertencem a
`app.services.CharacterCollectionService`, nao ao registro de leitura.
O mesmo servico oferece `searchOwned(shared, query, excludedIds)` para seletores
de personagens pesquisarem a colecao sem remontar indices dentro das views.

`CharacterData.getDefinitionById(id)` existe como ponte para codigo legado.

## Organizacao

- `app/characters/CharacterRegistry.lua`: API canonica e cache por ID.
- `app/services/CharacterCollectionService.lua`: posse, concessao e duplicatas.
- `app/characters/KitCatalog.lua`: somente definicoes estaticas dos kits.
- `app/characters/CharacterStatusCatalog.lua`: metadados dos efeitos de status.
- `app/characters/CharacterKitUtils.lua`: utilitarios puros usados pelos hooks.
- `app/characters/CharacterDamageRules.lua`: modificadores e redirecionamento de dano.
- `app/logic/CharacterKits.lua`: runtime das regras especiais de combate.
- `app/logic/CharacterData.lua`: compatibilidade, stats e progressao legada.
- `app/logic/Skills.lua`: fallback e composicao do kit jogavel.

Os grandes manifests gerados (`art_bounds.lua` e `rig_data.lua`) permanecem em
arquivos proprios. Eles sao dados gerados por ferramentas e nao devem inflar a
definicao manual de cada personagem.

## Contratos

1. ID de personagem e imutavel e numerico.
2. Todo personagem do roster aparece uma vez no registro.
3. Todo registro possui um kit jogavel completo, mesmo que use fallback.
4. Definicoes do catalogo sao tratadas como somente leitura.
5. Estado de batalha pertence a unidade instanciada, nunca ao catalogo.
6. Novas telas dependem do registro; modulos de combate podem depender do
   runtime quando precisam executar os ganchos especiais.

## Migracao incremental

Os arquivos legados continuam aceitos para nao quebrar saves, ferramentas e
264 personagens de uma vez. Ao tocar numa tela que consulta dois ou mais
aspectos do personagem, substitua esses acessos por `CharacterRegistry.get`.
Para listas e filtros, use as leituras leves do registro. Para mutar a colecao,
use `CharacterCollectionService`. Nao duplique informacao dentro da tela.

## Onde adicionar cada mudanca

- Nova identidade, skin ou stat base: fonte do roster consumida por
  `CharacterData`.
- Nova descricao de habilidade: `KitCatalog`.
- Novo comportamento especial: hook em `CharacterKits`, reutilizando
  `CharacterKitUtils`.
- Novo status: `CharacterStatusCatalog` e o hook que o aplica.
- Nova arte/rig/voz: manifest correspondente; o registro agrega a leitura.
