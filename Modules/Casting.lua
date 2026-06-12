local addonName, ns = ...
local S = ns.SCHOOL

-- ===========================================================================
-- CASTING + LOADOUTS
-- ===========================================================================
-- The bars are driven by ns.db.current = { [slot] = totemKey } — the LIVE
-- loadout. A preset copies its totems into current; right-clicking a bar edits
-- a single slot; you can save current as a named custom loadout. Each slot
-- resolves through the known-totem check before binding the secure button.
--
-- HARD CONSTRAINT: the secure "spell" attribute can only change OUT of combat,
-- so edits/loads in combat are refused or deferred to PLAYER_REGEN_ENABLED.
-- ===========================================================================

local DROP_ORDER = { S.EARTH, S.FIRE, S.WATER, S.AIR }
local pendingApply = false

local function BarForSlot(slot)
    local list = ns.TimerBars and ns.TimerBars.frame and ns.TimerBars.frame.barList
    if not list then return nil end
    for _, bar in ipairs(list) do
        if bar.slot == slot then return bar end
    end
end

-- Bind one bar to a totem key, resolving unlearned picks to a known stand-in.
local function ResolveAndSet(bar, key)
    local resolved = ns.ResolveSlotTotem and ns.ResolveSlotTotem(bar.slot, key) or key
    local t = resolved and ns.GetTotem(resolved)
    bar.assignedKey  = t and resolved or nil
    bar.assignedName = t and t.name or nil
    bar:SetAttribute("spell", t and t.name or nil)
end

-- Push ns.db.current onto every bar. Out of combat only.
local function AssignBars()
    if InCombatLockdown() then pendingApply = true; return end
    local cur = ns.db.current or {}
    for slot = 1, ns.MAX_TOTEMS do
        local bar = BarForSlot(slot)
        if bar then ResolveAndSet(bar, cur[slot]) end
    end
    if ns.TimerBars then ns.TimerBars.Refresh() end
end

local function LoadInto(src)
    ns.db.current = ns.db.current or {}
    wipe(ns.db.current)
    for slot = 1, ns.MAX_TOTEMS do
        ns.db.current[slot] = src and src[slot] or nil
    end
end

-- ---------------------------------------------------------------------------
-- Public: apply a curated preset
-- ---------------------------------------------------------------------------
local function ApplyPreset(key)
    local preset = ns.GetPreset(key)
    if not preset then
        ns:Print("Unknown preset |cffff5555" .. tostring(key) .. "|r. Try |cffffff00/ta presets|r.")
        return
    end
    ns.db.activePreset = key
    ns.db.playstyle = preset.playstyle or ns.db.playstyle
    LoadInto(preset.totems)
    if ns.Imbue then ns.Imbue.Update() end

    if InCombatLockdown() then
        pendingApply = true
        ns:Print("In combat — will apply |cffffff00" .. preset.name .. "|r when combat ends.")
        return
    end
    AssignBars()
    ns:Print("Loadout: |cff33ff99" .. preset.name .. "|r — " .. (preset.why or ""))
end

-- ---------------------------------------------------------------------------
-- Public: edit a single slot (right-click a bar)
-- ---------------------------------------------------------------------------
local function SetSlot(slot, key)
    if InCombatLockdown() then
        ns:Print("Can't change a totem in combat.")
        return
    end
    ns.db.current = ns.db.current or {}
    ns.db.current[slot] = key
    ns.db.activePreset = nil  -- diverged from the preset -> custom

    local bar = BarForSlot(slot)
    if bar then ResolveAndSet(bar, key) end
    if ns.TimerBars then ns.TimerBars.Refresh() end

    local t = key and ns.GetTotem(key)
    ns:Print(ns.SCHOOL_NAME[slot] .. " slot: |cff33ff99" .. (t and t.name or "cleared") .. "|r")
end

