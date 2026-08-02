"""Regressoes puras da geometria e orientacao do palco 6x6."""

from pathlib import Path
import os
import sys

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "cliente" / "src"
PYLUA = Path(os.environ.get("PYLUA_DIR", r"A:\Tools\pylua"))


def main() -> int:
    if PYLUA.is_dir():
        sys.path.insert(0, str(PYLUA))
    from lupa import lua51

    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(
        f'package.path = "{SRC.as_posix()}/?.lua;'
        f'{SRC.as_posix()}/?/init.lua;" .. package.path'
    )
    lua.execute(
        r'''
        local Stage = require("app.logic.BattleStage")
        local Facing = require("app.logic.BattleFacing")
        local screen = { left = 0, right = 1136, bottom = 0, width = 1136, height = 640 }
        local player = Stage.slots("player", screen, 6)
        local enemy = Stage.slots("enemy", screen, 6)
        assert(#player == 6 and #enemy == 6)
        for slot = 1, 6 do
            assert(player[slot].x < 568 and enemy[slot].x > 568)
            assert(math.abs((1136 - player[slot].x) - enemy[slot].x) < 0.001)
            assert(player[slot].feetY >= Stage.hudBands(screen).bottomY)
        end
        local frontGap1 = player[2].x - player[1].x
        local frontGap2 = player[3].x - player[2].x
        local backGap1 = player[5].x - player[4].x
        local backGap2 = player[6].x - player[5].x
        assert(math.abs(frontGap1 - frontGap2) < 0.001)
        assert(math.abs(backGap1 - backGap2) < 0.001)
        assert(math.abs(frontGap1 - backGap1) < 0.001)
        assert(player[1].feetY == player[2].feetY and player[2].feetY == player[3].feetY)
        assert(player[4].feetY == player[5].feetY and player[5].feetY == player[6].feetY)
        assert(player[4].feetY > player[1].feetY)
        assert(player[1].height > 265 and player[4].height > 235)

        assert(Facing.shouldMirror({ id = 20050 }, false) == false)
        assert(Facing.shouldMirror({ id = 20050 }, true) == true)
        assert(Facing.shouldMirror({ id = 20057 }, false) == true)
        assert(Facing.shouldMirror({ id = 20057 }, true) == false)
        assert(Facing.shouldMirror({ id = 20050, sourceFacing = "left" }, false) == true)
        -- A arte estatica do Muay Thai olha para a esquerda, mas os seis
        -- quadros de ataque ja olham para a direita.
        assert(Facing.shouldMirror({ id = 20112 }, false) == true)
        assert(Facing.shouldMirrorAnimation({ id = 20112 }, false) == false)
        assert(Facing.shouldMirrorAnimation({ id = 20112 }, true) == true)
        '''
    )
    print("OK battle_layout: 12 slots, corredor central, HUD livre e orientacao por time")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
