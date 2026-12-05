test("ui_theme_readability", function()
    local Theme = require("app.ui.Theme")
    local function luminance(rgb)
        local out = {}
        for i = 1, 3 do
            local c = rgb[i]/255
            out[i] = c <= .04045 and c/12.92 or ((c+.055)/1.055)^2.4
        end
        return .2126*out[1] + .7152*out[2] + .0722*out[3]
    end
    for _, opts in ipairs({ {}, {secondary=true}, {danger=true}, {enabled=false} }) do
        local style = Theme.button(opts)
        local a, b = luminance(style.fill), luminance(style.text)
        assert((math.max(a,b)+.05)/(math.min(a,b)+.05) >= 4.5)
        a = luminance(style.pressed)
        assert((math.max(a,b)+.05)/(math.min(a,b)+.05) >= 4.5)
        assert(style.height >= 44 and style.size >= 14 and style.padding >= 12)
    end
end)

test("action_button_enable_disable_without_window", function()
    -- Adaptador minimo da engine: verifica contrato de toque/estado, nao pixels.
    local oldCc, oldFonts = cc, package.loaded["app.fonts"]
    local oldButton = package.loaded["app.ui.ActionButton"]
    local function node()
        return {
            size = { width = 180, height = 44 },
            setContentSize = function(self, value) self.size = value end,
            getContentSize = function(self) return self.size end,
            addChild = function() end, setPosition = function() end,
            setScale = function() end, setColor = function(self, color) self.color = color end,
            setEnabled = function(self, value) self.enabled = value end,
            onClicked = function(self, callback) self.click = callback end,
            move = function(self) return self end,
            addTo = function(self) return self end,
            drawSolidRect = function() end, drawRect = function() end,
        }
    end
    cc = { Sprite = { create = node }, DrawNode = { create = node },
        MenuItemSprite = { create = node }, Menu = { create = node },
        size = function(w,h) return {width=w,height=h} end,
        p = function(x,y) return {x=x,y=y} end,
        c3b = function(r,g,b) return {r=r,g=g,b=b} end,
        c4f = function(r,g,b,a) return {r=r,g=g,b=b,a=a} end }
    package.loaded["app.fonts"] = { createBodyLabel = node }
    package.loaded["app.ui.ActionButton"] = nil
    local ok, err = pcall(function()
        local Widget = require("app.ui.ActionButton")
        local clicks, sounds = 0, 0
        local ui = { playClick = function() sounds = sounds + 1 end }
        local button, label, handle = Widget.create(ui, node(), "TESTE", 0, 0, 180, 44,
            function() clicks = clicks + 1 end, { enabled = false })
        button.click()
        assert(clicks == 0 and sounds == 0 and not button.enabled)
        handle.setEnabled(true)
        button.click()
        assert(clicks == 1 and sounds == 1 and button.enabled and label.color.r == 24)
        handle.setEnabled(false)
        button.click()
        assert(clicks == 1 and sounds == 1 and label.color.r == 63)
    end)
    cc = oldCc
    package.loaded["app.fonts"] = oldFonts
    package.loaded["app.ui.ActionButton"] = oldButton
    assert(ok, err)
end)
