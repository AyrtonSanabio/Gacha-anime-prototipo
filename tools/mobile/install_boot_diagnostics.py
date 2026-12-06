"""Instrumenta a entrada Lua no iPhone sem reinstalar o app ou alterar seus saves."""
from iphone_diagnostics import Device, ROOT


def bootstrap(source):
    prefix = r'''-- GACHA_IOS_BOOT_DIAGNOSTICS
local function bootLog(message)
    local path = cc.FileUtils:getInstance():getWritablePath() .. "gacha_boot.txt"
    local file = io.open(path, "a")
    if file then file:write(tostring(message) .. "\n"); file:close() end
end
bootLog("BOOT INICIO")
local good, problem = xpcall(function()
'''
    suffix = r'''
end, function(problem)
    return debug.traceback(tostring(problem), 2)
end)
if good then
    bootLog("BOOT ENTRADA LUA CONCLUIDA")
else
    bootLog("BOOT ERRO: " .. tostring(problem))
    pcall(function()
        local director = cc.Director:getInstance()
        local size = director:getWinSize()
        local scene = cc.Scene:create()
        local label = cc.Label:createWithSystemFont("Erro ao iniciar o jogo:\n" .. tostring(problem), "Arial", 18)
        label:setDimensions(math.max(200, size.width - 40), math.max(160, size.height - 40))
        label:setPosition(size.width / 2, size.height / 2)
        scene:addChild(label)
        director:runWithScene(scene)
    end)
end
return 0
'''
    return (prefix + source + suffix).encode('utf-8')


def main():
    original = (ROOT / 'cliente/src/main.lua').read_text(encoding='utf-8-sig')
    code = bootstrap(original)
    with Device() as device:
        afc = device.documents()
        try:
            afc.command(10, b'Documents/src\0')
        except FileNotFoundError as error:
            if 'status 8' not in str(error):
                raise
            afc.command(9, b'Documents/src\0')
        try:
            previous = afc.read_file('Documents/src/main.lua')
        except FileNotFoundError as error:
            if 'status 8' not in str(error):
                raise
        else:
            backup = ROOT / 'tmp/mobile-ios/device-main-before-diagnostics.lua'
            backup.parent.mkdir(parents=True, exist_ok=True)
            if not backup.exists():
                backup.write_bytes(previous)
        staging = 'Documents/src/main.lua.partial'
        afc.write_file(staging, code)
        if afc.read_file(staging) != code:
            raise RuntimeError('Conteudo enviado diferente do original')
        afc.command(24, staging.encode() + b'\0Documents/src/main.lua\0')
        print('Diagnostico Lua instalado e conferido no Gacha. Artes e saves preservados.')


if __name__ == '__main__':
    main()
