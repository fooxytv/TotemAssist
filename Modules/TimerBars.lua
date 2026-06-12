local addonName, ns = ...
local S = ns.SCHOOL

-- ===========================================================================
-- TIMER BARS  (the visible core — Vanilla has no native totem bar)
-- ===========================================================================
-- One element per slot (Fire, Earth, Water, Air), each a secure button so a
-- left-click casts the slot's assigned totem. Remaining time is read LIVE from
-- GetTotemInfo(), so timers are correct regardless of the static catalog.
--
-- Layout is data-driven (ns.db.display.layout): the SAME secure buttons are
-- re-skinned for "bars" / "icons" / "text" rather than recreated, so we never
-- touch secure frames in combat. Relayout() is combat-gated + deferred.
-- ===========================================================================

local CFG = {
    width      = 200,  -- bar width (bars / text layouts)
    height     = 22,   -- bar height (bars layout)
    iconSquare = 34,   -- icon size (icons layout)
    textHeight = 16,   -- row height (text layout)
    spacing    = 4,
    warn       = 6,    -- seconds remaining at which the expiry warning fires
    throttle   = 0.1,  -- countdown refresh interval (seconds)
}

-- Display order == slot index (Fire=1, Earth=2, Water=3, Air=4).
local SLOTS = { S.FIRE, S.EARTH, S.WATER, S.AIR }

local pendingRelayout = false

local function HexToRGB(hex)
    return tonumber(hex:sub(1, 2), 16) / 255,
           tonumber(hex:sub(3, 4), 16) / 255,
           tonumber(hex:sub(5, 6), 16) / 255
end

local function FormatTime(t)
    if t >= 60 then
        return ("%d:%02d"):format(math.floor(t / 60), math.floor(t % 60))
    end
    return ("%.0f"):format(t)
end

-- ---------------------------------------------------------------------------
-- Tooltip (coaching surface)
-- ---------------------------------------------------------------------------
local function ShowBarTooltip(bar)
    local _, name = GetTotemInfo(bar.slot)
    GameTooltip:SetOwner(bar, "ANCHOR_RIGHT")

    local hasTotem = name and name ~= ""

    -- Title in white (game-tooltip style) + grey subtitle.
    if hasTotem then
        GameTooltip:AddLine(name, 1, 1, 1)
        GameTooltip:AddLine(ns.SCHOOL_NAME[bar.slot] .. " totem", 0.7, 0.7, 0.7)
    else
        GameTooltip:AddLine(ns.SCHOOL_NAME[bar.slot] .. " slot", 1, 1, 1)
        GameTooltip:AddLine("Empty", 0.7, 0.7, 0.7)
    end

    -- Coaching (blue), separated by a blank line.
    if ns.db.coachMode then
        local t = hasTotem and ns.totemsByName[name]
        local coach = t and ns.GetCoach(t.key)
        if coach then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(coach, 0.4, 0.8, 1, true)
        end
    end

    -- Action hints, grouped tightly with one blank line above.
    GameTooltip:AddLine(" ")
    if bar.assignedName then
        GameTooltip:AddLine("Left-click: cast " .. bar.assignedName, 0.6, 1, 0.6)
    end
    GameTooltip:AddLine("Right-click: choose totem", 0.6, 1, 0.6)
    if not ns.db.bars.locked then
        GameTooltip:AddLine("Drag to move  (/ta lock when done)", 1, 0.82, 0)
    end
    GameTooltip:Show()
end

-- ---------------------------------------------------------------------------
-- Frame
-- ---------------------------------------------------------------------------
local container = CreateFrame("Frame", "TotemAssistBars", UIParent)
container:SetMovable(true)
container:Hide()
container.barList = {}

local function SavePosition()
    local point, _, relPoint, x, y = container:GetPoint()
    local b = ns.db.bars
    b.point, b.relPoint, b.x, b.y = point, relPoint, x, y
end
ns._SaveBarsPosition = SavePosition  -- shared with the header lip

