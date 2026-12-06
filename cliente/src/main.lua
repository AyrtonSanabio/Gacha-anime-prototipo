
local function main()
    -- Inclui o framework e as fontes na protecao: erros aqui tambem impedem
    -- a primeira cena, antes de existir o logger da aplicacao.
    cc.FileUtils:getInstance():setPopupNotify(false)
    cc.FileUtils:getInstance():addSearchPath("src/")
    cc.FileUtils:getInstance():addSearchPath("res/")
    require "config"
    require "cocos.init"
    require("app.fonts").install()

    -- Smoke tests podem abrir uma cena isolada sem reescrever este arquivo.
    -- Sem a variável, o comportamento normal continua exatamente igual.
    local requested = os.getenv and os.getenv("GACHA_TEST_SCENE") or nil
    local firstScene = requested and requested:match("^[%a_][%w_]*Scene$") and requested or "MainScene"
    -- Telas que dependem de uma seleção (CharacterDetailScene) precisam do id,
    -- senão caem no personagem padrão e o smoke test não cobre o caso real.
    local character = os.getenv and os.getenv("GACHA_TEST_CHARACTER") or nil
    if character and character:match("^%d+$") then
        require("app.shared_state").selectedCharacter =
            { id = tonumber(character), returnScene = "MainScene" }
    end
    require("app.MyApp"):create():run(firstScene)
end

local status, msg = xpcall(main, function(problem)
    return debug.traceback(tostring(problem), 2)
end)
if not status then
    print(msg)
    -- Registra inclusive falhas anteriores ao carregamento de app.log.
    pcall(function()
        local path = cc.FileUtils:getInstance():getWritablePath() .. "gacha_boot.txt"
        local file = io.open(path, "a")
        if file then file:write("FALHA NO BOOT\n", tostring(msg), "\n"); file:close() end
    end)
    pcall(function() require("app.log").write("FALHA NO BOOT\n" .. tostring(msg)) end)
    -- Fallback para runtimes antigos que ignoram o erro retornado pelo Lua.
    -- O bootstrap iOS atual recebe o mesmo erro e apresenta sua tela nativa.
    pcall(function()
        local director = cc.Director:getInstance()
        local size = director:getWinSize()
        local scene = cc.Scene:create()
        local label = cc.Label:createWithSystemFont("Erro ao iniciar o jogo:\n" .. tostring(msg), "Arial", 18)
        label:setDimensions(math.max(200, size.width - 40), math.max(160, size.height - 40))
        label:setPosition(size.width / 2, size.height / 2)
        scene:addChild(label)
        director:runWithScene(scene)
    end)
    error(msg, 0)
end
