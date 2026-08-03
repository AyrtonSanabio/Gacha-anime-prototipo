local MailScene = class("MailScene", cc.load("mvc").ViewBase)

local ui = require("app.ui")
local Mailbox = require("app.logic.Mailbox")
local MailService = require("app.services.MailService")

local PAGE_SIZE = 6
local BUCKETS = {
    { id = "inbox", label = "CAIXA" },
    { id = "archived", label = "ARQUIVADOS" },
    { id = "trash", label = "LIXEIRA" },
}

local function panel(parent, x, y, width, height, color)
    local node = cc.LayerColor:create(color or cc.c4b(245, 242, 232, 244), width, height)
    node:setPosition(x, y)
    parent:addChild(node)
    ui.blackBorder(parent, x, y, width, height, 2)
    return node
end

local function formatDate(timestamp)
    return os.date("%d/%m/%Y %H:%M", tonumber(timestamp) or os.time())
end

local function attachmentText(attachment)
    local names = {
        coin = "moedas",
        diamond = "diamantes",
        energy = "stamina",
        food = "comida",
    }
    return string.format("%dx %s%s", attachment.amount,
        names[attachment.key] or attachment.key,
        attachment.claimed and " (resgatado)" or "")
end

local function hasPendingAttachments(message)
    for _, attachment in ipairs(message.attachments or {}) do
        if not attachment.claimed and attachment.amount > 0 then return true end
    end
    return false
end

