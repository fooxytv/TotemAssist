local addonName, ns = ...

-- ===========================================================================
-- HEADER LIP + RIGHT-CLICK MENU
-- ===========================================================================
-- A thin "lip" tab above the bars. It shows whenever the frame is unlocked, or
-- while the mouse is over the frame. Right-click it for the menu: loadouts,
-- display options (layout + scale), coaching toggle, lock, macro, onboarding.
-- ===========================================================================

local container = ns.TimerBars.frame

local header = CreateFrame("Button", "TotemAssistHeader", container)
header:SetHeight(15)
header:SetPoint("BOTTOMLEFT", container, "TOPLEFT", 0, 1)
header:SetPoint("BOTTOMRIGHT", container, "TOPRIGHT", 0, 1)
header:RegisterForClicks("LeftButtonUp", "RightButtonUp")
header:RegisterForDrag("LeftButton")
-- Always visible (as a child of the bar frame it hides automatically when the
-- bars are hidden). No mouse-out auto-hide.
header:Show()

local hbg = header:CreateTexture(nil, "BACKGROUND")
hbg:SetAllPoints(header)
hbg:SetColorTexture(0.05, 0.05, 0.08, 0.85)

local hlabel = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hlabel:SetPoint("CENTER", header, "CENTER", 0, 0)
hlabel:SetText("TotemAssist")

-- ---------------------------------------------------------------------------
-- Dropdown menu
-- ---------------------------------------------------------------------------
local menuFrame = CreateFrame("Frame", "TotemAssistMenuFrame", UIParent, "UIDropDownMenuTemplate")

local SCALES = { 0.8, 1.0, 1.2, 1.5 }

-- Per-slot totem picker (right-click a bar) ---------------------------------
local slotMenuSlot
local slotMenu = CreateFrame("Frame", "TotemAssistSlotMenu", UIParent, "UIDropDownMenuTemplate")
local function InitSlotMenu(_, level)
    if not level then return end
    local slot = slotMenuSlot
    if not slot then return end
    local info = UIDropDownMenu_CreateInfo()
    info.text, info.isTitle, info.notCheckable = ns.SCHOOL_NAME[slot] .. " totem", true, true
    UIDropDownMenu_AddButton(info, level)
    for _, t in ipairs(ns.totemsBySchool[slot] or {}) do
        local known = (not ns.IsTotemKnown) or ns.IsTotemKnown(t.key)
        info = UIDropDownMenu_CreateInfo()
        info.text = t.name .. (known and "" or "  |cff777777(not learned)|r")
        info.disabled = not known
        info.checked = (ns.db.current and ns.db.current[slot] == t.key)
        info.func = function() ns.Casting.SetSlot(slot, t.key); CloseDropDownMenus() end
        UIDropDownMenu_AddButton(info, level)
    end
    info = UIDropDownMenu_CreateInfo()
    info.text, info.notCheckable = "Clear slot", true
    info.func = function() ns.Casting.SetSlot(slot, nil); CloseDropDownMenus() end
    UIDropDownMenu_AddButton(info, level)
end
UIDropDownMenu_Initialize(slotMenu, InitSlotMenu, "MENU")

function ns.OpenSlotMenu(slot)
    slotMenuSlot = slot
    ToggleDropDownMenu(1, nil, slotMenu, "cursor", 0, 0, nil, nil, 1.5)
end

