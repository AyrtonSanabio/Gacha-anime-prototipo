# Validacao automatizada

O comando publico permanece:

```powershell
python tools/validate_game.py
```

`validate_game.py` coordena compilacao Lua, verificacao de assets, contratos de
fonte, persistencia e smoke opcional. Os testes Lua estao separados por dominio
em `tools/validation/lua` e sao concatenados em ordem alfabetica no mesmo
runtime para preservar o comportamento anterior.

- `00_harness.lua`: dependencias e registrador de testes.
- `10_characters.lua`: roster, kits, registro, audio e formacao de equipes.
- `20_combat.lua`: formulas, efeitos, combate, timeline e relatorio.
- `30_progression.lua`: inventario, equipamento, formacao e progressao.
- `40_economy_and_modes.lua`: economia, gacha, eventos e modos.
- `99_return.lua`: devolve os resultados ao coordenador Python.

Ao adicionar um contrato, coloque o teste no dominio correspondente. Nao volte
a embutir uma grande string Lua no arquivo Python.
