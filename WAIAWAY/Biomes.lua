--[[ WAIAWAY - biome data ]]--

-- WoW: Forever has biomes (Forest, Desert, Haunted...) but no addon API for them: the biome is a
-- hidden flag on each area in the game data. So WAIAWAY carries its own table.
--
-- Source: Wowhead's "Biomes Overview Guide" for WoW: Forever (patch 1.60.1, updated 2026-12-03),
-- which lists the datamined flags. uiMapIDs / area IDs of the places new in Forever were scanned in
-- game by the Lay of the Land addon (MIT licence, Copyright (c) 2026 Ninsew).
--
-- A place can be in several biomes at once (Duskwood = Forest + Haunted). A town listed on its own
-- (Gadgetzan) adds its biomes to its zone's. Dungeons and raids have their own biomes and never take
-- the zone's.

local _, ns = ...

ns.BIOME_ORDER = { "forest", "marsh", "wasteland", "desert", "snow", "mountain", "haunted", "underground", "city", "volcanic" }

ns.BIOMES = {
	forest      = { name = "Forest",      color = "6FBF4A" }, -- "Forest and Grassland"
	marsh       = { name = "Marsh",       color = "3FA89A" }, -- "Marsh and Swamp"
	wasteland   = { name = "Wasteland",   color = "B08A5A" },
	desert      = { name = "Desert",      color = "E6C36A" },
	snow        = { name = "Snowy",       color = "A9D8F0" },
	mountain    = { name = "Mountainous", color = "9AA5B4" },
	haunted     = { name = "Haunted",     color = "A98BE0" },
	underground = { name = "Underground", color = "8E8E8E" }, -- "Cavernous or Underground"
	city        = { name = "City",        color = "E0A43A" }, -- "Strongholds and Cities"
	volcanic    = { name = "Volcanic",    color = "E0573A" }, -- on items only, no place flagged yet
}
for i, id in ipairs(ns.BIOME_ORDER) do ns.BIOMES[id].order = i end

local F, M, W, D, S = "forest", "marsh", "wasteland", "desert", "snow"
local MT, H, U, C = "mountain", "haunted", "underground", "city"

