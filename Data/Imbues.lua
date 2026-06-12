local addonName, ns = ...
local P = ns.PLAYSTYLE

-- ===========================================================================
-- WEAPON IMBUES  (self-cast 30-minute weapon enchants)
-- ===========================================================================
-- Drives the "no imbue" reminder under the bars and its coaching. Recommended
-- imbue is chosen by playstyle, then resolved to one you've actually learned.
-- VERIFY priorities against current Classic guidance before relying on them.
-- ===========================================================================

ns.imbues = {
    windfury    = { key = "windfury",    name = "Windfury Weapon",
        note = "Enhancement's main-hand imbue — extra attacks. It procs off the main hand, so keep it there." },
    flametongue = { key = "flametongue", name = "Flametongue Weapon",
        note = "Steady extra fire damage. Standard off-hand, and a fine main-hand before Windfury. Low value for pure casters." },
    rockbiter   = { key = "rockbiter",   name = "Rockbiter Weapon",
        note = "Attack power + threat. Good while leveling; avoid it in groups (it adds threat)." },
    frostbrand  = { key = "frostbrand",  name = "Frostbrand Weapon",
        note = "Chance to slow the target — handy for PvP and kiting." },
}

ns.imbueByName = {}
for _, e in pairs(ns.imbues) do ns.imbueByName[e.name] = e end

-- Best-first preference per playstyle (Elemental leveling maps to SOLO).
local PRIORITY = {
    [P.ENHANCE] = { "windfury", "flametongue", "rockbiter" },
    [P.SOLO]    = { "windfury", "rockbiter", "flametongue" },
    [P.PVP]     = { "windfury", "frostbrand", "flametongue", "rockbiter" },
    [P.HEALER]  = { "flametongue", "rockbiter" },
    default     = { "windfury", "rockbiter", "flametongue", "frostbrand" },
}

-- Returns the imbue entry to recommend for a playstyle, or nil if none learned.
function ns.GetRecommendedImbue(playstyle)
    local pri = PRIORITY[playstyle] or PRIORITY.default
    for _, key in ipairs(pri) do
        if (not ns.IsImbueKnown) or ns.IsImbueKnown(key) then return ns.imbues[key] end
    end
    for key in pairs(ns.imbues) do
        if (not ns.IsImbueKnown) or ns.IsImbueKnown(key) then return ns.imbues[key] end
    end
    return nil
end