-- ---------------------------------------------------------------------------
-- Bar construction (regions only; geometry is set later by Relayout)
-- ---------------------------------------------------------------------------
local function CreateBar(parent, index)
    local bar = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    bar.slot = SLOTS[index]
    bar:SetAttribute("type", "spell")
    bar:SetAttribute("type2", "")  -- right-click: no secure action (drives the slot picker)
    bar:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    bar.icon = bar:CreateTexture(nil, "ARTWORK")
    bar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local sb = CreateFrame("StatusBar", nil, bar)
    sb:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    sb:SetMinMaxValues(0, 1)
    sb:SetValue(0)
    bar.sb = sb

    bar.bg = sb:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints(sb)
    bar.bg:SetColorTexture(0, 0, 0, 0.55)

    -- Text lives on a host frame drawn ABOVE the status bar so it stays
    -- readable in every layout (and visible when the bar/icon is hidden).
    local host = CreateFrame("Frame", nil, bar)
    host:SetAllPoints(bar)
    host:SetFrameLevel(sb:GetFrameLevel() + 5)
    bar.host = host

    bar.name = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.time = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnEnter", ShowBarTooltip)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bar:SetScript("OnDragStart", function(self)
        if not ns.db.bars.locked then self:GetParent():StartMoving() end
    end)
    bar:SetScript("OnDragStop", function(self)
        self:GetParent():StopMovingOrSizing()
        SavePosition()
    end)
    -- Right-click opens the per-slot totem picker (hook, so the secure
    -- left-click cast handler is preserved).
    bar:HookScript("OnClick", function(self, button)
        if button == "RightButton" and ns.OpenSlotMenu then ns.OpenSlotMenu(self.slot) end
    end)

    return bar
end

-- ---------------------------------------------------------------------------
-- Per-bar content refresh (event-driven)
-- ---------------------------------------------------------------------------
local function RefreshBar(bar)
    local have, name, startTime, duration, icon = GetTotemInfo(bar.slot)
    if have and duration and duration > 0 then
        bar.active    = true
        bar.startTime = startTime
        bar.duration  = duration
        bar.icon:SetTexture(icon)
        bar.icon:SetDesaturated(false)
        bar.name:SetText(name)
        bar.time:SetTextColor(1, 1, 1)
        local r, g, b = HexToRGB(ns.SCHOOL_COLOR[bar.slot])
        bar.sb:SetStatusBarColor(r, g, b)
        if bar.lastStart ~= startTime then  -- new instance: re-arm warning
            bar.warned, bar.lastStart = false, startTime
        end
    else
        bar.active = false
        bar.time:SetText("")
        bar.sb:SetValue(0)
        bar.sb:SetStatusBarColor(0.3, 0.3, 0.3)
        -- Inactive slot: preview the assigned totem's icon if we can get one,
        -- otherwise a faint school-coloured square (never an invisible/“?” slot).
        bar.icon:SetDesaturated(true)
        local r, g, b = HexToRGB(ns.SCHOOL_COLOR[bar.slot])
        local assigned = bar.assignedKey and ns.GetTotem(bar.assignedKey)
        local tex = assigned and GetSpellTexture and GetSpellTexture(assigned.name)
        if tex then
            bar.icon:SetTexture(tex)
            bar.name:SetText("|cff888888" .. assigned.name .. "|r")
        else
            bar.icon:SetColorTexture(r, g, b, 0.22)
            bar.name:SetText("|cff888888" .. (assigned and assigned.name or (ns.SCHOOL_NAME[bar.slot] .. " (empty)")) .. "|r")
        end
    end
end

local function RefreshAll()
    for _, bar in ipairs(container.barList) do RefreshBar(bar) end
end

