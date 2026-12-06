-- Moldura compartilhada; a ilustracao continua sendo criada pela propria tela.
local Art=require("app.ui.GeneratedArt")
local Style=require("app.ui.ItemCardFrameStyle")
local M={}

function M.layout(x,y,w,h,withName)
    local nameSpace=withName and (Style.nameHeight+Style.nameGap) or 0
    return {
        bounds={x=x,y=y,width=w,height=h},
        content={x=x+Style.inset,y=y+Style.footer+nameSpace,
            width=w-2*Style.inset,height=h-Style.top-Style.footer-nameSpace},
        name={x=x+w/2,y=y+Style.footer+Style.nameHeight/2,
            width=w-2*Style.inset,height=Style.nameHeight},
        badge={x=x+w*Style.badgeCenter,y=y+Style.badgeY,
            width=w*Style.badgeWidth,height=Style.badgeHeight},
        footer={x=x+Style.inset,y=y+Style.badgeY,width=w*.66-Style.inset},
    }
end

function M.create(parent,x,y,w,h,z,withName)
    local layout=M.layout(x,y,w,h,withName)
    if layout.content.width<=0 or layout.content.height<=0 then return nil end
    local skin=Art.panel(parent,Style.asset,x,y,w,h,z)
    if not skin then return nil end
    layout.skin=skin
    return layout
end

function M.fitLabel(label,width)
    local size=label:getContentSize()
    label:setScale(size.width>0 and math.min(1,width/size.width) or 1)
end

function M.selection(node,bounds,selected)
    node:clear()
    if not selected then return end
    local x,y,w,h=bounds.x,bounds.y,bounds.width,bounds.height
    local cut=math.min(Style.selectionCut,w*.08,h*.08)
    node:drawPolygon({cc.p(x+cut,y),cc.p(x+w-cut,y),cc.p(x+w,y+cut),
        cc.p(x+w,y+h-cut),cc.p(x+w-cut,y+h),cc.p(x+cut,y+h),
        cc.p(x,y+h-cut),cc.p(x,y+cut)},8,cc.c4f(0,0,0,0),1.5,cc.c4f(1,.816,0,1))
end

return M