-- ---------------------------------------------------------------------------
-- Public: save / load / delete custom loadouts
-- ---------------------------------------------------------------------------
local function SaveLoadout(name)
    ns.db.profiles = ns.db.profiles or {}
    local snap = {}
    for slot = 1, ns.MAX_TOTEMS do
        snap[slot] = ns.db.current and ns.db.current[slot] or nil
    end
    ns.db.profiles[name] = snap
    ns:Print("Saved loadout |cff33ff99" .. name .. "|r.")
end

local function LoadProfile(name)
    local p = ns.db.profiles and ns.db.profiles[name]
    if not p then return end
    if InCombatLockdown() then ns:Print("Can't switch loadouts in combat."); return end
    ns.db.activePreset = nil
    LoadInto(p)
    AssignBars()
    ns:Print("Loaded loadout |cff33ff99" .. name .. "|r.")
end

local function DeleteProfile(name)
    if ns.db.profiles and ns.db.profiles[name] then
        ns.db.profiles[name] = nil
        ns:Print("Deleted loadout |cffff5555" .. name .. "|r.")
    end
end

-- ---------------------------------------------------------------------------
-- Public: re-resolve current vs spellbook (called when spells change)
-- ---------------------------------------------------------------------------
local function Reapply()
    AssignBars()
end

-- ---------------------------------------------------------------------------
-- Public: generate / update the "TotemAssist" castsequence macro
-- ---------------------------------------------------------------------------
local function BuildMacroBody()
    local cur, parts = ns.db.current or {}, {}
    for _, slot in ipairs(DROP_ORDER) do
        local resolved = ns.ResolveSlotTotem and ns.ResolveSlotTotem(slot, cur[slot]) or cur[slot]
        local t = resolved and ns.GetTotem(resolved)
        if t then parts[#parts + 1] = t.name end
    end
    return "#showtooltip\n/castsequence reset=10 " .. table.concat(parts, ", "), #parts
end

local function SaveMacro()
    if InCombatLockdown() then ns:Print("Can't edit macros in combat."); return end
    local body, count = BuildMacroBody()
    if count == 0 then ns:Print("No totems in the current loadout to build a macro from."); return end

    local name = "TotemAssist"
    local idx  = GetMacroIndexByName(name)
    local ok, err
    if idx and idx > 0 then
        ok, err = pcall(EditMacro, idx, name, "INV_Misc_QuestionMark", body)
    else
        ok, err = pcall(CreateMacro, name, "INV_Misc_QuestionMark", body, false)
    end

    if ok then
        ns:Print("Macro |cff33ff99" .. name .. "|r ready.")
        ns:Print("Open |cffffff00/macro|r and drag it to an action bar; press it to lay the set.")
    else
        ns:Print("Couldn't save macro: " .. tostring(err) .. " (macro list may be full).")
    end
end

ns.Casting = {
    ApplyPreset   = ApplyPreset,
    SetSlot       = SetSlot,
    SaveLoadout   = SaveLoadout,
    LoadProfile   = LoadProfile,
    DeleteProfile = DeleteProfile,
    SaveMacro     = SaveMacro,
    Reapply       = Reapply,
}

-- ---------------------------------------------------------------------------
-- Lifecycle
-- ---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(self, event)
    local _, class = UnitClass("player")
    if class ~= "SHAMAN" then return end

    if event == "PLAYER_ENTERING_WORLD" then
        if not self.applied then
            self.applied = true
            -- Restore the saved live loadout; if empty, seed from the active preset.
            if not (ns.db.current and next(ns.db.current)) then
                local key = ns.db.activePreset or "level_enhance"
                local preset = ns.GetPreset(key) or ns.GetPreset("level_enhance")
                key = ns.GetPreset(key) and key or "level_enhance"
                LoadInto(preset and preset.totems)
                ns.db.activePreset = preset and key or nil
            end
            AssignBars()
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingApply then pendingApply = false; AssignBars() end
    end
end)
