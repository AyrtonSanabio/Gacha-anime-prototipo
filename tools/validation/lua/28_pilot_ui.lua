test("pilot_theme_preserves_visible_icon_scale_caps_and_legacy_fallback",function()
    local previous=cc
    local Config=require("app.ui.PilotThemeConfig")
    local enabled=Config.enabled
    local ok,err=pcall(function()
        local files=true
        local function node()
            local n={}
            function n:setColor(value)self.color=value end
            function n:setAnchorPoint(x,y)self.anchor={x,y}end
            function n:setPosition(x,y)self.position={x,y}end
            function n:setContentSize(size)self.size=size end
            function n:setScale(value)self.scale=value end
            return n
        end
        cc={FileUtils={getInstance=function()return {isFileExist=function(_,file)
                return files==true or (files=="pilots" and not file:find("generated_ui/",1,true))
            end}end},
            rect=function(x,y,w,h)return {x=x,y=y,width=w,height=h}end,
            size=function(w,h)return {width=w,height=h}end,c3b=function(...)return {...}end,
            Sprite={create=function(_,file,crop)local n=node();n.file=file;n.crop=crop;return n end},
            MenuItemSprite={create=function(_,normal,selected)return {normal=normal,selected=selected}end},
            Scale9Sprite={create=function(_,file,crop,caps)local n=node();n.file=file;n.crop=crop;n.caps=caps;return n end}}
        local Theme=require("app.ui.PilotTheme")
        assert(Theme.active() and Theme.background("old.png")==Config.background)
        local sprite,spec=Theme.sprite("op_coin.png")
        assert(sprite.file:find("generated_ui/resource_coin",1,true) and spec.nativeSize==112)
        assert(math.abs(Theme.legacyScale(spec)*math.max(spec.crop.width,spec.crop.height)-112)<.001)
        local button=Theme.menuItem("op_backpack.png")
        assert(button.normal.file:find("generated_ui/nav_backpack",1,true) and button.selected.color[1]==255)
        local nav,navSpec=Theme.sprite("op_crew.png")
        assert(nav and navSpec.nativeSize==128)
        assert(math.abs(Theme.legacyScale(navSpec)*math.max(navSpec.crop.width,navSpec.crop.height)-128)<.001)
        files="pilots"
        local pilotCoin=Theme.sprite("op_coin.png")
        assert(pilotCoin.crop.width==366,"sem o lote novo conserva o piloto")
        local pilotBackpack=Theme.menuItem("op_backpack.png")
        assert(pilotBackpack.normal.crop.width==349)
        files=true
        local parent={addChild=function(self,n,z)self.child=n;self.z=z end}
        local panel=Theme.panel(parent,5,8,220,410,4)
        assert(panel.size.width*panel.scale==220 and panel.size.height*panel.scale==410)
        assert(panel.caps.x+panel.caps.width<=panel.crop.width and parent.z==4)
        assert(Theme.panel(parent,0,0,30,20,0)==nil)
        files=false
        assert(not Theme.active() and Theme.background("old.png")=="old.png")
        assert(Theme.sprite("op_coin.png")==nil and Theme.menuItem("op_backpack.png")==nil)
        files=true;Config.enabled=false
        assert(not Theme.active() and Theme.panel(parent,0,0,220,410,1)==nil)
    end)
    Config.enabled=enabled;cc=previous
    assert(ok,err)
end)

test("generated_status_art_fits_badges_and_preserves_defense_and_fallback",function()
    local Presentation=require("app.logic.BattleStatusPresentation")
    assert(Presentation.artIdFor({key="burn"})=="STATUS_BURN")
    assert(Presentation.artIdFor({key="bluePressure"})=="STATUS_BLUEPRESSURE")
    assert(Presentation.artIdFor({key="buff",stat="defMagical"})=="STATUS_DEF_UP")
    assert(Presentation.iconFor({key="buff",stat="defMagical"})=="status_def_up.png")
    assert(Presentation.artIdFor({})==nil)
    local previous=cc
    local Config=require("app.ui.PilotThemeConfig");local enabled=Config.enabled
    local ok,err=pcall(function()
        local exists=true
        cc={FileUtils={getInstance=function()return{isFileExist=function()return exists end}end},
            rect=function(x,y,w,h)return{x=x,y=y,width=w,height=h}end,
            Sprite={create=function(_,file,crop)return{file=file,crop=crop,
                setScale=function(self,value)self.scale=value end}end}}
        local Art=require("app.ui.GeneratedArt")
        for _,id in ipairs({"STATUS_BURN","STATUS_BLUETAUNT","STATUS_CONTRACT"})do
            local sprite=assert(Art.fittedSprite(id,22,22))
            assert(sprite.crop.width*sprite.scale<=22.001 and sprite.crop.height*sprite.scale<=22.001)
        end
        assert(Art.fittedSprite("STATUS_NAO_CATALOGADO",22,22)==nil)
        exists=false;assert(Art.fittedSprite("STATUS_BURN",22,22)==nil)
        exists=true;Config.enabled=false;assert(Art.fittedSprite("STATUS_BURN",22,22)==nil)
    end)
    Config.enabled=enabled;cc=previous;assert(ok,err)
end)

