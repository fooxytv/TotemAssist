local addonName, ns = ...
local S = ns.SCHOOL

-- ===========================================================================
-- TOTEM CATALOG (Classic Era / Anniversary 1.x)
-- ===========================================================================
-- Each entry is the *planning* record for a totem line. Fields:
--   key      stable id used by presets / knowledge / saved profiles
--   name     spell name (must match the in-game spell for casting/macros)
--   school   ns.SCHOOL.* — the slot it occupies (only one totem per slot)
--   role     buff | damage | heal | resist | cleanse | control | utility
--   duration approx seconds, INFORMATIONAL ONLY. The live timer bars read the
--            true remaining time from GetTotemInfo() at runtime, so a wrong
--            number here never makes an in-game timer wrong.
--   summary  one-line "what it does" for tooltips and /ta list
--
-- !! DATA-ACCURACY TASK: school assignments below are believed correct for
--    1.x, but every field (especially resistance-totem schools, durations,
--    and per-rank mana/level tables) MUST be validated against Wowhead
--    Classic before the coaching layer is considered shippable. Teaching a
--    new player the wrong school is the one unacceptable bug. Search VERIFY.
-- ===========================================================================

local TOTEMS = {
    -- ---- EARTH ----------------------------------------------------------
    { key = "strength_of_earth", name = "Strength of Earth Totem", school = S.EARTH, role = "buff",
      duration = 120, summary = "Increases party Strength." },
    { key = "stoneskin",         name = "Stoneskin Totem",         school = S.EARTH, role = "buff",
      duration = 120, summary = "Reduces melee damage taken by the party." },
    { key = "stoneclaw",         name = "Stoneclaw Totem",         school = S.EARTH, role = "utility",
      duration = 15,  summary = "Taunts nearby enemies; has its own health. Pairs with a shield for survival." }, -- VERIFY duration
    { key = "earthbind",         name = "Earthbind Totem",         school = S.EARTH, role = "control",
      duration = 45,  summary = "Slows nearby enemies — kiting / peeling." },
    { key = "tremor",            name = "Tremor Totem",            school = S.EARTH, role = "utility",
      duration = 120, summary = "Periodically removes fear, sleep and charm from the party." },

    -- ---- FIRE -----------------------------------------------------------
    { key = "searing",           name = "Searing Totem",           school = S.FIRE,  role = "damage",
      duration = 55,  summary = "Repeatedly attacks a nearby enemy. Sustained solo damage." }, -- VERIFY duration
    { key = "magma",             name = "Magma Totem",             school = S.FIRE,  role = "damage",
      duration = 20,  summary = "Pulses fire damage to all nearby enemies — AoE." },
    { key = "fire_nova",         name = "Fire Nova Totem",         school = S.FIRE,  role = "damage",
      duration = 5,   summary = "Detonates after a short delay for burst AoE." }, -- VERIFY delay
    { key = "flametongue_totem", name = "Flametongue Totem",       school = S.FIRE,  role = "buff",
      duration = 120, summary = "Adds fire damage to party melee attacks." },
    { key = "frost_resistance",  name = "Frost Resistance Totem",  school = S.FIRE,  role = "resist",
      duration = 120, summary = "Increases party Frost resistance." }, -- VERIFY school (believed Fire)

    -- ---- WATER ----------------------------------------------------------
    { key = "healing_stream",    name = "Healing Stream Totem",    school = S.WATER, role = "heal",
      duration = 60,  summary = "Gentle passive party healing over time. Very cheap." }, -- VERIFY duration
    { key = "mana_spring",       name = "Mana Spring Totem",       school = S.WATER, role = "utility",
      duration = 60,  summary = "Restores party mana over time." }, -- VERIFY duration
    { key = "mana_tide",         name = "Mana Tide Totem",         school = S.WATER, role = "utility",
      duration = 12,  summary = "Strong short burst of party mana (Restoration talent)." },
    { key = "poison_cleansing",  name = "Poison Cleansing Totem",  school = S.WATER, role = "cleanse",
      duration = 120, summary = "Periodically removes poison from the party." },
    { key = "disease_cleansing", name = "Disease Cleansing Totem", school = S.WATER, role = "cleanse",
      duration = 120, summary = "Periodically removes disease from the party." },
    { key = "fire_resistance",   name = "Fire Resistance Totem",   school = S.WATER, role = "resist",
      duration = 120, summary = "Increases party Fire resistance." }, -- VERIFY school (believed Water)

    -- ---- AIR ------------------------------------------------------------
    { key = "grace_of_air",      name = "Grace of Air Totem",      school = S.AIR,   role = "buff",
      duration = 120, summary = "Increases party Agility." },
    { key = "windfury",          name = "Windfury Totem",          school = S.AIR,   role = "buff",
      duration = 120, summary = "Chance for extra party melee attacks. Core Enhancement raid totem." },
    { key = "grounding",         name = "Grounding Totem",         school = S.AIR,   role = "utility",
      duration = 45,  summary = "Absorbs ONE harmful spell, then dies. Redrop after it pops." },
    { key = "nature_resistance", name = "Nature Resistance Totem", school = S.AIR,   role = "resist",
      duration = 120, summary = "Increases party Nature resistance." }, -- VERIFY school (believed Air)
    { key = "windwall",          name = "Windwall Totem",          school = S.AIR,   role = "utility",
      duration = 120, summary = "Reduces ranged damage taken by the party." },
    { key = "tranquil_air",      name = "Tranquil Air Totem",      school = S.AIR,   role = "utility",
      duration = 120, summary = "Reduces threat for the party." },
    { key = "sentry",            name = "Sentry Totem",            school = S.AIR,   role = "utility",
      duration = 300, summary = "Lets you see from the totem's location — scouting." }, -- VERIFY duration
}

-- Build lookup structures the rest of the addon uses.
ns.totems = {}          -- keyed by .key
ns.totemList = TOTEMS   -- ordered array (school-grouped, as authored)
ns.totemsBySchool = { [S.FIRE] = {}, [S.EARTH] = {}, [S.WATER] = {}, [S.AIR] = {} }
ns.totemsByName = {}    -- keyed by exact spell name (for GetTotemInfo lookups)

for _, t in ipairs(TOTEMS) do
    ns.totems[t.key] = t
    ns.totemsByName[t.name] = t
    table.insert(ns.totemsBySchool[t.school], t)
end

-- Resolve a totem record from a key, with a clear nil-safe miss.
function ns.GetTotem(key)
    return key and ns.totems[key] or nil
end
