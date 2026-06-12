local addonName, ns = ...
local S = ns.SCHOOL
local P = ns.PLAYSTYLE

-- ===========================================================================
-- STARTER PRESETS  (curated loadouts, grouped into categories)
-- ===========================================================================
-- Each preset maps a totem key into each of the four slots, plus a one-line
-- rationale. A nil slot means "situational / leave to fallback". Slots resolve
-- through the known-totem check, so an unlearned pick shows a learned stand-in.
--
-- These are TEACHING defaults, not min-max BiS. VERIFY against current Classic
-- guidance before promoting any as the onboarding default.
-- ===========================================================================

ns.presets = {
    -- ---- LEVELING (spec-specific) --------------------------------------
    level_enhance = {
        name = "Enhancement", category = "Leveling", playstyle = P.SOLO,
        why = "Melee leveling: Strength for faster kills, Searing for single-target, a cheap heal to cut downtime.",
        totems = {
            [S.EARTH] = "strength_of_earth",
            [S.FIRE]  = "searing",
            [S.WATER] = "healing_stream",
            [S.AIR]   = "windfury",        -- falls back to Grace of Air until learned
        },
    },
    level_elemental = {
        name = "Elemental", category = "Leveling", playstyle = P.SOLO,
        why = "Caster leveling: Stoneskin (Strength is wasted on casters), Mana Spring to keep casting, Searing for free extra damage while you nuke.",
        totems = {
            [S.EARTH] = "stoneskin",
            [S.FIRE]  = "searing",
            [S.WATER] = "mana_spring",
            [S.AIR]   = "grace_of_air",    -- Air totems are low-value for casters in Vanilla; situational
        },
    },
    level_resto = {
        name = "Restoration", category = "Leveling", playstyle = P.HEALER,
        why = "Survival-first leveling: Stoneskin + Mana Spring to minimise damage and downtime. Slow but safe.",
        totems = {
            [S.EARTH] = "stoneskin",
            [S.FIRE]  = "searing",
            [S.WATER] = "mana_spring",
            [S.AIR]   = "grace_of_air",
        },
    },

    -- ---- DUNGEON -------------------------------------------------------
    dungeon_healer = {
        name = "Healer", category = "Dungeon", playstyle = P.HEALER,
        why = "Passive party regen so you cast fewer heals, plus melee mitigation. Swap Water to a cleansing totem when a fight calls for it.",
        totems = {
            [S.EARTH] = "stoneskin",
            [S.FIRE]  = "frost_resistance",
            [S.WATER] = "mana_spring",
            [S.AIR]   = "grace_of_air",
        },
    },

    -- ---- RAID ----------------------------------------------------------
    raid_enhance = {
        name = "Enhancement", category = "Raid", playstyle = P.ENHANCE,
        why = "Maximise group melee. Windfury is the headline; twist with Grace of Air for both buffs once you're comfortable.",
        totems = {
            [S.EARTH] = "strength_of_earth",
            [S.FIRE]  = "searing",
            [S.WATER] = "mana_spring",
            [S.AIR]   = "windfury",
        },
    },

    -- ---- PVP -----------------------------------------------------------
    pvp_defensive = {
        name = "Defensive", category = "PvP", playstyle = P.PVP,
        why = "Tremor beats fear teams; Grounding eats a key cast. Note you trade Strength of Earth for Tremor in the Earth slot.",
        totems = {
            [S.EARTH] = "tremor",
            [S.FIRE]  = "searing",
            [S.WATER] = "mana_spring",
            [S.AIR]   = "grounding",
        },
    },
}

-- Category structure drives the menu submenus and the onboarding wizard.
ns.presetCategories = {
    { name = "Leveling", keys = { "level_enhance", "level_elemental", "level_resto" } },
    { name = "Dungeon",  keys = { "dungeon_healer" } },
    { name = "Raid",     keys = { "raid_enhance" } },
    { name = "PvP",      keys = { "pvp_defensive" } },
}

function ns.GetPreset(key)
    return key and ns.presets[key] or nil
end