test("item_frames_keep_grid_bounds_and_separate_art_from_numbers",function()
    local previous=cc
    local Config=require("app.ui.PilotThemeConfig");local enabled=Config.enabled
    local ok,err=pcall(function()
        local files=true
        local function node()
            return {setAnchorPoint=function()end,setPosition=function()end,
                setContentSize=function(self,s)self.size=s end,setScale=function(self,s)self.scale=s end}
        end
        cc={FileUtils={getInstance=function()return{isFileExist=function()return files end}end},
            Scale9Sprite={create=function()return node()end},
            rect=function(x,y,w,h)return{x=x,y=y,width=w,height=h}end,
            size=function(w,h)return{width=w,height=h}end}
        local Frame=require("app.ui.ItemCardFrame")
        local parent={addChild=function()end}
        for _,size in ipairs({{106,88,false},{142,122,true},{145,198,false}})do
            local frame=assert(Frame.create(parent,20,30,size[1],size[2],2,size[3]))
            assert(frame.bounds.width==size[1] and frame.bounds.height==size[2])
            assert(math.abs(frame.skin.size.width*frame.skin.scale-size[1])<.001)
            assert(frame.content.y>frame.badge.y+frame.badge.height/2)
            assert(frame.content.y+frame.content.height<=30+size[2])
            if size[3] then
                assert(frame.name.y+frame.name.height/2<frame.content.y)
            end
        end
        local label={getContentSize=function()return{width=100,height=12}end,
            setScale=function(self,s)self.scale=s end}
        Frame.fitLabel(label,25);assert(label.scale==.25,"contagem longa cabe sem invadir a arte")
        files=false;assert(Frame.create(parent,0,0,106,88,2)==nil)
        files=true;Config.enabled=false;assert(Frame.create(parent,0,0,106,88,2)==nil)
    end)
    Config.enabled=enabled;cc=previous;assert(ok,err)
end)

test("generated_buttons_keep_hitboxes_and_state_registration",function()
    local previous=cc
    local Config=require("app.ui.PilotThemeConfig");local enabled=Config.enabled
    local ok,err=pcall(function()
        local files=true
        local function node()
            local n={children={}}
            function n:setContentSize(s)self.size=s end
            function n:setAnchorPoint()end
            function n:setPosition()end
            function n:setScale(s)self.scale=s end
            function n:addChild(c)table.insert(self.children,c)end
            return n
        end
        cc={FileUtils={getInstance=function()return{isFileExist=function()return files end}end},
            Sprite={create=function()return node()end},
            Scale9Sprite={create=function(_,file,crop,caps)local n=node();n.file=file;n.crop=crop;n.caps=caps;return n end},
            rect=function(x,y,w,h)return{x=x,y=y,width=w,height=h}end,
            size=function(w,h)return{width=w,height=h}end}
        local Art=require("app.ui.GeneratedArt")
        for _,family in ipairs({"PRIMARY","SECONDARY","DANGER"})do
            local normal,pressed,disabled=Art.button(family,180,44)
            assert(normal and pressed and disabled)
            for _,face in ipairs({normal,pressed,disabled})do
                assert(face.size.width==180 and face.size.height==44,"hitbox nao herda o tamanho do master")
                local skin=face.children[1]
                assert(math.abs(skin.size.width*skin.scale-180)<.001 and math.abs(skin.size.height*skin.scale-44)<.001)
                assert(skin.crop.x==normal.children[1].crop.x and skin.crop.width==normal.children[1].crop.width)
            end
        end
        assert(Art.button("TAB",180,44)==nil,"familia retida nao substitui os controles atuais")
        files=false;assert(Art.button("PRIMARY",180,44)==nil)
        files=true;Config.enabled=false;assert(Art.button("PRIMARY",180,44)==nil)
    end)
    Config.enabled=enabled;cc=previous;assert(ok,err)
end)
