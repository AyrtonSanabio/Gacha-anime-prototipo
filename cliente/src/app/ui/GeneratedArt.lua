-- Componentes individuais gerados e inspecionados. Fallback preserva a UI legada.
local M={}
local Config=require("app.ui.PilotThemeConfig")
local function catalog()
    local ok,data=pcall(require,"app.ui.GeneratedArtCatalog")
    return ok and data or {entries={}}
end
function M.get(id)
    if not Config.enabled then return nil end
    local e=catalog().entries[id]
    if not e or not cc.FileUtils or not cc.FileUtils:getInstance():isFileExist("hud/"..e.file) then return nil end
    return e
end
function M.sprite(id)
    local e=M.get(id);if not e then return nil end
    local r=e.crop
    return cc.Sprite:create("hud/"..e.file,cc.rect(r.x,r.y,r.width,r.height)),e
end
function M.fittedSprite(id,w,h)
    local sprite,e=M.sprite(id);if not sprite then return nil end
    sprite:setScale(math.min(w/e.crop.width,h/e.crop.height))
    return sprite
end
function M.panel(parent,id,x,y,w,h,z)
    local e=M.get(id);if not e or not e.caps then return nil end
    local r,c,s=e.crop,e.caps,e.scale
    local minW=(r.width-c.width)*s+2
    local minH=(r.height-c.height)*s+2
    if w<minW or h<minH then return nil end
    local n=cc.Scale9Sprite:create("hud/"..e.file,cc.rect(r.x,r.y,r.width,r.height),cc.rect(c.x,c.y,c.width,c.height))
    n:setAnchorPoint(0,0);n:setPosition(x,y);n:setContentSize(cc.size(w/s,h/s));n:setScale(s)
    parent:addChild(n,z or 0);return n
end
local function face(id,w,h)
    local root=cc.Sprite:create();root:setContentSize(cc.size(w,h))
    if not M.panel(root,id,0,0,w,h,0) then return nil end
    return root
end
function M.button(family,w,h,selected)
    local ids={}
    for _,state in ipairs({selected and "SELECTED" or "NORMAL","PRESSED","DISABLED"}) do
        ids[#ids+1]="UI_BUTTON_"..family.."_"..state
        if not M.get(ids[#ids]) then return nil end
    end
    local normal=face(ids[1],w,h);local pressed=face(ids[2],w,h);local disabled=face(ids[3],w,h)
    if not normal or not pressed or not disabled then return nil end
    return normal,pressed,disabled
end
return M
