
cc.FileUtils:getInstance():setPopupNotify(false)
cc.FileUtils:getInstance():addSearchPath("src/")
cc.FileUtils:getInstance():addSearchPath("res/")

require "config"
require "cocos.init"
require("app.fonts").install()

local function main()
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

local status, msg = xpcall(main, __G__TRACKBACK__)
if not status then
    print(msg)
    -- tambem em arquivo: o console do build nativo nao da para capturar
    pcall(function() require("app.log").write("FALHA NO BOOT\n" .. tostring(msg)) end)
end
