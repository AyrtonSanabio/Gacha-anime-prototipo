
local MyApp = class("MyApp", cc.load("mvc").AppBase)

function MyApp:onCreate()
    -- semeia com resolução de milissegundo quando dá (math.newrandomseed usa
    -- socket.gettime); os.time() sozinho muda só por segundo, e no msvcrt os
    -- PRIMEIROS math.random de seeds vizinhas saem quase iguais -- era isso
    -- que deixava sorteios de boot (ex.: reroll diário da loja) parecidos.
    if math.newrandomseed then
        math.newrandomseed()
    else
        math.randomseed(os.time())
    end
    -- descarta os primeiros valores (correlacionados com a seed no msvcrt)
    for _ = 1, 8 do math.random() end

    -- pré-carrega o som de clique uma vez no início do app inteiro, pra nunca
    -- ter atraso de "primeiro play" (decode do mp3) ao clicar em qualquer botão
    audio.preloadSound("sounds/btn_click.mp3")
end

return MyApp