-- Save-loadout popup --------------------------------------------------------
StaticPopupDialogs["TOTEMASSIST_SAVE"] = {
    text = "Save current totems as a loadout named:",
    button1 = SAVE or "Save",
    button2 = CANCEL or "Cancel",
    hasEditBox = true,
    maxLetters = 32,
    OnAccept = function(self)
        local name = self.editBox and self.editBox:GetText()
        if name and name ~= "" then ns.Casting.SaveLoadout(name) end
    end,
    EditBoxOnEnterPressed = function(self)
        local p = self:GetParent()
        local name = p.editBox:GetText()
        if name and name ~= "" then ns.Casting.SaveLoadout(name) end
        p:Hide()
    end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

local function InitMenu(self, level)
    if not level then return end
    local info

    if level == 1 then
        info = UIDropDownMenu_CreateInfo()
        info.text, info.isTitle, info.notCheckable = "TotemAssist", true, true
        UIDropDownMenu_AddButton(info, level)

        -- Loadouts (single-preset categories inline; multi-preset categories as submenus)
        info = UIDropDownMenu_CreateInfo()
        info.text, info.isTitle, info.notCheckable = "Loadouts", true, true
        UIDropDownMenu_AddButton(info, level)
        for _, cat in ipairs(ns.presetCategories) do
            info = UIDropDownMenu_CreateInfo()
            if #cat.keys == 1 then
                local key = cat.keys[1]
                info.text = cat.name
                info.checked = (ns.db.activePreset == key)
                info.func = function() ns.Casting.ApplyPreset(key); CloseDropDownMenus() end
            else
                info.text, info.notCheckable, info.hasArrow, info.value = cat.name, true, true, "cat:" .. cat.name
            end
            UIDropDownMenu_AddButton(info, level)
        end

        -- Custom loadouts
        info = UIDropDownMenu_CreateInfo()
        info.text, info.notCheckable, info.hasArrow, info.value = "My loadouts", true, true, "profiles"
        UIDropDownMenu_AddButton(info, level)

        info = UIDropDownMenu_CreateInfo()
        info.text, info.notCheckable = "Save current as...", true
        info.func = function() StaticPopup_Show("TOTEMASSIST_SAVE"); CloseDropDownMenus() end
        UIDropDownMenu_AddButton(info, level)

        -- Display submenu
        info = UIDropDownMenu_CreateInfo()
        info.text, info.notCheckable, info.hasArrow, info.value = "Display", true, true, "display"
        UIDropDownMenu_AddButton(info, level)

        -- Settings
        info = UIDropDownMenu_CreateInfo()
        info.text = "Coaching tips"
        info.checked = ns.db.coachMode
        info.keepShownOnClick = true
        info.func = function() ns.db.coachMode = not ns.db.coachMode end
        UIDropDownMenu_AddButton(info, level)

        info = UIDropDownMenu_CreateInfo()
        info.text = "Weapon imbue reminder"
        info.checked = ns.db.imbueReminder
        info.keepShownOnClick = true
        info.func = function() ns.db.imbueReminder = not ns.db.imbueReminder; if ns.Imbue then ns.Imbue.Update() end end
        UIDropDownMenu_AddButton(info, level)

        info = UIDropDownMenu_CreateInfo()
        info.text = "Lock bars"
        info.checked = ns.db.bars.locked
        info.keepShownOnClick = true
        info.func = function() ns.TimerBars:ToggleLock() end
        UIDropDownMenu_AddButton(info, level)

        info = UIDropDownMenu_CreateInfo()
        info.text, info.notCheckable = "Build set macro", true
        info.func = function() ns.Casting.SaveMacro(); CloseDropDownMenus() end
        UIDropDownMenu_AddButton(info, level)

        info = UIDropDownMenu_CreateInfo()
        info.text, info.notCheckable = "Welcome / setup guide", true
        info.func = function() if ns.Onboarding then ns.Onboarding.Show() end; CloseDropDownMenus() end
        UIDropDownMenu_AddButton(info, level)

        info = UIDropDownMenu_CreateInfo()
        info.text, info.notCheckable = "Hide bars", true
        info.func = function() ns.TimerBars:Hide(); CloseDropDownMenus() end
        UIDropDownMenu_AddButton(info, level)

    elseif level == 2 and UIDROPDOWNMENU_MENU_VALUE == "display" then
        info = UIDropDownMenu_CreateInfo()
        info.text, info.isTitle, info.notCheckable = "Layout", true, true
        UIDropDownMenu_AddButton(info, level)

        local layouts = { { "bars", "Bars (vertical)" }, { "icons", "Icons (timer on icon)" }, { "text", "Text only" } }
        for _, l in ipairs(layouts) do
            info = UIDropDownMenu_CreateInfo()
            info.text = l[2]
            info.checked = (ns.db.display.layout == l[1])
            info.func = function() ns.db.display.layout = l[1]; ns.TimerBars.Relayout(); CloseDropDownMenus() end
            UIDropDownMenu_AddButton(info, level)
        end

        info = UIDropDownMenu_CreateInfo()
        info.text, info.isTitle, info.notCheckable = "Scale", true, true
        UIDropDownMenu_AddButton(info, level)
        for _, s in ipairs(SCALES) do
            info = UIDropDownMenu_CreateInfo()
            info.text = ("%d%%"):format(s * 100)
            info.checked = (math.abs((ns.db.display.scale or 1) - s) < 0.001)
            info.func = function() ns.db.display.scale = s; ns.TimerBars.Relayout(); CloseDropDownMenus() end
            UIDropDownMenu_AddButton(info, level)
        end

    elseif level == 2 then
        local v = UIDROPDOWNMENU_MENU_VALUE
        local catname = type(v) == "string" and v:match("^cat:(.+)$")
        if catname then
            for _, cat in ipairs(ns.presetCategories) do
                if cat.name == catname then
                    for _, key in ipairs(cat.keys) do
                        local p = ns.presets[key]
                        info = UIDropDownMenu_CreateInfo()
                        info.text = p.name
                        info.checked = (ns.db.activePreset == key)
                        info.func = function() ns.Casting.ApplyPreset(key); CloseDropDownMenus() end
                        UIDropDownMenu_AddButton(info, level)
                    end
                    break
                end
            end
        elseif v == "profiles" then
            local any
            for name in pairs(ns.db.profiles or {}) do
                any = true
                info = UIDropDownMenu_CreateInfo()
                info.text = name
                info.func = function() ns.Casting.LoadProfile(name); CloseDropDownMenus() end
                UIDropDownMenu_AddButton(info, level)
            end
            if not any then
                info = UIDropDownMenu_CreateInfo()
                info.text, info.disabled, info.notCheckable = "(none saved)", true, true
                UIDropDownMenu_AddButton(info, level)
            end
        end
    end
end
UIDropDownMenu_Initialize(menuFrame, InitMenu, "MENU")

local function OpenMenu()
    -- autoHideDelay (last arg): close the menu ~1.5s after the mouse leaves it
    -- (the grace period keeps submenus usable while you move onto them).
    ToggleDropDownMenu(1, nil, menuFrame, "cursor", 0, 0, nil, nil, 1.5)
end

-- ---------------------------------------------------------------------------
-- Header behaviour
-- ---------------------------------------------------------------------------
header:SetScript("OnClick", function(_, button)
    if button == "RightButton" then OpenMenu() end
end)
header:SetScript("OnDragStart", function()
    if not ns.db.bars.locked then container:StartMoving() end
end)
header:SetScript("OnDragStop", function()
    container:StopMovingOrSizing()
    if ns._SaveBarsPosition then ns._SaveBarsPosition() end
end)
header:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("TotemAssist", 1, 1, 1)
    GameTooltip:AddLine("Right-click: menu (loadouts, display, settings)", 0.7, 0.7, 0.7)
    if not ns.db.bars.locked then GameTooltip:AddLine("Drag: move", 0.7, 0.7, 0.7) end
    GameTooltip:Show()
end)
header:SetScript("OnLeave", function() GameTooltip:Hide() end)
