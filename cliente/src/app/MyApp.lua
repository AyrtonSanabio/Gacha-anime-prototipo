
local MyApp = class("MyApp", cc.load("mvc").AppBase)
local Log = require("app.log")

-- Rede de seguranca na troca de tela.
--
-- Um erro dentro de onCreate derrubava a cena inteira sem deixar rastro: o
-- console do build nativo nao e capturavel (ler a saida do HelloLua.exe por
-- pipe devolve zero byte), entao o sintoma para quem joga era simplesmente
-- "cliquei e nao aconteceu nada". Aqui o erro vira uma linha no gacha_log.txt,
-- ao lado do save, com traceback -- e o jogo tenta continuar na tela anterior
-- em vez de ficar preso.
function MyApp:enterScene(sceneName, transition, time, more)
    local view
    local ok, err = xpcall(function()
        view = MyApp.super.enterScene(self, sceneName, transition, time, more)
    end, function(mensagem)
        return debug.traceback(tostring(mensagem), 2)
    end)
    if ok then return view end

    Log.write("ERRO ao abrir a cena", sceneName, "\n" .. tostring(err))
    if sceneName ~= "MainScene" then
        Log.write("voltando para MainScene")
        return MyApp.super.enterScene(self, "MainScene")
    end
    -- Sem uma MainScene anterior, continuar esconderia a falha numa tela preta.
    -- Deixa o bootstrap registrar e apresentar o erro original.
    error(err, 0)
end

function MyApp:onCreate()
    Log.write("=== sessao iniciada; log em", Log.path(), "===")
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