-- ---------------------------------------------------------------------------
-- Layout engine — re-skins the buttons per ns.db.display.layout
-- ---------------------------------------------------------------------------
local function Relayout()
    if not container.built then return end
    if InCombatLockdown() then pendingRelayout = true; return end  -- can't move secure frames in combat

    local d = ns.db.display
    container:SetScale(d.scale or 1)

    local list, n = container.barList, #container.barList
    local layout = d.layout or "bars"

    if layout == "icons" then
        local sq = CFG.iconSquare
        container:SetSize((sq + CFG.spacing) * n - CFG.spacing, sq)
        for i, bar in ipairs(list) do
            bar:ClearAllPoints(); bar:SetSize(sq, sq)
            bar:SetPoint("LEFT", container, "LEFT", (i - 1) * (sq + CFG.spacing), 0)
            bar.icon:Show(); bar.icon:ClearAllPoints(); bar.icon:SetAllPoints(bar)
            bar.bg:Hide()
            bar.sb:Show(); bar.sb:ClearAllPoints()
            bar.sb:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, 1)
            bar.sb:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -1, 1)
            bar.sb:SetHeight(3)
            bar.name:Hide()
            bar.time:Show(); bar.time:ClearAllPoints(); bar.time:SetPoint("CENTER", bar, "CENTER", 0, 0)
            bar.time:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
        end

    elseif layout == "text" then
        local th = CFG.textHeight
        container:SetSize(CFG.width, (th + 2) * n - 2)
        for i, bar in ipairs(list) do
            bar:ClearAllPoints(); bar:SetSize(CFG.width, th)
            bar:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -(i - 1) * (th + 2))
            bar.icon:Hide(); bar.sb:Hide()
            bar.name:Show(); bar.name:ClearAllPoints(); bar.name:SetPoint("LEFT", bar, "LEFT", 2, 0)
            bar.name:SetJustifyH("LEFT")
            bar.time:Show(); bar.time:ClearAllPoints(); bar.time:SetPoint("RIGHT", bar, "RIGHT", -2, 0)
            bar.time:SetFont(STANDARD_TEXT_FONT, 12, "")
        end

    else -- "bars"
        container:SetSize(CFG.width, (CFG.height + CFG.spacing) * n - CFG.spacing)
        for i, bar in ipairs(list) do
            bar:ClearAllPoints(); bar:SetSize(CFG.width, CFG.height)
            bar:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -(i - 1) * (CFG.height + CFG.spacing))
            bar.icon:Show(); bar.icon:ClearAllPoints()
            bar.icon:SetSize(CFG.height, CFG.height); bar.icon:SetPoint("LEFT", bar, "LEFT", 0, 0)
            bar.bg:Show()
            bar.sb:Show(); bar.sb:ClearAllPoints()
            bar.sb:SetPoint("LEFT", bar.icon, "RIGHT", 2, 0)
            bar.sb:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
            bar.sb:SetHeight(CFG.height)
            bar.name:Show(); bar.name:ClearAllPoints(); bar.name:SetPoint("LEFT", bar.icon, "RIGHT", 6, 0)
            bar.name:SetJustifyH("LEFT")
            bar.time:Show(); bar.time:ClearAllPoints(); bar.time:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
            bar.time:SetFont(STANDARD_TEXT_FONT, 11, "")
        end
    end

    RefreshAll()
end

-- ---------------------------------------------------------------------------
-- Countdown + expiry warning
-- ---------------------------------------------------------------------------
local function PlayWarn()
    if SOUNDKIT and SOUNDKIT.RAID_WARNING then
        PlaySound(SOUNDKIT.RAID_WARNING, "Master")
    end
end

local accum = 0
container:SetScript("OnUpdate", function(self, e)
    accum = accum + e
    if accum < CFG.throttle then return end
    accum = 0
    for _, bar in ipairs(self.barList) do
        if bar.active then
            local remain = (bar.startTime + bar.duration) - GetTime()
            if remain < 0 then remain = 0 end
            bar.time:SetText(FormatTime(remain))
            bar.sb:SetValue(remain / bar.duration)
            if remain <= CFG.warn and remain > 0 then
                bar.sb:SetStatusBarColor(1, 0.2, 0.2)
                bar.time:SetTextColor(1, 0.3, 0.3)
                if not bar.warned then
                    bar.warned = true
                    PlayWarn()
                end
            end
        end
    end
end)

local function ApplyPosition()
    local b = ns.db.bars
    container:ClearAllPoints()
    container:SetPoint(b.point or "CENTER", UIParent, b.relPoint or b.point or "CENTER", b.x or 0, b.y or 0)
end

local function Build()
    if container.built then return end
    for i = 1, #SLOTS do
        container.barList[i] = CreateBar(container, i)
    end
    container.built = true
    ApplyPosition()
    Relayout()
end

-- Public API
ns.TimerBars = {
    frame   = container,
    Toggle  = function() if container:IsShown() then container:Hide() else container:Show() end end,
    Show    = function() container:Show() end,
    Hide    = function() container:Hide() end,
    Refresh = RefreshAll,
    Relayout = Relayout,
    ToggleLock = function()
        ns.db.bars.locked = not ns.db.bars.locked
        ns:Print("Bars " .. (ns.db.bars.locked and "|cff33ff99locked|r" or "|cffffff00unlocked|r — drag to move"))
    end,
}

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_TOTEM_UPDATE")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event)
    local _, class = UnitClass("player")
    if class ~= "SHAMAN" then return end
    if event == "PLAYER_LOGIN" then
        Build()
        container:Show()
    elseif event == "PLAYER_ENTERING_WORLD" then
        if container.built then RefreshAll() end
    elseif event == "PLAYER_TOTEM_UPDATE" then
        if container.built then RefreshAll() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingRelayout then pendingRelayout = false; Relayout() end
    end
end)
