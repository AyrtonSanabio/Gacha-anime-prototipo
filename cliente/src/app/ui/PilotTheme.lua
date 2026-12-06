-- Adaptador dos pilotos e lotes revisados. Originais ficam intactos.
local Config = require("app.ui.PilotThemeConfig")
local M = {config=Config}

local function available(file)
    return Config.enabled and cc.FileUtils
        and cc.FileUtils:getInstance():isFileExist("hud/"..file)
end
function M.background(fallback)
    return available(Config.background) and Config.background or fallback
end
function M.active()
    return available(Config.background) and available(Config.panel.file)
end
function M.replacement(file)
    local alias=(Config.generatedReplacements or {})[file]
    local entry=alias and require("app.ui.GeneratedArt").get(alias.id)
    if entry then
        return {file=entry.file,crop=entry.crop,nativeSize=alias.nativeSize}
    end
    local spec=Config.replacements[file]
    return spec and available(spec.file) and spec or nil
end
function M.sprite(file)
    local spec=M.replacement(file)
    if not spec then return nil end
    local r=spec.crop
    return cc.Sprite:create("hud/"..spec.file,cc.rect(r.x,r.y,r.width,r.height)),spec
end
function M.legacyScale(spec)
    return spec.nativeSize/math.max(spec.crop.width,spec.crop.height)
end
function M.menuItem(file)
    local normal,spec=M.sprite(file)
    if not normal then return nil end
    local selected=M.sprite(file)
    selected:setColor(cc.c3b(255,244,205))
    return cc.MenuItemSprite:create(normal,selected),spec
end
function M.panel(parent,x,y,width,height,z,role)
    if Config.enabled then
        local generated=require("app.ui.GeneratedArt").panel(parent,role or "UI_PANEL_PRIMARY",x,y,width,height,z)
        if generated then return generated end
    end
    local spec=Config.panel
    if not available(spec.file) or width<spec.minimumWidth or height<spec.minimumHeight then return nil end
    local r,c=spec.crop,spec.caps
    -- API Cocos 3.5: file, delimitation rect, capInsets. A escala uniforme
    -- conserva cantos pequenos mesmo quando o destino e um painel vertical.
    local panel=cc.Scale9Sprite:create("hud/"..spec.file,
        cc.rect(r.x,r.y,r.width,r.height),cc.rect(c.x,c.y,c.width,c.height))
    panel:setAnchorPoint(0,0)
    panel:setPosition(x,y)
    panel:setContentSize(cc.size(width/spec.scale,height/spec.scale))
    panel:setScale(spec.scale)
    parent:addChild(panel,z or 0)
    return panel
end
return M
