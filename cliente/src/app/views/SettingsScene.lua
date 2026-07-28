
local SettingsScene = class("SettingsScene", cc.load("mvc").ViewBase)

-- Tela de configurações, acessível pelo ícone de engrenagem no topo do HUD
-- principal. Sem referência .csb mapeada (não documentada na engenharia
-- reversa) - layout genérico próprio. Controla volume de música/efeitos e
-- troca a faixa de música do hub de verdade (audio.setMusicVolume/
-- setSoundsVolume/playMusic, cocos/framework/audio.lua).

local ui = require("app.ui")

local function label(parent, text, x, y, size, color)
    local l = cc.Label:createWithSystemFont(text, "Arial", size or 18)
    l:setPosition(x, y)
    l:setColor(color or cc.c3b(255, 255, 255))
    parent:addChild(l)
    return l
end

local function icon(parent, file, x, y, scale)
    local s = display.newSprite("hud/" .. file, x, y):addTo(parent)
    if scale then s:setScale(scale) end
    return s
end

local function playClick()
    audio.playSound("sounds/btn_click.mp3")
end

local function toast(parent, text)
    local cx, cy = display.cx, display.cy
    if parent._activeToast then
        parent._activeToast.bg:stopAllActions()
        parent._activeToast.label:stopAllActions()
        parent._activeToast.bg:removeFromParent()
        parent._activeToast.label:removeFromParent()
        parent._activeToast = nil
    end
    local bg = cc.LayerColor:create(cc.c4b(20, 20, 30, 210), 360, 60)
    bg:setPosition(cx - 360/2, cy - 60/2)
    parent:addChild(bg, ui.LAYER.ETIQUETA)
    local l = cc.Label:createWithSystemFont(text, "Arial", 18)
    l:setPosition(cx, cy)
    parent:addChild(l, ui.LAYER.ETIQUETA_TEXTO)
    parent._activeToast = { bg = bg, label = l }
    local fadeOut = cc.Sequence:create(
        cc.DelayTime:create(1.3),
        cc.Spawn:create(cc.FadeOut:create(0.4), cc.FadeOut:create(0.4)),
        cc.CallFunc:create(function()
            bg:removeFromParent()
            l:removeFromParent()
            if parent._activeToast and parent._activeToast.bg == bg then
                parent._activeToast = nil
            end
        end)
    )
    bg:runAction(fadeOut:clone())
    l:runAction(fadeOut:clone())
end

-- barra de volume com moldura real (bar/renwutiao.png, jogo-fonte) no lugar
-- do retângulo cinza liso de antes; preenchimento continua desenhado por
-- cima com LayerColor (não achei um asset de "fill" isolado nesse recorte)
local function volumeBar(parent, x, y, pct)
    local w, h = 220, 18
    local bg = display.newSprite("hud/bar_volume_bg.png", x, y):addTo(parent)
    local bgSize = bg:getContentSize()
    bg:setScaleX(w / bgSize.width)
    bg:setScaleY(h / bgSize.height)
    local innerW, innerH = w - 10, h - 8
    local fill = cc.LayerColor:create(cc.c4b(255, 210, 100, 235), math.max(1, math.floor(innerW * pct)), innerH)
    fill:setPosition(x - innerW / 2, y - innerH / 2)
    parent:addChild(fill)
    return fill, innerW, innerH
end

function SettingsScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    local shared = require("app.shared_state")
    local Music = require("app.music")
    if not shared.settings.musicMuted then
        audio.playMusic(Music.currentHubTrack(), true)
    end
    local W, H = display.width, display.height
    local cx, cy = display.cx, display.cy

    -- fundo real da opção já selecionada (Music.currentBackground()) --
    -- antes era sempre bg_home.png fixo, então trocar o fundo aqui não
    -- mostrava nada até voltar pro Main
    local bg = display.newSprite("hud/" .. Music.currentBackground()):addTo(self)
    bg:setPosition(cx, cy)
    local function refreshBgSize()
        local bgSize = bg:getContentSize()
        bg:setScaleX(W / bgSize.width)
        bg:setScaleY(H / bgSize.height)
    end
    refreshBgSize()
    local dim = cc.LayerColor:create(cc.c4b(5, 8, 15, 170), W, H)
    dim:setPosition(display.left, display.bottom)
    self:addChild(dim)

    local topBar = display.newSprite("hud/bar_top_gradient.png")
    topBar:setAnchorPoint(0.5, 1)
    topBar:setPosition(cx, display.top)
    local tbSize = topBar:getContentSize()
    topBar:setScaleX(W / tbSize.width)
    topBar:setScaleY(90 / tbSize.height)
    self:addChild(topBar)
    label(self, "SETTINGS", cx, display.top - 28, 28, ui.HIFI_YELLOW)

    ----------------------------------------------------------------
    -- faixa de música do hub (troca de verdade via audio.playMusic)
    ----------------------------------------------------------------
    icon(self, "icon_music_label.png", cx, cy + 155, 0.6)
    local trackLabel = label(self, Music.TRACKS[shared.settings.trackIndex].name, cx, cy + 120, 16)

    local function applyTrack()
        trackLabel:setString(Music.TRACKS[shared.settings.trackIndex].name)
        if not shared.settings.musicMuted then
            audio.playMusic(Music.currentHubTrack(), true)
            audio.setMusicVolume(shared.settings.musicVolume)
        end
        shared.save()
    end

    local prevBtn = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            playClick()
            shared.settings.trackIndex = shared.settings.trackIndex - 1
            if shared.settings.trackIndex < 1 then shared.settings.trackIndex = #Music.TRACKS end
            applyTrack()
        end)
    prevBtn:setScale(0.4)
    prevBtn:setRotation(0)
    cc.Menu:create(prevBtn):move(cx - 110, cy + 120):addTo(self)

    local nextBtn = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            playClick()
            shared.settings.trackIndex = shared.settings.trackIndex + 1
            if shared.settings.trackIndex > #Music.TRACKS then shared.settings.trackIndex = 1 end
            applyTrack()
        end)
    nextBtn:setScale(0.4)
    nextBtn:setRotation(180)
    cc.Menu:create(nextBtn):move(cx + 110, cy + 120):addTo(self)

    ----------------------------------------------------------------
    -- mutar música (guarda o volume anterior pra restaurar ao desmutar) --
    -- dois botões empilhados (som ligado/mutado), só um visível por vez,
    -- mesmo padrão simples usado em outras telas pra estado on/off
    ----------------------------------------------------------------
    local muteOffBtn = cc.MenuItemImage:create("hud/icon_mute_off.png", "hud/icon_mute_off.png")
    local muteOnBtn = cc.MenuItemImage:create("hud/icon_mute_on.png", "hud/icon_mute_on.png")
    muteOffBtn:setScale(0.5)
    muteOnBtn:setScale(0.5)

    local function refreshMuteIcon()
        muteOffBtn:setVisible(not shared.settings.musicMuted)
        muteOnBtn:setVisible(shared.settings.musicMuted)
    end

    local function toggleMute()
        playClick()
        shared.settings.musicMuted = not shared.settings.musicMuted
        if shared.settings.musicMuted then
            shared.settings.musicVolumeBeforeMute = shared.settings.musicVolume
            audio.setMusicVolume(0)
        else
            shared.settings.musicVolume = shared.settings.musicVolumeBeforeMute
            audio.setMusicVolume(shared.settings.musicVolume)
            audio.playMusic(Music.currentHubTrack(), true)
        end
        refreshMuteIcon()
        shared.save()
    end
    muteOffBtn:onClicked(toggleMute)
    muteOnBtn:onClicked(toggleMute)
    refreshMuteIcon()
    cc.Menu:create(muteOffBtn, muteOnBtn):move(cx + 155, cy + 120):addTo(self)

    ----------------------------------------------------------------
    -- background do hub (troca de verdade, MainScene lê Music.currentBackground())
    ----------------------------------------------------------------
    Music.currentBackground()
    label(self, "Fundo do Hub", cx, cy + 70, 18, cc.c3b(200, 220, 255))
    local bgLabel = label(self, Music.BACKGROUNDS[shared.settings.backgroundIndex].name, cx, cy + 35, 16)

    -- troca a textura do fundo desta própria tela na hora, sem precisar
    -- voltar pro Main pra conferir como ficou
    local function refreshBgPreview()
        bgLabel:setString(Music.BACKGROUNDS[shared.settings.backgroundIndex].name)
        bg:setTexture("hud/" .. Music.currentBackground())
        refreshBgSize()
        shared.save()
    end

    local bgPrevBtn = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            playClick()
            shared.settings.backgroundIndex = shared.settings.backgroundIndex - 1
            if shared.settings.backgroundIndex < 1 then shared.settings.backgroundIndex = #Music.BACKGROUNDS end
            refreshBgPreview()
        end)
    bgPrevBtn:setScale(0.4)
    bgPrevBtn:setRotation(0)
    cc.Menu:create(bgPrevBtn):move(cx - 110, cy + 35):addTo(self)

    local bgNextBtn = cc.MenuItemImage:create("hud/login_arrow.png", "hud/login_arrow.png")
        :onClicked(function()
            playClick()
            shared.settings.backgroundIndex = shared.settings.backgroundIndex + 1
            if shared.settings.backgroundIndex > #Music.BACKGROUNDS then shared.settings.backgroundIndex = 1 end
            refreshBgPreview()
        end)
    bgNextBtn:setScale(0.4)
    bgNextBtn:setRotation(180)
    cc.Menu:create(bgNextBtn):move(cx + 110, cy + 35):addTo(self)

    ----------------------------------------------------------------
    -- volume de música e de efeitos (audio.setMusicVolume/setSoundsVolume,
    -- 0.0-1.0, aplicado imediatamente e persiste no engine entre telas)
    ----------------------------------------------------------------
    local VOLUME_STEP = 0.1

    local function makeVolumeRow(y, labelText, getVol, setVol)
        label(self, labelText, cx - 160, y + 34, 16, cc.c3b(200, 220, 255))
        local pctLabel = label(self, string.format("%d%%", math.floor(getVol() * 100 + 0.5)), cx + 150, y, 14)
        local fill, barW, barH = volumeBar(self, cx, y, getVol())

        local function refresh()
            local pct = getVol()
            fill:setContentSize(cc.size(math.max(1, math.floor(barW * pct)), barH))
            pctLabel:setString(string.format("%d%%", math.floor(pct * 100 + 0.5)))
        end

        -- botões reais de +/- (button/btn_jia.png e btn_jian.png) -- antes o
        -- "-" era um gambiarra achatando o "+" quase a zero, sem asset próprio
        local minusBtn = cc.MenuItemImage:create("hud/btn_jian.png", "hud/btn_jian.png")
            :onClicked(function()
                playClick()
                setVol(math.max(0, getVol() - VOLUME_STEP))
                refresh()
            end)
        minusBtn:setScale(1.0)
        cc.Menu:create(minusBtn):move(cx - 150, y):addTo(self)

        local plusBtn = cc.MenuItemImage:create("hud/btn_jia.png", "hud/btn_jia.png")
            :onClicked(function()
                playClick()
                setVol(math.min(1, getVol() + VOLUME_STEP))
                refresh()
            end)
        plusBtn:setScale(0.55)
        cc.Menu:create(plusBtn):move(cx + 144, y):addTo(self)
    end

    makeVolumeRow(cy - 10, "Volume da Música",
        function() return shared.settings.musicVolume end,
        function(v)
            shared.settings.musicVolume = v
            -- ajustar o volume manualmente desmuta (senão o + fica sem efeito)
            if shared.settings.musicMuted and v > 0 then
                shared.settings.musicMuted = false
                refreshMuteIcon()
                audio.playMusic(Music.currentHubTrack(), true)
            end
            audio.setMusicVolume(shared.settings.musicMuted and 0 or v)
            shared.save()
        end)

    makeVolumeRow(cy - 90, "Volume dos Efeitos",
        function() return shared.settings.soundVolume end,
        function(v)
            shared.settings.soundVolume = v
            audio.setSoundsVolume(v)
            shared.save()
        end)

    -- aplica o volume salvo assim que a tela abre (garante que o motor está
    -- sincronizado com shared_state, mesmo se algo mais tiver tocado antes) --
    -- respeita o mute (não reaplica o volume anterior por cima dele)
    audio.setMusicVolume(shared.settings.musicMuted and 0 or shared.settings.musicVolume)
    audio.setSoundsVolume(shared.settings.soundVolume)

    -- salva volume/faixa de música/fundo no disco ao sair (única saída da tela
    -- é este botão) -- essas escolhas passam a sobreviver ao fechar o app
    local backBtn = cc.MenuItemImage:create("hud/btn_back.png", "hud/btn_back.png")
        :onClicked(function() playClick(); shared.save(); self:getApp():enterScene("MainScene") end)
    cc.Menu:create(backBtn):move(display.left + 46, display.top - 28):addTo(self)
end

return SettingsScene
