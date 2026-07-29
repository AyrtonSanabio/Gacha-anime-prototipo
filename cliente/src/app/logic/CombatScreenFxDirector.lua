local M = {}

function M.new(layer)
    local director = { layer = layer }

    function director:reset()
        if not self.layer then return end
        self.layer:stopAllActions()
        self.layer:setOpacity(0)
        self.layer:setVisible(false)
    end

    function director:play(marker)
        if not self.layer then return end
        marker = marker or {}
        local mode = marker.mode or "white_flash"
        local color = mode == "dim" and cc.c3b(0, 0, 0) or cc.c3b(255, 255, 255)
        self.layer:stopAllActions()
        self.layer:setColor(color)
        self.layer:setOpacity(0)
        self.layer:setVisible(true)
        self.layer:runAction(cc.Sequence:create(
            cc.FadeTo:create(tonumber(marker.inDuration or .025),
                tonumber(marker.opacity or 165)),
            cc.DelayTime:create(tonumber(marker.duration or .045)),
            cc.FadeOut:create(tonumber(marker.outDuration or .11)),
            cc.CallFunc:create(function() self.layer:setVisible(false) end)))
    end

    return director
end

return M
