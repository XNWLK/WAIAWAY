# WAIAWAY (Where Am I And Who Are You)

A small WoW: Forever addon with two one-line bars you can drag anywhere:

1. **Where am I:** the biome(s) you are in (Forest, Marsh, Wasteland, Desert, Snowy, Mountainous, Haunted,
   Underground, City), day or night, and the weather (Clear, Rain, Snow, Sandstorm).
2. **Who are you:** your target's creature type (Beast, Undead, Humanoid...), its subtype(s) (Dinosaur, Murloc,
   Naga...), beast family, level and elite / rare / boss.

Hover a bar for details.

**Minimap button:** left-click for the settings (font size, background transparency, scale, lock, what to show),
shift-click for the list, right-click to lock or unlock the bars, drag to move it.

**The list** (`/waiaway list`): every zone with its biomes, every NPC in Forever (about 15,500) with its type,
subtypes, level and zone, every item whose effect depends on a biome, time, zone or creature, and every category
(biomes, subtypes, creature types). Search it, sort any column, and click a row to see what is in it. Enemies you
target, mouse over or see a nameplate of are remembered as you met them.

**Your gear:** if you wear an item that works where you are or on your target, its icon shows on the line; hover
the line for every item that would.

## Commands
`/waiaway` (or `/waw`) opens the settings. Also:
- `list`: open the list
- `lock` / `unlock`: lock the bars in place (click-through) or make them draggable again
- `reset`: put both bars back at the top of the screen
- `size <8-30>`, `alpha <0-100>`, `scale <0.5-3>`: font size, background transparency %, scale
- `minimap`: show or hide the minimap button
- `place`: show the zone name in front of the biomes
- `family`: show or hide the beast family
- `name`: show or hide the target's name (handy with the line right above your target frame)
- `level`: show or hide the target's level
- `rank`: show or hide the target's rank (Elite / Rare / Boss)
- `location` / `target`: show or hide a bar
- `test`: show the target bar without a target, so you can move it
- `forget`: forget the biomes learned from biome item buffs
- `export`: the biomes your characters learned, as text to copy and send in (no names in it)
- `group`: also use the biome item buffs of group members near you (on by default)
- `icons 24`: icon size on the items line (12-48)
- `items`: show or hide the third line, the icons of the items you carry that work right now
- `glow`: highlight the items in your bags and character sheet that work here (green), on your target (orange) or both (gold); on by default
- `debug`: print the raw values

## Where the data comes from
- Day / night and weather come straight from the game.
- The game has no biome API for addons, but its data files say where each biome item's bonus works: every biome
  buff is limited to a list of areas (SpellCastingRequirements -> AreaGroupMember -> AreaTable). WAIAWAY's biome
  table is generated from those lists, down to single rooms of a raid. A place also gets the biomes of the area
  around it (a town its zone's, a raid room its raid's). Creature subtypes have no such data; see below.
- The one place the game does show the biome: the buff of a biome item ("In a Snowy area, ..."). While you wear
  one, WAIAWAY shows the biome that buff proves and remembers it for that place, but only when the buff started
  there: a buff you bring along on a boat or a flight proves nothing about where you arrive (`/waiaway forget`
  clears what was learned). `/waiaway export` gives what your characters learned as text; send it in, and places
  that check out go into WAIAWAY for everyone.
- Inside dungeons and raids the game hides NPC identities from addons. WAIAWAY still shows the creature type
  there, and looks the NPC up by name for its subtypes when the name can be read.
  Items for a hidden target glow as "may work": the enemy types of that dungeon that fit the target's level and
  elite status (setting "Dungeons: guess the hidden target's type").

## Credits
WAIAWAY is built on data collected by others. Thank you:
- **Wowhead** ([wowhead.com/forever](https://www.wowhead.com/forever)): NPC types and levels from its Forever NPC
  tooltips, and its biome guide, which the first biome table was based on.
- **QuestieDB** ([github.com/Questie/QuestieDB](https://github.com/Questie/QuestieDB)): Forever NPC names, levels
  and zones, recorded in game by Questie players.
- **CMaNGOS classic-db** ([github.com/cmangos/classic-db](https://github.com/cmangos/classic-db), GPL-3.0): creature
  types, levels and ranks of the classic NPCs.
- **wago.tools** ([wago.tools](https://wago.tools)): the game's data files (biome area lists, zones, maps, creature
  labels, items).
- **Lay of the Land** by Ninsew (MIT): the spell IDs of the biome item buffs, and the first map IDs.
- **wowdev/wow-listfile** contributors ([github.com/wowdev/wow-listfile](https://github.com/wowdev/wow-listfile)):
  the model file names behind the model-based subtypes.
- **Warcraft Logs** ([forever.warcraftlogs.com](https://forever.warcraftlogs.com)) and the players who upload their
  logs: the public WoW: Forever reports from which item hits prove or rule out creature subtypes.

## Licence
GPL-3.0 (see LICENSE), because part of the NPC data comes from CMaNGOS under GPL-3.0.

