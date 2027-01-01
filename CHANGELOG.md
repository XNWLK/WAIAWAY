# Changelog

## v1.17
- 69 new Warcraft Logs reports (345 in all): 10 more subtypes proven. Plants: Old Gloomlurker, Nythus the Dreambound, Mist-Forgotten Horror, Foglurker and both Ancient Protectors (a "3 times as much damage to Plants" axe hit them 3 times as hard). Elves: Vaelorian, Sylvestris Dusksong, Del'lynar Songwood. Winged: Stormwraith. 140 more wrong guesses dropped.

## v1.16
- Biomes learned from biome item buffs are stricter: a place is only remembered when the buff starts there (or is on you when you log in there). A buff you bring along on a boat, a flight, through a loading screen or a /reload no longer counts: the Menethil boat taught some characters that Stormwind Harbor is a Marsh. What older versions learned is set aside (no longer shown) but kept for the export.
- `/waiaway export`: the biomes your characters learned, as text to copy and send in. Places that check out go into WAIAWAY for everyone. No character or account names are in it.
- Confirmed places can now be built into WAIAWAY (by area ID, so they work in every language).

## v1.15
- 13 new Warcraft Logs reports (276 in all): Tracker Stillwind, Elder Minderel, the Blackthorne Sentinels and Druid of the Talon (bird form) in Hyjal are proven Elves; 6 more wrong guesses dropped (e.g. Druid of the Claw's bear form is no Elf).

## v1.14
- Fixed "WAIAWAY has been blocked from an action only available to the Blizzard UI" when using an item (elixirs, potions...) from the bags. The bag glow called two of Blizzard's bag helpers that fill a cache the first time they run; when the addon ran them first, the bags were tainted. It now only reads the bag windows.

## v1.13
- Subtypes proven from 263 Warcraft Logs reports (an "N times as much damage to X" item hitting a creature N times as hard): 19 now sure, among them the Blackhand orcs in Blackrock Spire, Smolderthorn trolls, Hyjal's elves (Anara Chillwind, Elder Sendariel, Mave Whisperwind, Blackthorne Rangers), Izha'Rel and Tor'Rel (Dinosaur), the Treants and Ancient of Decay (Plant), Well of Sorrow and Hoarfrost Revenant (Aquatic).
- 789 subtypes proven wrong for 229 creatures are no longer guessed (from the name list, the 3D model or the name), e.g. Druid of the Claw is no Elf.

## v1.12
- New setting "Target rank (Elite, Rare, Boss)" and `/waiaway rank`: hide the rank on the target line.
- Gharalis the Abyssal is an Undead and a Dinosaur (proven by a combat log: a "3 times as much damage to Dinosaurs" trinket hit it 3 times as hard), so Dinosaur items light up on it.
- Hyjal Summit's night elves (Blackthorne Sentinels, Rangers and Huntresses, Druids of the Claw and Talon, Priestesses of the Moon, the elders and bosses) show Elf? now.

## v1.11
- Dungeon guess narrowed: only the dungeon's enemies that match the hidden target's level and elite status count, when the game shows those (it lights up less in big dungeons like Dire Maul). A new setting, "Dungeons: guess the hidden target's type", turns the guess off.
- 26 more items whose bonus the server sends and the game files lack, checked against Wowhead Forever: Wild God's Blessing and Wild God's Favor (Beasts), Gharalis' Nightmare, Eventide Blade, Band of the Bound Wyrm, Darlissa's Embrace, Old Gloomlurker Eye, Fang of the Forlorn (Snowy) and more. Shard and Bark of the Scale now show their spell damage vs Dragonkin; Demonheart Raiment counts its crafted pieces.
- `/waiaway debug` shows the target's level and classification.

## v1.10
- A third line shows the icons of the items you carry that work right now (worn ones first); hover it for what each does. `/waiaway items` or the settings hide it.
- The items line has its own icon size (settings slider or `/waiaway icons 12-48`), separate from the font size.
- The settings window is wider, so no text runs past its edge or the buttons.
- Dungeons that hide your target: WAIAWAY tries the target's 3D model for its creature type; if that is hidden too, the items for the dungeon's enemy types glow ("may work on your target").
- 30 more items: effects worded "damage done to Undead" and the like were missed (Rune of the Dawn, Mark of the Champion, the Undead Slaying gloves, Consecrated Sharpening Stone, Blessed Wizard Oil, Beastslayer, Lok'delar, tier 1 set bonuses...). Found now from the game's own effect data, not just the wording.
- Far fewer wrong guessed subtypes ("Elf?", "Dwarf?", "Orc?"...): NPCs that spawn with several looks (all of Scholomance's students, Theramore infiltrators, Venture Co. workers) no longer take one look's race; the 3D model is read fresh for every creature, so it can no longer pick up the previous one's; dragons in elf form are no elves. Models saved by older versions are read again.
- `/waiaway debug` reports the glow: what it hooked, what matches and which matching items you carry.

## v1.9
- Items in your bags and on your character sheet glow when they work where you are (green), on your target (orange) or both (gold), with a line in the item tooltip. `/waiaway glow` or the settings turn it off. Works with the game's own bag windows; bag addons that draw their own buttons are not covered.
- Players as targets no longer show items: creature-type and subtype effects do not work on players.

## v1.8
- Group members' biome buffs now really count: the game hides the usual in-range check from addons, so WAIAWAY asks the distance instead. A big raid is read in turns (8 members a check).
- Other players' pets, demons and totems are no longer saved as creatures you met, and the ones saved so far are removed (also three warlock demons that the outside NPC lists carried under players' names).

## v1.7
- The background is fully transparent by default (new installs; your saved setting stays).

## v1.6
- Volcanic biome: Burning Steppes, Searing Gorge, Blackrock Mountain, Ironforge, Blackrock Spire and Depths, Onyxia's Lair, Molten Core, Blackwing Lair (from a game area list no item names, so inferred).

## v1.5
- The biome table now comes from the game's own data: every biome item's bonus is limited to a list of areas in the game files. That covers single raid rooms (The Barrow Deeps: Blackmaw Den is Forest + Marsh, Seat of the Raven Snowy + City...), Hyjal Summit, Gilneas and more.
- Gates of Ahn'Qiraj and Ruins of Lordaeron corrected; the list window shows rooms as their own kind.
- Guidance of Ursoc's buff now counts as proof of Forest.

## v1.4
- Biome item buffs of group members near you (within 40 yards) count too (/waiaway group turns it off).
- Dungeon rooms without a subzone name are remembered by map and spot, where the game gives your position.

## v1.3
- Biomes proven by the game: while you wear a biome item, its buff ("In a Snowy area, ...") shows that biome on the line, even where the table has none (The Barrow Deeps) or is wrong, and WAIAWAY remembers it for that place. /waiaway forget clears what it learned.

## v1.2
- Option to hide the target's name on the target line (settings, or /waiaway name), for when the line sits above your target frame.
- Option to hide the target's level too (settings, or /waiaway level); elite / rare / boss still show.
- The Barrow Deeps (Forever raid) is now known; its biome changes room by room, so the line says so instead of "Unknown biome".

## v1.1
- Minimap button: left-click opens the settings, shift-click the list, right-click locks or unlocks the lines; drag it around the minimap.
- Settings window (/waiaway): font size, background transparency, scale, lock, which lines and details to show, a sample target line to move, reset positions.
- List window (/waiaway list): every zone with its biomes, every enemy WAIAWAY knows with its subtypes, and every category (biomes, subtypes, creature types, kinds of place). Search, sort by any column, click a zone or category to see what is in it.
- The list knows every NPC in WoW: Forever (about 15,600) with type, subtypes, level and zone, and the Zones tab counts the NPCs living in each.
- Items tab: every item whose effect depends on a biome, day or night, water, a zone, a creature type or subtype (186, sets counted once). Click one for the places or enemies it works on; Categories show how many items care about each.
- If you wear such an item and it works where you are or on your target, its icon shows on the line; hover a line for every item that would.
- Far more creatures have subtypes, including every subtype an item names (Furbolg, Wolf, Dwarf, Elf, Aquatic, Winged, Serpentine...).
- In dungeons the target line finds the subtype by the creature's name when the name can be read.
- Enemies you target, mouse over or see a nameplate of are remembered with their type, level and zone.
- Credits for the data sources; WAIAWAY is now GPL-3.0.
- Fixed: the target line disappeared in dungeons, where the game hides creature details.
- New commands: /waiaway list, alpha <0-100>, minimap, help.

## v1.0
- First version: a location line (biome or biomes, day or night, weather) and a target line (creature type,
  subtypes such as Dinosaur or Murloc, beast family, level, elite / rare / boss). Both can be dragged.
