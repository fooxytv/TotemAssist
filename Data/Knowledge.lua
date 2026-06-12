local addonName, ns = ...
local S = ns.SCHOOL

-- ===========================================================================
-- COACHING KNOWLEDGE BASE  (first-class pillar)
-- ===========================================================================
-- This is the "teaches you the class" layer. It is consumed by tooltips, the
-- "why this set" panel, and (later) opt-in contextual nudges. Keep every entry
-- TRUE and beginner-legible — misleading a new player is worse than silence.
--
-- ACCURACY: this content is curated from general Classic Shaman knowledge and
-- must be cross-checked against reputable guides (Icy Veins / Wowhead Classic)
-- before the coach is enabled by default in a release. Search VERIFY.
-- ===========================================================================

-- Per-totem coaching: when you'd actually reach for it, and the catch.
ns.coach = {
    strength_of_earth = "Boosts party Strength -> attack power, so it's a MELEE / Enhancement pick that helps you kill faster. Useless for a caster (Elemental) — Strength adds no spell damage. Shares the Earth slot with Tremor.",
    stoneskin         = "Reduces melee damage taken. Often the smarter leveling choice: less damage = less healing = more mana and uptime. The right Earth totem for CASTERS (where Strength does nothing) and whenever mobs are beating on you.",
    stoneclaw         = "Press it + Shaman shield (Lightning/Earth) when low: it taunts and soaks hits, buying you a heal.",
    earthbind         = "Kite runners and casters. Costs your Earth slot, so you give up Strength/Stoneskin while it's down.",
    tremor            = "The PvP/raid anti-fear totem. Pulses, so it clears fear shortly AFTER it lands — drop it BEFORE the fear when you can.",
    searing           = "SINGLE-TARGET damage and your default leveling Fire totem. It auto-attacks one enemy — perfect for questing one mob at a time. Keep it at max rank (it's your damage, not for downranking). Facing a pack? Swap to Magma.",
    magma             = "AoE damage — swap to this when 2+ enemies are clumped and standing in it (pulls, grinding spots). Pulses fire every couple seconds. Mana-hungry, so don't waste it on a single target — that's Searing's job.",
    fire_nova         = "BURST AoE — detonates after a short fuse for one big hit, then the totem is gone. Good to finish a clustered pack; for sustained AoE prefer Magma.",
    flametongue_totem = "Adds fire damage to party melee. A raid buff choice for the Fire slot when you don't need Searing.",
    frost_resistance  = "Slot in for Frost-heavy fights only. Match the rank to the content — no need for max rank early.",
    healing_stream    = "Cheap trickle healing — great while leveling between pulls. Low rank is fine; the heal-per-tick is small either way.",
    mana_spring       = "Passive mana for you and casters. Pairs well with Healing Stream choices in the Water slot.",
    mana_tide         = "Restoration's emergency mana button for the group. Short and strong — save it for when the healers are dry.",
    poison_cleansing  = "Drop it for poison-heavy fights so the party is auto-cleansed without you spamming Cure Poison.",
    disease_cleansing = "Same idea for disease-heavy fights.",
    fire_resistance   = "Slot in for Fire-heavy fights only. Match rank to content.",
    grace_of_air      = "Agility for the party (and the other half of the Enhancement Windfury twist).",
    windfury          = "The Enhancement raid totem — big melee damage for the group. In Vanilla you can 'twist' it with Grace of Air for both effects.",
    grounding         = "Eats ONE enemy spell then dies. Drop it to soak a Polymorph/Fear/big nuke, then redrop — the addon will flag when it's been consumed.",
    nature_resistance = "Slot in for Nature-heavy fights only.",
    windwall          = "Cuts ranged damage — vs hunters/casters or ranged-heavy packs.",
    tranquil_air      = "Threat reduction for the group. Niche raid utility.",
    sentry            = "Scout around a corner by viewing from the totem. Utility, not a combat totem.",
}

-- School-slot conflicts worth teaching explicitly (the "aha" lessons).
ns.conflicts = {
    {
        school = S.EARTH,
        members = { "strength_of_earth", "tremor", "earthbind", "stoneskin", "stoneclaw" },
        lesson = "Earth slot is contested: running Tremor (anti-fear) or Earthbind (slow) means giving up Strength of Earth. Decide per fight.",
    },
    {
        school = S.AIR,
        members = { "windfury", "grace_of_air", "grounding", "nature_resistance" },
        lesson = "Air slot holds Windfury AND Grace of Air — you normally pick one, or 'twist' between them as Enhancement. Grounding also lives here, so soaking a spell costs your Air buff.",
    },
}

-- Cross-cutting lessons surfaced in onboarding / the help panel. Deliberately
-- frames mana efficiency as SELECTIVITY first, downranking second (accurate).
ns.lessons = {
    {
        title = "Mana: drop what the fight needs, not all four",
        body  = "The biggest mana saver while leveling isn't downranking — it's being selective. A quick quest mob rarely needs 4 totems. Searing + a cheap Water totem is often plenty.",
    },
    {
        title = "Downranking is narrow for totems",
        body  = "Unlike direct heals, most totems want current rank (Searing is your damage; Strength you want full). Rank choice only really matters for resistance totems and the cheap Water totems — match them to the content.",
    },
    {
        title = "Totems are stationary",
        body  = "They don't follow you. Move out of range and the buffs silently stop — TotemAssist's bars warn you before they expire so you notice.",
    },
    {
        title = "One at a time in Vanilla",
        body  = "There's no 'drop all 4' button baked into the class here — each totem is its own cast. The one-button set macro queues them so you place a full loadout fast.",
    },
    {
        title = "Single target vs AoE (Fire slot)",
        body  = "Searing Totem is single-target — your go-to for one mob. When you pull a pack of 2+, switch the Fire slot to Magma (sustained AoE) or Fire Nova (burst). Same slot, different job.",
    },
}

-- Look up the coaching string for a totem key (nil-safe).
function ns.GetCoach(key)
    return key and ns.coach[key] or nil
end