-- kind: zone (uiMapID), sub (town inside a zone, + the zone's biomes), inst (instanceID = 8th return of
-- GetInstanceInfo), place (Forever place known only by area ID / name).
local rows = {}
local function Zone(map, area, name, ...) rows[#rows + 1] = { kind = "zone", map = map, area = area, name = name, biomes = { ... } } end
local function Sub(parentMap, area, name, ...) rows[#rows + 1] = { kind = "sub", parentMap = parentMap, area = area, name = name, biomes = { ... } } end
local function Inst(instance, name, ...) rows[#rows + 1] = { kind = "inst", instance = instance, name = name, biomes = { ... } } end
local function Place(area, name, ...) rows[#rows + 1] = { kind = "place", area = area, name = name, biomes = { ... } } end

-- Eastern Kingdoms
Zone(1416, nil, "Alterac Mountains",     S, MT)
Zone(1417, nil, "Arathi Highlands",      F, MT)
Zone(1418, nil, "Badlands",              W, D, MT)
Zone(1419, nil, "Blasted Lands",         W, D)
Zone(1428, nil, "Burning Steppes",       W, MT)
Zone(1430, nil, "Deadwind Pass",         W, MT, H)
Zone(1426, nil, "Dun Morogh",            F, S, MT)
Zone(1431, nil, "Duskwood",              F, H)
Zone(1423, nil, "Eastern Plaguelands",   F, W, H)
Zone(1429, nil, "Elwynn Forest",         F)
Zone(1424, nil, "Hillsbrad Foothills",   F, MT)
Zone(1425, nil, "The Hinterlands",       F, MT)
Zone(1455, nil, "Ironforge",             U, C)
Zone(1432, nil, "Loch Modan",            F, MT)
Zone(1433, nil, "Redridge Mountains",    F, MT)
Zone(2548, 16591, "Riverglades",         F, M)
Zone(1427, nil, "Searing Gorge",         W, MT)
Zone(1421, nil, "Silverpine Forest",     F, W, H)
Zone(1453, nil, "Stormwind City",        F, C)
Zone(1434, nil, "Stranglethorn Vale",    F, MT)
Zone(1435, nil, "Swamp of Sorrows",      F, M, H)
Zone(1420, nil, "Tirisfal Glades",       F, W, H)
Zone(1458, nil, "Undercity",             W, H, U, C)
Zone(1422, nil, "Western Plaguelands",   F, W, H)
Zone(1436, nil, "Westfall",              F, W)
Zone(1437, nil, "Wetlands",              F, M)

Sub(1434, 35,  "Booty Bay",          F, C)
Sub(nil,  nil, "Blackrock Mountain", MT, C) -- between Searing Gorge and Burning Steppes
Sub(1420, nil, "Ruins of Lordaeron", W, H, C)

-- Kalimdor
Zone(1440, nil, "Ashenvale",             F)
Zone(1447, nil, "Azshara",               F, MT)
Zone(1413, nil, "The Barrens",           W, D, MT)
Zone(1439, nil, "Darkshore",             F, M)
Zone(1457, nil, "Darnassus",             F, C)
Zone(1443, nil, "Desolace",              W, D)
Zone(1411, nil, "Durotar",               W, D)
Zone(1445, nil, "Dustwallow Marsh",      F, M)
Zone(1448, nil, "Felwood",               F, W, H)
Zone(1444, nil, "Feralas",               F, M)
Zone(1450, nil, "Moonglade",             F)
Zone(2482, 16004, "Mount Hyjal",         F, MT)
Zone(1412, nil, "Mulgore",               F, MT)
Zone(1454, nil, "Orgrimmar",             W, D, C)
Zone(2652, 16651, "Shen'dralas",         F, W, H)
Zone(1451, nil, "Silithus",              W, D)
Zone(1442, nil, "Stonetalon Mountains",  F, MT)
Zone(1446, nil, "Tanaris",               W, D)
Zone(1438, nil, "Teldrassil",            F)
Zone(1441, nil, "Thousand Needles",      D, MT)
Zone(1456, nil, "Thunder Bluff",         MT, C)
Zone(1449, nil, "Un'Goro Crater",        F, M)
Zone(1452, nil, "Winterspring",          F, S, MT)
Zone(2521, 16593, "Zephras Isle",        F, MT)
Zone(2665, nil,   "Zephras Isle",        F, MT)
Zone(2524, 16606, "Darkspear Islands",   F) -- a battleground (the guide lists it there); found by its map
rows[#rows].kindLabel = "Battleground"

Sub(1452, 2255, "Everlook",           C)
Sub(1446, 976,  "Gadgetzan",          C)
Sub(1444, 489,  "Thalanaar",          F)
Sub(1451, nil,  "Gates of Ahn'Qiraj", D, C)

-- Dungeons and raids
Inst(48,  "Blackfathom Deeps",         C)
Inst(230, "Blackrock Depths",          U, C)
Inst(229, "Blackrock Spire",           U, C)
Inst(469, "Blackwing Lair",            U, C)
Inst(36,  "The Deadmines",             U, C)
Inst(429, "Dire Maul",                 F, H, C)
Inst(90,  "Gnomeregan",                U, C)
Inst(349, "Maraudon",                  M, H, U)
Inst(409, "Molten Core",               U)
Inst(533, "Naxxramas",                 H, C)
Inst(249, "Onyxia's Lair",             U)
Inst(389, "Ragefire Chasm",            U)
Inst(129, "Razorfen Downs",            W, H, C)
Inst(47,  "Razorfen Kraul",            W, C)
Inst(509, "Ruins of Ahn'Qiraj",        D, C)
Inst(189, "Scarlet Monastery",         H, C)
Inst(289, "Scholomance",               H, C)
Inst(33,  "Shadowfang Keep",           F, H, C)
Inst(34,  "The Stockade",              U, C)
Inst(329, "Stratholme",                W, H, C)
Inst(531, "Temple of Ahn'Qiraj",       D, C)
Inst(109, "The Temple of Atal'Hakkar", M, H, C)
Inst(70,  "Uldaman",                   D, U, C)
Inst(43,  "Wailing Caverns",           M, U)
Inst(209, "Zul'Farrak",                W, D, H, C)
Inst(309, "Zul'Gurub",                 F, H, C)
-- Forever raid under Mount Hyjal: not in the biome guide, and the biome seems to change room by room (players saw a
-- Snowy item work on Sonya's platform but not in the corridor before it or the prison). Rooms get their own rows
-- once their subzone names and biomes are known.
Inst(3052, "The Barrow Deeps")
rows[#rows].note = "changes room by room"
-- Battlegrounds
Inst(30,  "Alterac Valley",            F, S, MT)
Inst(529, "Arathi Basin",              F, MT)
Inst(489, "Warsong Gulch",             F, C)

-- Places new in WoW: Forever (instances or areas, matched by area ID or English name)
Place(3428,  "Ahn'Qiraj",                 D, C)
Place(16620, "Alcaz Prison",              U, C)
Place(16554, "Blackmaw Hold",             F, MT, U, C)
Place(16544, "City of Dalaran",           C)
Place(16558, "Dalaran",                   C)
Place(16550, "The Drowned City",          M, H, C)
Place(16732, "Excavation Site: Wetlands", F, M)
Place(16919, "The Hall of Thanes",        H, U, C)
Place(16842, "Krol'dok Stronghold",       F, MT, C)
Place(16667, "The Shaper's Terrace",      F, M)
-- Valanaar is a town on Zephras Isle (the guide writes "Valanaar (Zephras Isle)"), so it adds to the isle's biomes
Sub(2521, 16638, "Valanaar", F, C)
Sub(2665, 16638, "Valanaar", F, C)

ns.BIOME_ROWS = rows
ns.BIOME_SOURCE = "Wowhead Biomes Overview Guide, WoW: Forever 1.60.1 (2026-12-03)"