function MailScene:onCreate()
    audio.playSound("sounds/sfx_transition.mp3")
    audio.playMusic(require("app.music").currentHubTrack(), true)

    local shared = require("app.shared_state")
    local W, H = display.width, display.height
    local cx = display.cx

    ui.background(self, "bg_mail.png")
    ui.dim(self, 150)
    ui.topBar(self, 90, "CORREIO")

    local body = cc.Node:create():addTo(self)
    local currentBucket = "inbox"
    local selectedId = nil
    local page = 1

    local function render()
        body:removeAllChildren()
        local all = MailService.messages(shared, currentBucket)
        local totalPages = math.max(1, math.ceil(#all / PAGE_SIZE))
        page = math.max(1, math.min(page, totalPages))

        local contentTop = display.top - 110
        local contentBottom = display.bottom + 34
        local contentH = contentTop - contentBottom
        local gap = 18
        local listW = math.floor(W * 0.42)
        local detailW = math.floor(W * 0.47)
        local totalW = listW + detailW + gap
        local startX = cx - totalW / 2
        local listX = startX
        local detailX = listX + listW + gap
        local panelTop = contentTop - 48
        local panelH = panelTop - contentBottom

        for index, bucket in ipairs(BUCKETS) do
            local tabW = 138
            local tabX = cx - (#BUCKETS * tabW + (#BUCKETS - 1) * 8) / 2
                + (index - 1) * (tabW + 8) + tabW / 2
            ui.actionButton(body, bucket.label, tabX, contentTop - 21, tabW, 38, function()
                currentBucket = bucket.id
                selectedId = nil
                page = 1
                render()
            end, {
                secondary = currentBucket ~= bucket.id,
                size = 11,
                tint = currentBucket == bucket.id and cc.c3b(255, 208, 55) or nil,
            })
        end

        panel(body, listX, contentBottom, listW, panelH)
        panel(body, detailX, contentBottom, detailW, panelH)

        local listTitle = currentBucket == "inbox" and ("Mensagens  |  " .. Mailbox.unreadCount(shared) .. " novas")
            or (currentBucket == "archived" and "Mensagens arquivadas" or "Mensagens excluidas")
        ui.label(body, listTitle, listX + 18, panelTop - 22, 14, ui.HIFI_BLACK, "left")

        local first = (page - 1) * PAGE_SIZE + 1
        local last = math.min(#all, first + PAGE_SIZE - 1)
        local rowsTop = panelTop - 50
        local rowH = math.min(64, (panelH - 92) / PAGE_SIZE)

        if #all == 0 then
            ui.label(body, "Nenhuma mensagem nesta pasta.", listX + listW / 2,
                contentBottom + panelH / 2, 14, cc.c3b(90, 92, 98))
        else
            for visibleIndex = first, last do
                local message = all[visibleIndex]
                local rowIndex = visibleIndex - first
                local rowY = rowsTop - rowIndex * rowH
                local selected = selectedId == message.id
                local unread = message.state == Mailbox.STATE.UNREAD
                local row = cc.LayerColor:create(
                    selected and cc.c4b(255, 214, 70, 255)
                        or (unread and cc.c4b(220, 235, 252, 255) or cc.c4b(236, 234, 226, 255)),
                    listW - 20, rowH - 5)
                row:setPosition(listX + 10, rowY - rowH + 4)
                body:addChild(row)
                ui.blackBorder(body, listX + 10, rowY - rowH + 4, listW - 20, rowH - 5, 1)

                local dotColor = unread and cc.c4f(45 / 255, 125 / 255, 220 / 255, 1)
                    or cc.c4f(0.55, 0.55, 0.55, 1)
                local dot = cc.DrawNode:create()
                dot:drawDot(cc.p(0, 0), unread and 5 or 3, dotColor)
                dot:setPosition(listX + 25, rowY - rowH / 2 + 1)
                body:addChild(dot, 2)

                ui.label(body, message.subject, listX + 40, rowY - 17, 13,
                    ui.HIFI_BLACK, "left", unread and "semibold" or nil)
                ui.label(body, message.sender .. "  -  " .. formatDate(message.date),
                    listX + 40, rowY - 37, 10, cc.c3b(80, 82, 88), "left")

                local hit = cc.MenuItemImage:create("hud/ui_button_small.png", "hud/ui_button_small.png")
                hit:setOpacity(0)
                ui.fitNode(hit, listW - 20, rowH - 5)
                hit:onClicked(function()
                    selectedId = message.id
                    MailService.open(shared, message.id)
                    render()
                end)
                cc.Menu:create(hit):move(listX + listW / 2, rowY - rowH / 2 + 1):addTo(body, 5)
            end
        end

        if totalPages > 1 then
            ui.actionButton(body, "<", listX + 34, contentBottom + 24, 48, 30, function()
                page = math.max(1, page - 1)
                selectedId = nil
                render()
            end, { secondary = true, size = 12, enabled = page > 1 })
            ui.label(body, string.format("Pagina %d/%d", page, totalPages),
                listX + listW / 2, contentBottom + 24, 11, ui.HIFI_BLACK)
            ui.actionButton(body, ">", listX + listW - 34, contentBottom + 24, 48, 30, function()
                page = math.min(totalPages, page + 1)
                selectedId = nil
                render()
            end, { secondary = true, size = 12, enabled = page < totalPages })
        end

        if currentBucket == "trash" and #all > 0 then
            ui.actionButton(body, "ESVAZIAR", listX + listW / 2, contentBottom + 24,
                130, 30, function()
                    MailService.emptyTrash(shared)
                    selectedId = nil
                    page = 1
                    render()
                end, { secondary = true, size = 10 })
        end

        local selected = selectedId and Mailbox.find(shared, selectedId) or nil
        if not selected then
            ui.label(body, "Selecione uma mensagem", detailX + detailW / 2,
                contentBottom + panelH / 2 + 12, 17, ui.HIFI_BLACK)
            ui.label(body, "O conteudo completo aparecera aqui.", detailX + detailW / 2,
                contentBottom + panelH / 2 - 16, 11, cc.c3b(100, 102, 108))
            return
        end

        ui.label(body, selected.subject, detailX + 22, panelTop - 28, 18,
            ui.HIFI_BLACK, "left", "semibold")
        ui.label(body, "De: " .. selected.sender, detailX + 22, panelTop - 56,
            11, cc.c3b(75, 78, 84), "left")
        ui.label(body, "Recebida: " .. formatDate(selected.date), detailX + 22, panelTop - 76,
            10, cc.c3b(105, 108, 114), "left")
        ui.label(body, "Expira: " .. formatDate(selected.expiresAt), detailX + detailW - 22,
            panelTop - 76, 10, cc.c3b(150, 70, 55), "right")

        local divider = cc.DrawNode:create()
        divider:drawLine(cc.p(detailX + 20, panelTop - 92),
            cc.p(detailX + detailW - 20, panelTop - 92), cc.c4f(0.1, 0.1, 0.1, 0.7))
        body:addChild(divider)

        local bodyLabel = ui.label(body, selected.body, detailX + 24, panelTop - 114,
            13, ui.HIFI_BLACK, "left")
        bodyLabel:setAnchorPoint(0, 1)
        bodyLabel:setDimensions(detailW - 48, 118)
        bodyLabel:setHorizontalAlignment(cc.TEXT_ALIGNMENT_LEFT)
        bodyLabel:setVerticalAlignment(cc.VERTICAL_TEXT_ALIGNMENT_TOP)

        local attachmentsY = contentBottom + 104
        if #(selected.attachments or {}) > 0 then
            ui.label(body, "ANEXOS", detailX + 24, attachmentsY + 48, 11,
                ui.HIFI_BLACK, "left", "semibold")
            local parts = {}
            for _, attachment in ipairs(selected.attachments) do
                parts[#parts + 1] = attachmentText(attachment)
            end
            ui.label(body, table.concat(parts, "  |  "), detailX + 24, attachmentsY + 26,
                11, cc.c3b(55, 90, 55), "left")
        end

        local buttonY = contentBottom + 38
        local buttonW = 116
        local buttonGap = 12
        local actions = {}
        if hasPendingAttachments(selected) then
            actions[#actions + 1] = { "RESGATAR", function()
                local ok = MailService.claim(shared, selected.id)
                if ok then audio.playSound("sounds/sfx_notify.mp3") end
                render()
            end }
        end
        if currentBucket == "inbox" then
            actions[#actions + 1] = { "ARQUIVAR", function()
                MailService.archive(shared, selected.id)
                selectedId = nil
                render()
            end }
            actions[#actions + 1] = { "LIXEIRA", function()
                MailService.trash(shared, selected.id)
                selectedId = nil
                render()
            end }
        elseif currentBucket == "archived" then
            actions[#actions + 1] = { "RESTAURAR", function()
                MailService.moveToInbox(shared, selected.id)
                selectedId = nil
                render()
            end }
            actions[#actions + 1] = { "LIXEIRA", function()
                MailService.trash(shared, selected.id)
                selectedId = nil
                render()
            end }
        else
            actions[#actions + 1] = { "RESTAURAR", function()
                MailService.restore(shared, selected.id)
                selectedId = nil
                render()
            end }
        end

        local actionTotal = #actions * buttonW + math.max(0, #actions - 1) * buttonGap
        local actionStart = detailX + detailW / 2 - actionTotal / 2 + buttonW / 2
        for index, action in ipairs(actions) do
            ui.actionButton(body, action[1], actionStart + (index - 1) * (buttonW + buttonGap),
                buttonY, buttonW, 34, action[2], { secondary = index > 1, size = 10 })
        end
    end

    render()
    ui.backButton(self, function() self:getApp():enterScene("MainScene") end)
end

return MailScene
