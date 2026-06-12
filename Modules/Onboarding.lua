local addonName, ns = ...

-- ===========================================================================
-- FIRST-RUN ONBOARDING  (the newcomer's front door — coaching pillar)
-- ===========================================================================
-- A two-step wizard driven by ns.presetCategories: pick what you're doing
-- (Leveling / Dungeon / Raid / PvP), then the spec where it branches. We set
-- the chosen loadout and point at the header lip. Reopen via /ta welcome.
-- ===========================================================================

local panel, buttonPool

local function HideButtons()
    for _, b in ipairs(buttonPool) do b:Hide() end
end

local function GetButton(i, parent)
    if not buttonPool[i] then
        local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        b:SetSize(240, 26)
        buttonPool[i] = b
    end
    return buttonPool[i]
end

local Render  -- forward declaration

local function Choose(key)
    if ns.Casting then ns.Casting.ApplyPreset(key) end
    ns.db.seenOnboarding = true
    panel:Hide()
end

-- categoryName == nil -> top level (categories); otherwise that category's specs
Render = function(categoryName)
    HideButtons()
    local entries = {}

    if not categoryName then
        panel.desc:SetText("New to Shaman totems? Pick what you're doing and I'll set up a starter loadout. Click a timer bar to drop the suggested totem.")
        for _, cat in ipairs(ns.presetCategories) do
            if #cat.keys == 1 then
                local key = cat.keys[1]
                entries[#entries + 1] = { label = cat.name, func = function() Choose(key) end }
            else
                entries[#entries + 1] = { label = cat.name .. "  >", func = function() Render(cat.name) end }
            end
        end
    else
        local cat
        for _, c in ipairs(ns.presetCategories) do if c.name == categoryName then cat = c end end
        panel.desc:SetText(categoryName .. " — which spec are you playing?")
        for _, key in ipairs(cat.keys) do
            local p = ns.presets[key]
            entries[#entries + 1] = { label = p.name, func = function() Choose(key) end }
        end
        entries[#entries + 1] = { label = "<  Back", func = function() Render(nil) end }
    end

    local prev
    for i, e in ipairs(entries) do
        local b = GetButton(i, panel)
        b:SetText(e.label)
        b:SetScript("OnClick", e.func)
        b:ClearAllPoints()
        if prev then
            b:SetPoint("TOP", prev, "BOTTOM", 0, -8)
        else
            b:SetPoint("TOP", panel.desc, "BOTTOM", 0, -16)
        end
        b:Show()
        prev = b
    end
end

local function BuildPanel()
    buttonPool = {}
    panel = CreateFrame("Frame", "TotemAssistOnboarding", UIParent, "BackdropTemplate")
    panel:SetSize(380, 320)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() ns.db.seenOnboarding = true; panel:Hide() end)

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", panel, "TOP", 0, -18)
    title:SetText("Welcome to TotemAssist")

    panel.desc = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    panel.desc:SetPoint("TOP", title, "BOTTOM", 0, -10)
    panel.desc:SetWidth(340)
    panel.desc:SetJustifyH("CENTER")

    local tip = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    tip:SetPoint("BOTTOM", panel, "BOTTOM", 0, 16)
    tip:SetWidth(340)
    tip:SetJustifyH("CENTER")
    tip:SetText("Tip: hover the bars to reveal the |cffffffffTotemAssist|r tab, then right-click it for loadouts, display modes and settings.")
end

local function Show()
    if not panel then BuildPanel() end
    Render(nil)
    panel:Show()
end

ns.Onboarding = { Show = Show }

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self)
    local _, class = UnitClass("player")
    if class ~= "SHAMAN" then return end
    if not self.done then
        self.done = true
        if not ns.db.seenOnboarding then
            ns.db.seenOnboarding = true  -- mark up-front so declining doesn't nag next login
            Show()
        end
    end
end)
