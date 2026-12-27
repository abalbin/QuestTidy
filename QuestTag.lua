local markerNames = {"Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull"}
local function message(s)
    print("|cffffcc55QuestTidy|r  " .. s)
end

local _, namespace = ...
local selections = {}

local function safeName(name)
    return type(name) == "string" and #name > 0 and #name <= 80
        and not name:find("[%c%[%]/;|:%d]")
end

local function parse(questID, assignment, text, kind, done)
    if done or type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return end
    if type(kind) ~= "string" then return end
    local s = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
    s = s:match("^%s*(.-)%s*$"):gsub("^%d+%s*/%s*%d+%s*", "")
        :gsub("%s*:?%s*%d+%s*/%s*%d+$", ""):gsub("%.$", "")
    if s == "" then return end
    local key = questID .. ":" .. kind .. ":" .. s
    local overrides = QuestTidyTagDB.overrides
    if assignment then
        overrides[key] = assignment ~= "clear" and assignment or nil
        message(assignment == "clear" and "Custom target cleared." or "Custom target: " .. assignment)
        return true
    end
    if safeName(overrides[key]) then return overrides[key] end
    local targets = namespace.QuestTargets[questID]
    local sources = targets and targets[(kind == "item" and "item:" or "npc:") .. s]
    if sources then
        local name = sources[selections[sources] or 1]
        if safeName(name) then return name, sources end
    end
    if kind ~= "monster" and kind ~= "talkto" and kind ~= "event" then return end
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
    if safeName(name) then return name end
end

local button, icon
local active, choices, lastX, lastY
local function tooltip()
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText(active)
    if choices then
        GameTooltip:AddLine("Classic quest data", .75, .75, .75)
        if #choices > 1 then
            GameTooltip:AddLine(("NPC %d of %d  •  Shift-right-click for next"):format(
                selections[choices] or 1, #choices), 1, .82, 0)
        end
    end
    GameTooltip:AddLine("Click to target. Click again to mark with " .. markerNames[QuestTidyTagDB.marker], 1, 1, 1)
    GameTooltip:AddLine("Right-click to change marker", .75, .75, .75)
    GameTooltip:Show()
end
local function hideTip()
    if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
end
local function setIcon()
    icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. QuestTidyTagDB.marker)
end

local function selectTarget(name)
    active = name
    button:SetAttribute("macrotext1", "/targetexact " .. name)
end

-- Forever restricts SetRaidTarget. Let a separate hardware click run Blizzard's
-- marker command only after the current target has been independently checked.
local function preClick(_, key)
    if key ~= "LeftButton" or InCombatLockdown() or not active then return end
    local name = UnitName("target")
    if (issecretvalue and issecretvalue(name)) or name ~= active or UnitIsPlayer("target")
        or UnitIsDeadOrGhost("target") then return end
    if IsInRaid() and not (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then return end
    button:SetAttribute("macrotext1", "/tm [@target,exists,nodead] !" .. QuestTidyTagDB.marker)
end

local function postClick(_, key)
    if InCombatLockdown() or not active then return end
    if key == "RightButton" then
        if choices and #choices > 1 and IsShiftKeyDown() then
            local nextIndex = (selections[choices] or 1) % #choices + 1
            if safeName(choices[nextIndex]) then
                selections[choices] = nextIndex
                selectTarget(choices[nextIndex])
                tooltip()
            end
            return
        end
        QuestTidyTagDB.marker = QuestTidyTagDB.marker % 8 + 1
        setIcon()
        tooltip()
        return
    end
    -- Never leave a marker action armed between clicks.
    selectTarget(active)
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
end

local function objectiveUnderCursor(questID, objective, line, x, y, assignment)
    if type(objective) ~= "number" or not line.Text or not line:IsVisible() then return end
    local scale = line:GetEffectiveScale()
    local left, bottom, width, height = line.Text:GetRect()
    if not left or y < bottom * scale or y >= (bottom + height) * scale
        or x < (left - 34) * scale or x > (left + width) * scale then
        return
    end
    local index = C_QuestLog.GetLogIndexForQuestID(questID)
    if not index or index <= 0 then return end
    local name, sources = parse(questID, assignment, GetQuestLogLeaderBoard(objective, index, true))
    if name then
        local ratio = scale / UIParent:GetEffectiveScale()
        return name, (left - 23) * ratio, (bottom + height / 2) * ratio, sources
    end
end

local function hovered(assignment)
    local tracker = QuestObjectiveTracker
    if not tracker or not tracker.usedBlocks or not tracker:IsVisible() then return end
    if not tracker:IsMouseOver(8, -8, -40, 8) then return end
    local x, y = GetCursorPosition()
    for _, blocks in pairs(tracker.usedBlocks) do
        for id, block in pairs(blocks) do
            if block:IsVisible() then
                for i, line in pairs(block.usedLines or {}) do
                    local name, buttonX, buttonY, sources = objectiveUnderCursor(id, i, line, x, y, assignment)
                    if name then return name, buttonX, buttonY, sources end
                end
            end
        end
    end
end

local function refresh()
    if InCombatLockdown() then return end
    local name, x, y, sources = hovered()
    if not name then
        if active then
            button:Hide()
            active, choices = nil, nil
        end
        return
    end
    if name == active and choices == sources and x == lastX and y == lastY then return end
    choices, lastX, lastY = sources, x, y
    button:ClearAllPoints()
    button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
    selectTarget(name)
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
            or not GetQuestLogLeaderBoard then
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

    if type(QuestTidyTagDB.overrides) ~= "table" then QuestTidyTagDB.overrides = {} end
    local function handleTag(input)
        if InCombatLockdown() then return message("Leave combat first.") end
        local name = input:match("^%s*(.-)%s*$")
        if not safeName(name) then
            return message("Hover an unfinished tracker line and enter /qtag NPC Name or /qtag clear.")
        end
        if not hovered(name) then return message("Hover an unfinished tracker objective first.") end
        refresh()
    end

    namespace.RegisterCommand("QUESTTIDYTAG", handleTag, "/qtag")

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
    button:SetScript("PreClick", preClick)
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
