local addonName, ns = ...

-- Totem slots follow Blizzard's GetTotemInfo() index order in Classic:
--   FIRE = 1, EARTH = 2, WATER = 3, AIR = 4
-- (matches FIRE_TOTEM_SLOT / EARTH_TOTEM_SLOT / WATER_TOTEM_SLOT / AIR_TOTEM_SLOT)
ns.SCHOOL = {
    FIRE  = 1,
    EARTH = 2,
    WATER = 3,
    AIR   = 4,
}

ns.SCHOOL_NAME = {
    [ns.SCHOOL.FIRE]  = "Fire",
    [ns.SCHOOL.EARTH] = "Earth",
    [ns.SCHOOL.WATER] = "Water",
    [ns.SCHOOL.AIR]   = "Air",
}

-- Hex colours (without leading |cff) for chat / UI tinting.
ns.SCHOOL_COLOR = {
    [ns.SCHOOL.FIRE]  = "ff4d2a",
    [ns.SCHOOL.EARTH] = "c0793a",
    [ns.SCHOOL.WATER] = "2a8dff",
    [ns.SCHOOL.AIR]   = "9ad0ff",
}

ns.MAX_TOTEMS = 4

-- Playstyle tags drive both starter presets and contextual coaching.
ns.PLAYSTYLE = {
    SOLO    = "solo",
    HEALER  = "healer",
    ENHANCE = "enhance",
    PVP     = "pvp",
}

ns.PLAYSTYLE_NAME = {
    [ns.PLAYSTYLE.SOLO]    = "Leveling / Solo",
    [ns.PLAYSTYLE.HEALER]  = "Resto / Healer",
    [ns.PLAYSTYLE.ENHANCE] = "Raid Enhancement",
    [ns.PLAYSTYLE.PVP]     = "PvP",
}

-- Helper: "|cffRRGGBBName|r" for a school.
function ns.ColorSchool(school)
    return ("|cff%s%s|r"):format(ns.SCHOOL_COLOR[school] or "ffffff", ns.SCHOOL_NAME[school] or "?")
end
