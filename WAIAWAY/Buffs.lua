--[[ WAIAWAY - buffs that prove a biome ]]--

-- While a biome item's bonus is on, the player has a buff whose text names the biome: "In a Snowy area, spell
-- power increased by 42." It is the one place where the game itself says which biome you are in. WAIAWAY reads
-- these buffs to show and remember the biome where its table has none or is wrong.
--
-- Buff spell IDs from the Lay of the Land addon's Data/Items.lua (MIT licence, Copyright (c) 2026 Ninsew), read
-- from Wowhead's WoW: Forever database (1.60.1). Buffs not listed here are still found by their text ("In a ...
-- area") on English clients. Buffs from use effects (Mirage Mirror, Mysticbloom Seed...) are left out: they are cast
-- in the biome but last after you leave it.

local _, ns = ...

local F, M, W, D, S = "forest", "marsh", "wasteland", "desert", "snow"
local MT, H, U, C = "mountain", "haunted", "underground", "city"

-- [buff spell ID] = { biomes }
ns.BIOME_BUFFS = {
	-- Forest: Rune / Jewel of the Guard Captain, Cleansed Vilebranch Medallion / Icon, Royal Seal of Eldre'Thalas
	-- (Druid), Runes of Perfection and Duty, the Forever seals, Wisdom of Ursol, Grovewalker / Foreststalker Treads
	[1317999] = { F }, [1287704] = { F }, [1318002] = { F }, [1318003] = { F }, [1318478] = { F },
	[1315971] = { F }, [1317444] = { F }, [1315990] = { F }, [1317442] = { F }, [1316054] = { F },
	[1318132] = { F }, [1316056] = { F }, [1318125] = { F }, [1316058] = { F }, [1318103] = { F },
	[1316052] = { F }, [1318130] = { F }, [1308531] = { F }, [1306076] = { F }, [1308022] = { F },
	-- Guidance of Ursoc: area-restricted to the Forest group in the game data
	[1308520] = { F },
	-- Marsh: Briarwood Reed, Sporebloom Bracers
	[1318327] = { M }, [1306672] = { M },
	-- Wasteland: Fallen Grove Sabatons
	[1306632] = { W },
	-- Desert: The Desert Rose (mounted)
	[1294646] = { D },
	-- Snowy: Snowrunners, Legguards of Bitter Cold, Froststride Sabatons, Fang of the Forlorn
	[1308352] = { S }, [1308511] = { S }, [1306908] = { S }, [1306905] = { S },
	-- Mountainous: Girdle of Living Granite, Pauldrons of Shattered Summits, Talusguard Legplates
	[1306699] = { MT }, [1308764] = { MT }, [1308770] = { MT },
	-- Haunted: Royal Seal of Eldre'Thalas (Paladin), Loop of Lingering Echoes, Phantomspeaker Mask
	[1318477] = { H }, [1307199] = { H }, [1307334] = { H },
	-- Underground: Royal Seal of Eldre'Thalas (Priest)
	[1318480] = { U },
	-- City: Black Horn Necklace
	[1320332] = { C },
}

-- words in a buff's text -> biome ("In a Forest or Grassland area", "In a Stronghold or City, ...")
ns.BIOME_WORDS = {
	forest = F, forests = F, grassland = F, grasslands = F,
	marsh = M, marshes = M, swamp = M, swamps = M,
	wasteland = W, wastelands = W,
	desert = D, deserts = D,
	snowy = S, snow = S,
	mountainous = MT, mountain = MT, mountains = MT,
	haunted = H,
	cavernous = U, underground = U,
	stronghold = C, strongholds = C, city = C, cities = C,
	volcanic = "volcanic",
}
