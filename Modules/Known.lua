local addonName, ns = ...

-- ===========================================================================
-- KNOWN TOTEMS  — what the character has actually learned
-- ===========================================================================
-- Scans the spellbook so a loadout can fall back to a totem you OWN instead of
-- showing a question mark for one you haven't trained yet. Rebuilds when spells
-- change (level up / train), then asks Casting to re-resolve the bars — so the
-- Air slot shows Grace of Air now and upgrades itself to Windfury when learned.
--
-- We match by spell name (catalog names == spellbook names), so no spell-ID
-- table is needed. If the spellbook API is unavailable, we assume-known rather
-- than hide everything.
-- ===========================================================================

ns.knownTotems = ns.knownTotems or {}
ns.knownImbues = ns.knownImbues or {}
local scanned = false

local function Rebuild()
    if not (GetNumSpellTabs and GetSpellBookItemName and GetSpellTabInfo) then
        return  -- API missing; leave scanned=false so isKnown() assumes true
    end
    wipe(ns.knownTotems)
    wipe(ns.knownImbues)
    for tab = 1, GetNumSpellTabs() do
        local _, _, offset, numSpells = GetSpellTabInfo(tab)
        if offset and numSpells then
            for i = offset + 1, offset + numSpells do
                local nm = GetSpellBookItemName(i, "spell")
                if nm then
                    if ns.totemsByName[nm] then ns.knownTotems[nm] = true end
                    if ns.imbueByName and ns.imbueByName[nm] then ns.knownImbues[nm] = true end
                end
            end
        end
    end
    -- Only trust the scan if it actually matched totems; an empty result means
    -- the scan failed/ran early, so fall back to assume-known (don't blank icons).
    scanned = next(ns.knownTotems) ~= nil
end

local function isKnown(t)
    if not scanned then return true end       -- couldn't scan -> don't hide anything
    return t and ns.knownTotems[t.name] == true
end

function ns.IsTotemKnown(key)
    return isKnown(ns.GetTotem(key))
end

function ns.IsImbueKnown(key)
    if not scanned then return true end
    if not next(ns.knownImbues) then return true end  -- nothing matched; assume to avoid hiding
    local e = ns.imbues and ns.imbues[key]
    return e and ns.knownImbues[e.name] == true
end

-- Best totem actually castable in a slot, preferring the loadout's pick, then
-- a same-role substitute, then anything learned in that school.
function ns.ResolveSlotTotem(slot, preferredKey)
    local pref = preferredKey and ns.GetTotem(preferredKey)
    if pref and isKnown(pref) then return preferredKey end

    local role = pref and pref.role
    if role then
        for _, t in ipairs(ns.totemsBySchool[slot] or {}) do
            if t.role == role and isKnown(t) then return t.key end
        end
    end
    for _, t in ipairs(ns.totemsBySchool[slot] or {}) do
        if isKnown(t) then return t.key end
    end
    return nil
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("SPELLS_CHANGED")
ev:RegisterEvent("LEARNED_SPELL_IN_TAB")
ev:SetScript("OnEvent", function()
    local _, class = UnitClass("player")
    if class ~= "SHAMAN" then return end
    Rebuild()
    if ns.Casting and ns.Casting.Reapply then ns.Casting.Reapply() end
end)
