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
