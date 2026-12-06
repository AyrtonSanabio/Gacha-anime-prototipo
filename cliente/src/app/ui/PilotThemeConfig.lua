-- Piloto visual reversivel. Desativar nao altera escolhas nem save do jogador.
return {
    enabled = true,
    background = "pilotos_v1/cenario.png",
    panel = {
        file = "pilotos_v1/painel.png",
        crop = { x=14, y=84, width=998, height=328 },
        caps = { x=274, y=76, width=450, height=176 },
        scale = .16,
        minimumWidth = 94,
        minimumHeight = 30,
    },
    replacements = {
        ["op_coin.png"] = {file="pilotos_v1/moeda.png", nativeSize=112,
            crop={x=69,y=59,width=366,height=391}},
        ["op_backpack.png"] = {file="pilotos_v1/mochila.png", nativeSize=128,
            crop={x=81,y=84,width=349,height=362}},
    },
    roster = {detailWidth=220, backgroundDim=38, portraitTopInset=29, portraitInset=9},
}
