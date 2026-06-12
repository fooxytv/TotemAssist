local addonName, ns = ...

-- ===========================================================================
-- WEAPON IMBUE REMINDER
-- ===========================================================================
-- A strip under the bars that appears ONLY when the main-hand weapon has no
-- imbue, and casts the spec-recommended imbue on click. Shaman imbues last
-- 30 minutes, so this is purely an out-of-combat "you forgot to imbue" nudge —
-- which conveniently avoids the secure-frame "can't show/hide in combat" rule
-- (we simply don't touch it during combat).
-- ===========================================================================

local container = ns.TimerBars.frame

local function Recommended()
    return ns.GetRecommendedImbue and ns.GetRecommendedImbue(ns.db.playstyle or ns.PLAYSTYLE.SOLO)
end

-- Secure button so the click applies the imbue (set up out of combat).
local btn = CreateFrame("Button", "TotemAssistImbue", container, "SecureActionButtonTemplate")
btn:SetPoint("TOPLEFT", container, "BOTTOMLEFT", 0, -4)
btn:SetPoint("TOPRIGHT", container, "BOTTOMRIGHT", 0, -4)
btn:SetHeight(20)
btn:SetAttribute("type", "spell")
btn:RegisterForClicks("LeftButtonUp")
btn:Hide()

local bg = btn:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints(btn)
bg:SetColorTexture(0.35, 0.08, 0.08, 0.65)

local icon = btn:CreateTexture(nil, "ARTWORK")
icon:SetSize(20, 20)
icon:SetPoint("LEFT", btn, "LEFT", 0, 0)
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
text:SetPoint("LEFT", icon, "RIGHT", 4, 0)
text:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
text:SetJustifyH("LEFT")

btn:SetScript("OnEnter", function(self)
    local rec = Recommended()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Weapon imbue missing", 1, 1, 1)
    GameTooltip:AddLine("Main hand has no imbue.", 0.7, 0.7, 0.7)
    if rec then
        if ns.db.coachMode then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(rec.note, 0.4, 0.8, 1, true)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-click: cast " .. rec.name, 0.6, 1, 0.6)
    end
    GameTooltip:Show()
end)
btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

local function Update()
    if InCombatLockdown() then return end  -- never touch a secure frame in combat
    if not ns.db.imbueReminder then btn:Hide(); return end

    local rec = Recommended()
    local hasMainHand = GetWeaponEnchantInfo()
    if rec and not hasMainHand then
        btn:SetAttribute("spell", rec.name)
        icon:SetTexture((GetSpellTexture and GetSpellTexture(rec.name)) or "Interface\\Icons\\INV_Misc_QuestionMark")
        text:SetText("|cffff6666No imbue|r — " .. rec.name)
        btn:Show()
    else
        btn:Hide()
    end
end

ns.Imbue = { Update = Update }

-- Events: re-check on inventory/enchant changes and out of combat.
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("UNIT_INVENTORY_CHANGED")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("SPELLS_CHANGED")
ev:SetScript("OnEvent", function(_, event, unit)
    local _, class = UnitClass("player")
    if class ~= "SHAMAN" then return end
    if event == "UNIT_INVENTORY_CHANGED" and unit and unit ~= "player" then return end
    Update()
end)

-- Light poll catches the 30-minute expiry while out of combat.
local driver = CreateFrame("Frame")
local acc = 0
driver:SetScript("OnUpdate", function(_, dt)
    acc = acc + dt
    if acc < 2 then return end
    acc = 0
    if not InCombatLockdown() then Update() end
end)
