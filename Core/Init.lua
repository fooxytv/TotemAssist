local addonName, ns = ...

local function GetMeta(field)
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        return C_AddOns.GetAddOnMetadata(addonName, field)
    end
    return GetAddOnMetadata and GetAddOnMetadata(addonName, field)
end

ns.version = GetMeta("Version") or "0.1.0"

-- Defaults are deep-copied into TotemAssistDB on first load (missing keys only).
ns.defaults = {
    enabled      = true,
    coachMode      = true, -- learning mode: tooltips + nudges. On by default (new-player focus).
    expertMode     = false,-- when true, suppresses contextual in-combat suggestions.
    seenOnboarding = false,-- first-run welcome panel shown?
    imbueReminder  = true, -- show the "no weapon imbue" reminder under the bars
    playstyle      = ns.PLAYSTYLE.SOLO, -- drives imbue recommendation; set when a preset is applied
    activePreset = "level_enhance", -- preset key the current loadout came from (nil once customised)
    current      = {},     -- the LIVE loadout driving the bars: { [slot] = totemKey }
    profiles     = {},     -- user-saved custom loadouts, keyed by name
    bars = {               -- timer bar frame state
        locked = false,
        point  = "CENTER",
        x      = 0,
        y      = 0,
    },
    display = {            -- how the bars are drawn
        layout = "bars",   -- "bars" (vertical) | "icons" (horizontal, timer on icon) | "text"
        scale  = 1.0,      -- UI scale multiplier
    },
}

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

function ns:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99TotemAssist|r: " .. tostring(msg))
end

local function OnLogin()
    local _, class = UnitClass("player")
    ns.isShaman = (class == "SHAMAN")
    if not ns.isShaman then
        ns:Print("Loaded, but this character isn't a Shaman — totem features are idle.")
        return
    end
    ns:Print(("v%s loaded. Type |cffffff00/ta|r for commands."):format(ns.version))
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        TotemAssistDB = TotemAssistDB or {}
        CopyDefaults(ns.defaults, TotemAssistDB)
        ns.db = TotemAssistDB
    elseif event == "PLAYER_LOGIN" then
        OnLogin()
    end
end)

-- ---------------------------------------------------------------------------
-- Slash command (placeholder UI until the real options panel lands)
-- ---------------------------------------------------------------------------
SLASH_TOTEMASSIST1 = "/ta"
SLASH_TOTEMASSIST2 = "/totemassist"
SlashCmdList["TOTEMASSIST"] = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")

    if msg == "coach" then
        ns.db.coachMode = not ns.db.coachMode
        ns:Print("Coach mode " .. (ns.db.coachMode and "|cff33ff99ON|r" or "|cffff5555OFF|r"))

    elseif msg == "lock" then
        if ns.TimerBars then ns.TimerBars:ToggleLock() end

    elseif msg == "bars" then
        if ns.TimerBars then ns.TimerBars:Toggle() end

    elseif msg:match("^set%s+") then
        local key = msg:match("^set%s+(%S+)")
        if ns.Casting then ns.Casting.ApplyPreset(key) end

    elseif msg == "set" then
        ns:Print("Usage: |cffffff00/ta set <preset>|r — see |cffffff00/ta presets|r for keys.")

    elseif msg == "macro" then
        if ns.Casting then ns.Casting.SaveMacro() end

    elseif msg == "welcome" then
        if ns.Onboarding then ns.Onboarding.Show() end

    elseif msg == "list" then
        ns:Print("Totem guide (these tips also show when you hover a bar):")
        for _, t in ipairs(ns.totemList or {}) do
            local tag = (ns.IsTotemKnown and not ns.IsTotemKnown(t.key)) and " |cff777777(not learned yet)|r" or ""
            ns:Print(("%s |cffffffff%s|r%s"):format(ns.ColorSchool(t.school), t.name, tag))
            ns:Print("    " .. (ns.GetCoach(t.key) or t.summary or ""))
        end

    elseif msg == "presets" then
        ns:Print("Loadouts (use |cffffff00/ta set <key>|r):")
        for _, cat in ipairs(ns.presetCategories or {}) do
            ns:Print("|cffffd100" .. cat.name .. "|r")
            for _, key in ipairs(cat.keys) do
                local p = ns.presets[key]
                local active = (ns.db.activePreset == key) and " |cff33ff99(active)|r" or ""
                ns:Print(("    |cffffff00%s|r — %s%s"):format(key, p.name, active))
            end
        end

    else
        ns:Print("Commands:")
        ns:Print("  |cffffff00/ta set <preset>|r — load a totem set (then click bars to cast)")
        ns:Print("  |cffffff00/ta macro|r — build a one-button macro for the current set")
        ns:Print("  |cffffff00/ta bars|r — show/hide the totem timer bars")
        ns:Print("  |cffffff00/ta lock|r — lock/unlock the bars for moving")
        ns:Print("  |cffffff00/ta welcome|r — reopen the setup guide")
        ns:Print("  |cffffff00/ta coach|r — toggle coaching tips")
        ns:Print("  |cffffff00/ta list|r — list known totems")
        ns:Print("  |cffffff00/ta presets|r — list starter loadouts")
    end
end
