local markerNames = {"Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull"}
local function message(s)
    print("|cffffcc55QuestTidy|r  " .. s)
end

-- Verified 2026-12-27. Both factions share each key and its source.
local itemSources = {}
local function addSource(alliance, horde, item, npc)
    local source = { item = item, npc = npc }
    itemSources[alliance], itemSources[horde] = source, source
end
-- https://www.wowhead.com/forever/quest=5216
addSource(5216, 5229, "Felstone Field Cauldron Key", "Cauldron Lord Bilemaw")
-- https://www.wowhead.com/forever/quest=5219
addSource(5219, 5231, "Dalson's Tears Cauldron Key", "Cauldron Lord Malvinious")
-- https://www.wowhead.com/forever/quest=5222
addSource(5222, 5233, "Writhing Haunt Cauldron Key", "Cauldron Lord Razarch")
-- https://www.wowhead.com/forever/quest=5225
addSource(5225, 5235, "Gahrron's Withering Cauldron Key", "Cauldron Lord Soulwrath")

local function parse(questID, text, kind, done)
    if done or type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return end
    if kind ~= "item" and kind ~= "monster" and kind ~= "talkto" and kind ~= "event" then return end
    local s = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
    s = s:match("^%s*(.-)%s*$"):gsub("^%d+%s*/%s*%d+%s*", "")
        :gsub("%s*:?%s*%d+%s*/%s*%d+$", ""):gsub("%.$", "")
    if kind == "item" then
        local source = itemSources[questID]
        if source and s == source.item then return source.npc end
        return
    end
    local name = s:match("^Speak with (.+)") or s:match("^Speak to (.+)") or s:match("^Talk to (.+)")
    if name then
        name = name:gsub(" at .*$", ""):gsub(" in .*$", ""):gsub(" near .*$", "")
    elseif kind ~= "event" then
        name = s:gsub(" spoken to$", ""):gsub(" spoken with$", ""):gsub(" slain$", "")
            :gsub(" killed$", ""):gsub(" defeated$", ""):gsub(" rescued$", ""):gsub(" freed$", "")
        name = name:gsub("^Slay ", ""):gsub("^Kill ", "")
    end
    if not name then return end
    name = name:match("^%s*(.-)%s*$")
    if #name > 0 and #name <= 80 and not name:find("[%c%[%]/;|:%d]") then return name end
end

local button, icon
local active, lastX, lastY
local function tooltip()
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText(active)
    GameTooltip:AddLine("Click to target and mark with " .. markerNames[QuestTidyTagDB.marker], 1, 1, 1)
    GameTooltip:AddLine("Right-click to change marker", .75, .75, .75)
    GameTooltip:Show()
end
local function hideTip()
    if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end
local function setIcon()
    icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. QuestTidyTagDB.marker)
end

local function postClick(_, key)
    if InCombatLockdown() or not active then return end
    if key == "RightButton" then
        QuestTidyTagDB.marker = QuestTidyTagDB.marker % 8 + 1
        setIcon()
        tooltip()
        return
    end
    local name = UnitName("target")
    if (issecretvalue and issecretvalue(name)) or name ~= active or UnitIsPlayer("target") then
        message("No nearby NPC named " .. active .. " found.")
        return
    end
    if UnitIsDeadOrGhost("target") then
        message(active .. " is dead.")
        return
    end
    if IsInRaid() and not (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then
        message("Target selected. Ask a raid leader or assistant to mark it.")
        return
    end
    if GetRaidTargetIndex("target") ~= QuestTidyTagDB.marker then
        SetRaidTarget("target", QuestTidyTagDB.marker)
    end
end

local function objectiveUnderCursor(questID, objective, line, x, y)
    if type(objective) ~= "number" or not line.Text or not line:IsVisible() then return end
    local scale = line:GetEffectiveScale()
    local left, bottom, width, height = line.Text:GetRect()
    if not left or y < bottom * scale or y >= (bottom + height) * scale
        or x < (left - 34) * scale or x > (left + width) * scale then
        return
    end
    local index = C_QuestLog.GetLogIndexForQuestID(questID)
    if not index or index <= 0 then return end
    local name = parse(questID, GetQuestLogLeaderBoard(objective, index, true))
    if name then
        local ratio = scale / UIParent:GetEffectiveScale()
        return name, (left - 23) * ratio, (bottom + height / 2) * ratio
    end
end

local function hovered()
    local tracker = QuestObjectiveTracker
    if not tracker or not tracker.usedBlocks or not tracker:IsVisible() then return end
    if not tracker:IsMouseOver(8, -8, -40, 8) then return end
    local x, y = GetCursorPosition()
    for _, blocks in pairs(tracker.usedBlocks) do
        for id, block in pairs(blocks) do
            if block:IsVisible() then
                for i, line in pairs(block.usedLines or {}) do
                    local name, buttonX, buttonY = objectiveUnderCursor(id, i, line, x, y)
                    if name then return name, buttonX, buttonY end
                end
            end
        end
    end
end

local function refresh()
    if InCombatLockdown() then return end
    local name, x, y = hovered()
    if not name then
        if active then
            button:Hide()
            active = nil
        end
        return
    end
    if name == active and x == lastX and y == lastY then return end
    active, lastX, lastY = name, x, y
    button:ClearAllPoints()
    button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
    button:SetAttribute("macrotext1", "/targetexact " .. name)
    button:Show()
    if GameTooltip:IsOwned(button) then tooltip() end
end

local driver = CreateFrame("Frame")
driver:RegisterEvent("PLAYER_LOGIN")
driver:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        if QuestTagButton or (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("QuestTag")) then
            return
        end
        if not RegisterStateDriver or not C_QuestLog or not C_QuestLog.GetLogIndexForQuestID
            or not GetQuestLogLeaderBoard or not GetRaidTargetIndex or not SetRaidTarget then
            return
        end
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    end
    if InCombatLockdown() then return end
    if button then
        refresh()
        return
    end

    if type(QuestTidyTagDB) ~= "table" then QuestTidyTagDB = {} end
    if not markerNames[QuestTidyTagDB.marker] then QuestTidyTagDB.marker = 8 end

    -- Keep the protected button independent of Blizzard's pooled tracker frames.
    local gate = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
    gate:SetAllPoints(UIParent)
    button = CreateFrame("Button", "QuestTidyTagButton", gate, "SecureActionButtonTemplate")
    button:Hide()
    button:SetSize(18, 16)
    button:SetFrameStrata("MEDIUM")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("type1", "macro")
    icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("CENTER")
    icon:SetSize(14, 14)
    button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    button:SetScript("OnEnter", tooltip)
    button:SetScript("OnLeave", hideTip)
    button:SetScript("OnHide", hideTip)
    button:SetScript("PostClick", postClick)
    setIcon()
    RegisterStateDriver(gate, "visibility", "[combat] hide; show")

    local elapsed = 0
    self:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed >= .05 then
            elapsed = 0
            refresh()
        end
    end)
    refresh()
end)
