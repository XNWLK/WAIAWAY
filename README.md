# WAIAWAY (Where Am I And Who Are You)

A small WoW: Forever addon with two one-line bars you can drag anywhere:

1. **Where am I:** the biome(s) you are in (Forest, Marsh, Wasteland, Desert, Snowy, Mountainous, Haunted,
   Underground, City, Volcanic), day or night, and the weather (Clear, Rain, Snow, Sandstorm).
2. **Who are you:** your target's creature type (Beast, Undead, Humanoid...), its subtype(s) (Dinosaur, Murloc,
   Naga...), beast family, level and elite / rare / boss.

Hover a bar for details.

## Commands
`/waiaway` (or `/waw`):
- `lock` / `unlock`: lock the bars in place (click-through) or make them draggable again
- `reset`: put both bars back at the top of the screen
- `scale <0.5-3>`, `size <8-30>`: scale and font size
- `place`: show the zone name in front of the biomes
- `family`: show or hide the beast family
- `location` / `target`: show or hide a bar
- `test`: show the target bar without a target, so you can move it
- `debug`: print the raw values

## Where the data comes from
- Day / night and weather come straight from the game.
- The game has no biome or creature-subtype API, so WAIAWAY carries its own tables, based on Wowhead's
  datamined biome guide. If a place or creature shows the wrong thing, please report it.
- Inside dungeons and raids the game hides NPC identities from addons. WAIAWAY still shows the creature type
  there, but it can't look up subtypes.
