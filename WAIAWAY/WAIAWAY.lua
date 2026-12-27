--[[ WAIAWAY - Where Am I And Who Are You ]]--

-- Two small draggable lines:
--   1. where you are: biome(s), day or night, weather
--   2. who your target is: creature type, subtype(s) (Dinosaur, Murloc, Naga...), level, elite/rare
--
-- Where the data comes from (WoW: Forever client):
--   day/night  C_DateAndTime.IsDayTime() + event DIEL_CYCLE_CHANGED (the minimap's sun/moon uses the same)
--   weather    C_Weather.GetCurrentWeather() -> { type = Enum.WeatherType, intensity } + event WEATHER_CHANGED
--   biome      no API: own table (Biomes.lua), looked up by instance, subzone, uiMapID and zone name
--   type       UnitCreatureType / UnitCreatureFamily. In instances these are "secret" for NPCs: WAIAWAY can
--              still show the text (FontString:SetText accepts secrets) but can't look it up or color it.
--   subtype    no API: own table (Subtypes.lua) by NPC ID, then by name pattern

local ADDON, ns = ...

local DEFAULTS = {
	locked = false, -- lines can't be dragged and let clicks through
	scale = 1,
	fontSize = 13,
	showPlace = false, -- put the zone / subzone name in front of the biomes
	showFamily = true, -- beast family (Raptor, Wolf...) after the subtypes
	showLevel = true, -- the target's level
	showRank = true, -- the target's rank: Elite / Rare / Rare Elite / Boss
	showName = true, -- the target's name at the start of the target line (off: e.g. with the line above the target frame)
	showLocation = true,
	showTarget = true,
	showItems = true, -- third line: icons of the items you carry that work right now
	dungeonGuess = true, -- hidden dungeon targets: light up items for the types of the dungeon's enemies like it
	iconSize = 18, -- size of the icons on the items line (its own setting, not the font size)
	bgAlpha = 0, -- background opacity (the settings show it as transparency)
	minimap = {}, -- angle around the minimap, hide
	pos = {}, -- [bar key] = { point, relativePoint, x, y }
	seen = {}, -- [npcID] = what WAIAWAY saw when you targeted it, for the list window
	groupBuffs = true, -- also read the biome buffs of group members near you
	highlight = true, -- glow on the items in your bags and character sheet that work here / on your target
	learned = {}, -- ["Zone|Subzone"] = { [biome] = buff spell ID }: biomes a biome item's buff proved there
	learnedTimes = {}, -- ["Zone|Subzone"] = { [biome] = n }: how many times a buff that started there proved it
	learnedOld = {}, -- learned before 1.16 (a buff carried in, e.g. on a boat, counted too): not shown, only exported
}
local DEFAULT_POS = {
	location = { "TOP", "TOP", 0, -110 },
	target = { "TOP", "TOP", 0, -134 },
	items = { "TOP", "TOP", 0, -158 },
}

-- NPC IDs of players' pets and demons: the hunter pet, Imp, Felhunter, Voidwalker, Succubus, Incubus, Felguard,
-- Infernal, Doomguard (the enemy Voidwalker / Succubus Minions etc. have IDs of their own)
local PET_IDS = {
	[165189] = true, [416] = true, [417] = true, [1860] = true, [1863] = true, [185317] = true, [17252] = true,
	[89] = true, [11859] = true,
}

local db
local bars = {}
local ItemsTooltip -- set further down (line 3) -- location, target
local testMode = false -- target line shows a placeholder while there is no target, so it can be moved

local GRAY = "|cff8a8a8a"
local SEP = GRAY .. "  \194\183  |r" -- middle dot
local PAD_X, PAD_Y = 8, 4

local function Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cff6fbfffWAIAWAY|r " .. msg)
end

-- Midnight-style secret values: can be shown, never compared or used as table keys.
local issecretvalue = issecretvalue
-- (no == / ~= on a value before this check: comparing a secret is an error too)
local function IsSecret(v)
	if issecretvalue then return issecretvalue(v) and true or false end
	return false
end
local function Plain(v) -- v if it can be used normally, else nil
	if IsSecret(v) then return nil end
	return v
end

local function Colored(hex, text)
	return "|cff" .. hex .. text .. "|r"
end

---------------------------------------------------------------------------
-- Biomes
---------------------------------------------------------------------------

-- Biomes.lua rows already carry the biomes of the areas they sit in (row.biomes = own + parents'), so a lookup
-- only has to find the player's area: by subzone name (the client's language via C_Map.GetAreaInfo(areaID),
-- English as a fallback on English clients), kept to the current zone / instance because names repeat.
local byMap, byInstMap, byInst, byName, byLocal = {}, {}, {}, {}, {}
local indexed = false

local function AddTo(index, key, row)
	if not key or key == "" then return end
	index[key] = index[key] or {}
	table.insert(index[key], row)
end

local function BuildIndexes()
	if indexed then return end
	indexed = true
	for _, row in ipairs(ns.BIOME_ROWS) do
		local maps = row.maps or { row.map }
		for _, id in ipairs(maps) do
			-- zone maps for the open world; battleground maps (Darkspear Islands) for instances only
			local index = (row.kind == "inst" or row.kind == "room") and byInstMap or byMap
			if not index[id] then index[id] = row end
		end
		if row.instance then AddTo(byInst, row.instance, row) end
		AddTo(byName, row.name:lower(), row)
		if row.area and C_Map and C_Map.GetAreaInfo then
			local ok, localName = pcall(C_Map.GetAreaInfo, row.area)
			if ok and type(localName) == "string" then AddTo(byLocal, strtrim(localName), row) end
		end
	end
end

-- uiMapID and the maps it sits in, down to continent level
local function MapChain(mapID)
	local chain, guard = {}, 0
	while mapID and mapID ~= 0 and guard < 8 do
		guard = guard + 1
		chain[#chain + 1] = mapID
		local info = C_Map.GetMapInfo(mapID)
		local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
		if not info or (info.mapType and info.mapType < zoneType) then break end
		mapID = info.parentMapID
	end
	return chain
end

local function FirstOf(list, test)
	if not list then return nil end
	for _, row in ipairs(list) do
		if test(row) then return row end
	end
end

local IS_ENGLISH = (GetLocale() == "enUS" or GetLocale() == "enGB")

-- the first row called `name` that passes test
local function ByAnyName(name, test)
	if not name or name == "" then return nil end
	name = strtrim(name)
	return FirstOf(byLocal[name], test) or (IS_ENGLISH and FirstOf(byName[name:lower()], test)) or nil
end

local function InChain(chain, mapID)
	for _, id in ipairs(chain) do
		if id == mapID then return true end
	end
	return false
end

local function Location()
	local ctx = {}
	ctx.zone = GetRealZoneText and GetRealZoneText() or GetZoneText()
	ctx.subzone = GetSubZoneText()
	local instName, instType, _, _, _, _, _, instID = GetInstanceInfo()
	ctx.instName, ctx.instType, ctx.instID = instName, instType, instID
	ctx.mapID = C_Map.GetBestMapForUnit("player")
	ctx.chain = ctx.mapID and MapChain(ctx.mapID) or {}
	return ctx
end

local function AreaText(row) return row.area and (" " .. row.area) or "" end

-- open world: the zone row, by zone name (a zone without a map of its own, e.g. Blackrock Mountain or Gates of
-- Ahn'Qiraj, comes before the map it is drawn on), else by the uiMapID chain
local function ZoneRow(ctx)
	local function IsZone(row) return row.kind == "zone" or row.kind == "place" end
	-- the continent (8th return of GetInstanceInfo in the open world) first, as names repeat across maps
	local row = ByAnyName(ctx.zone, function(r) return IsZone(r) and (not r.continent or r.continent == ctx.instID) end)
		or ByAnyName(ctx.zone, IsZone)
	if row then return row, "zone" .. AreaText(row) end
	for _, id in ipairs(ctx.chain) do
		if byMap[id] then return byMap[id], "map " .. id .. " (area" .. AreaText(byMap[id]) .. ")" end
	end
end

-- row, how it was found
local function LookupBiome(ctx)
	BuildIndexes()
	-- (an instance map the table knows counts as inside even if the game calls it "none": the 8th return of
	-- GetInstanceInfo is the map ID either way, and open-world continents have no instance rows)
	if (ctx.instType and ctx.instType ~= "none") or (ctx.instID and byInst[ctx.instID]) then
		-- dungeons, raids, battlegrounds: their rooms and own areas only, never the zone outside
		local id = ctx.instID
		if id and byInst[id] then
			local function Here(kind) return function(r) return r.instance == id and r.kind == kind end end
			-- the room you are in (its biomes include the instance area's), else an own area of that name
			local row = ByAnyName(ctx.subzone, Here("room")) or ByAnyName(ctx.subzone, Here("inst"))
			if row then return row, (row.kind == "room" and "room" or "instance area") .. AreaText(row) end
			-- no subzone, or one not in the table: the instance's own area
			row = ByAnyName(ctx.zone, Here("inst")) or ByAnyName(ctx.instName, Here("inst"))
				or FirstOf(byInst[id], Here("inst"))
			if row then return row, "instance " .. id .. " area" .. AreaText(row) end
		end
		local row = ByAnyName(ctx.instName, function(r) return r.kind == "inst" or r.kind == "place" end)
		if row then return row, "instance name" .. AreaText(row) end
		-- an instance with its own map in the table (battlegrounds); the exact map only, never the zone around it
		row = ctx.mapID and byInstMap[ctx.mapID]
		if row then return row, "instance map " .. ctx.mapID end
		return nil, "instance not in table"
	end
	local zone, how = ZoneRow(ctx)
	-- a town / subzone of this zone (names repeat: Valanaar is only the one on Zephras Isle)
	local row = ByAnyName(ctx.subzone, function(r)
		if r.kind ~= "sub" and r.kind ~= "place" then return false end
		if zone and zone.area and r.zone then return r.zone == zone.area end
		if r.parentMap then return InChain(ctx.chain, r.parentMap) end
		return r.kind == "place"
	end)
	if row then return row, "subzone" .. AreaText(row) end
	if zone then return zone, how end
	return nil, "not in table"
end

-- Places a biome item's buff proved and that were confirmed by hand (Places.lua, made by tools/learned/collect.js
-- from what players' characters learned): { zone = area ID or instance = map ID, sub = area ID, biomes }. Matched
-- through the client's own names for those area IDs (C_Map.GetAreaInfo), so they work in every language.
local placeList, placeSource
local function AreaName(id)
	if not id then return "" end
	if not (C_Map and C_Map.GetAreaInfo) then return nil end
	local ok, name = pcall(C_Map.GetAreaInfo, id)
	return ok and type(name) == "string" and name ~= "" and name or nil
end
local function PlaceBiomes(ctx)
	if not placeList or placeSource ~= ns.BIOME_PLACES then
		placeList, placeSource = {}, ns.BIOME_PLACES
		for _, p in ipairs(ns.BIOME_PLACES or {}) do
			local entry = { biomes = p.biomes or {}, inst = p.instance, sub = AreaName(p.sub), name = p.name }
			if not p.instance then entry.zone = AreaName(p.zone) end
			if entry.sub and (entry.inst or entry.zone) then placeList[#placeList + 1] = entry end
		end
	end
	local inside = ctx.instType and ctx.instType ~= "none"
	local sub = ctx.subzone or ""
	local out, names = {}, {}
	for _, p in ipairs(placeList) do
		local match
		if p.inst then match = inside and ctx.instID == p.inst and sub == p.sub
		else match = not inside and ctx.zone == p.zone and sub == p.sub end
		if match then
			for _, id in ipairs(p.biomes) do out[#out + 1] = id end
			names[#names + 1] = p.name
		end
	end
	return out, names
end
ns.PlaceBiomes = PlaceBiomes

local function SortedBiomes(list)
	local out = {}
	for i, id in ipairs(list) do out[i] = id end
	table.sort(out, function(a, b)
		return (ns.BIOMES[a] and ns.BIOMES[a].order or 99) < (ns.BIOMES[b] and ns.BIOMES[b].order or 99)
	end)
	return out
end

---------------------------------------------------------------------------
-- Day / night and weather
---------------------------------------------------------------------------

local function IsDay()
	if C_DateAndTime and C_DateAndTime.IsDayTime then
		local ok, day = pcall(C_DateAndTime.IsDayTime)
		if ok and Plain(day) ~= nil then return day end
	end
	local hour = GetGameTime() -- fallback, hours are a guess
	return hour >= 6 and hour < 20
end

local WEATHER = {
	[0] = { "Clear", "F2E6A0" },
	[1] = { "Rain", "7FB2F0" },
	[2] = { "Snow", "E8F4FF" },
	[3] = { "Sandstorm", "D9B26F" },
	[4] = { "Misc. weather", "B0B0B0" },
}

local function Weather()
	if not (C_Weather and C_Weather.GetCurrentWeather) then return nil end
	local ok, info = pcall(C_Weather.GetCurrentWeather)
	if not ok or type(info) ~= "table" then return nil end
	return Plain(info.type), Plain(info.intensity)
end

local function WeatherText()
	local kind, intensity = Weather()
	if kind == nil then return nil end
	local w = WEATHER[kind] or { "Weather " .. tostring(kind), "B0B0B0" }
	local word = ""
	-- intensity range is not documented; this assumes 0..1 (check with /waiaway debug)
	if kind ~= 0 and type(intensity) == "number" and intensity > 0 and intensity <= 1 then
		if intensity < 0.34 then word = "Light " elseif intensity > 0.66 then word = "Heavy " end
	end
	return Colored(w[2], word .. w[1])
end

---------------------------------------------------------------------------
-- Items that care about the place or the target (Items.lua)
---------------------------------------------------------------------------

-- item wording -> the names WAIAWAY's own data uses for the same creatures
-- (empty now: Wolf and Dwarf have NPC data of their own; kept for future wording differences)
local ITEM_ALIASES = {}

local function ValueMatches(value, set)
	if set[value] then return true end
	local aliases = ITEM_ALIASES[value]
	if aliases then
		for name in pairs(aliases) do
			if set[name] then return true end
		end
	end
	return false
end

-- conds = { biome = { Forest = true }, time = { Night = true }, ... } -> matching items
local function MatchingItems(conds)
	local out = {}
	for _, item in ipairs(ns.ITEMS or {}) do
		local set = conds[item.kind]
		if set then
			for _, value in ipairs(item.values) do
				if ValueMatches(value, set) then
					out[#out + 1] = item
					break
				end
			end
		end
	end
	return out
end

local worn = {} -- [item entry] = true / false, cleared when your gear changes
local function IsWorn(item)
	if worn[item] ~= nil then return worn[item] end
	local result = false
	if C_Item and C_Item.IsEquippedItem then
		if item.items then
			local count = 0
			for _, id in ipairs(item.items) do
				local ok, on = pcall(C_Item.IsEquippedItem, id)
				if ok and Plain(on) then count = count + 1 end
			end
			result = count >= (item.need or 2)
		else
			local ok, on = pcall(C_Item.IsEquippedItem, item.id)
			result = ok and Plain(on) and true or false
		end
	end
	worn[item] = result
	return result
end

local function ItemIcon(item)
	local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item.id)
	return "|T" .. (icon or 134400) .. ":14:14:0:0:64:64:5:59:5:59|t"
end

-- icons of the matching items you wear, for the end of a line
local function WornIcons(items)
	local icons = {}
	for _, item in ipairs(items) do
		if IsWorn(item) then icons[#icons + 1] = ItemIcon(item) end
	end
	return table.concat(icons, "")
end

-- the most specific first: an item for this very zone matters more than one for every forest
local KIND_ORDER = { zone = 1, water = 2, time = 3, subtype = 4, type = 5, biome = 6 }

-- tooltip lines: worn items first (green), then the others (gray), at most `limit`
local function AddItemLines(items, title, limit)
	if #items == 0 then return end
	local sorted = {}
	for i, item in ipairs(items) do sorted[i] = item end
	table.sort(sorted, function(a, b)
		local ka, kb = KIND_ORDER[a.kind] or 9, KIND_ORDER[b.kind] or 9
		if ka ~= kb then return ka < kb end
		return a.name < b.name
	end)
	items = sorted
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(title)
	local shown = 0
	for pass = 1, 2 do
		for _, item in ipairs(items) do
			local on = IsWorn(item)
			if (pass == 1) == on and shown < limit then
				shown = shown + 1
				local r, g, b = 0.6, 0.6, 0.6
				if on then r, g, b = 0.3, 1, 0.3 end
				GameTooltip:AddDoubleLine(ItemIcon(item) .. " " .. item.name, item.effect, r, g, b, r, g, b)
			end
		end
	end
	if #items > shown then GameTooltip:AddLine("... and " .. (#items - shown) .. " more in /waiaway list", 0.5, 0.5, 0.5) end
end

ns.MatchingItems, ns.IsWornItem, ns.ItemIcon, ns.ITEM_ALIASES = MatchingItems, IsWorn, ItemIcon, ITEM_ALIASES

---------------------------------------------------------------------------
-- Bars
---------------------------------------------------------------------------

local fontPath = STANDARD_TEXT_FONT

local function SavePosition(bar)
	local point, _, relPoint, x, y = bar:GetPoint(1)
	db.pos[bar.key] = { point, relPoint, x, y }
end

local function PlaceBar(bar)
	local p = db.pos[bar.key] or DEFAULT_POS[bar.key]
	bar:ClearAllPoints()
	bar:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	bar:SetScale(db.scale)
end

local function ApplyLock(bar)
	bar:EnableMouse(not db.locked)
end

local function NewText(bar)
	local fs = bar:CreateFontString(nil, "OVERLAY")
	fs:SetFont(fontPath, db.fontSize, "")
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(0, 0, 0, 1)
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(false)
	return fs
end

local function CreateBar(key, count)
	local bar = CreateFrame("Frame", "WAIAWAY_" .. key, UIParent)
	bar.key = key
	bar:SetFrameStrata("MEDIUM")
	bar:SetClampedToScreen(true)
	if bar.SetDontSavePosition then bar:SetDontSavePosition(true) end -- WAIAWAYDB keeps the position
	bar:SetMovable(true)
	bar:RegisterForDrag("LeftButton")
	bar:SetScript("OnDragStart", function(self)
		if not db.locked then self:StartMoving() end
	end)
	bar:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		SavePosition(self)
	end)
	bar:SetScript("OnEnter", function(self)
		if self.ShowTooltip then self:ShowTooltip() end
	end)
	bar:SetScript("OnLeave", function() GameTooltip:Hide() end)

	bar.texts = {}
	for i = 1, count do
		local fs = NewText(bar)
		if i == 1 then
			fs:SetPoint("LEFT", bar, "LEFT", PAD_X, 0)
		else
			fs:SetPoint("LEFT", bar.texts[i - 1], "RIGHT", 0, 0)
		end
		bar.texts[i] = fs
	end
	-- background follows the text (also when the text is secret and can't be measured)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetColorTexture(0, 0, 0, db.bgAlpha)
	bg:SetPoint("TOPLEFT", bar.texts[1], "TOPLEFT", -PAD_X, PAD_Y)
	bg:SetPoint("BOTTOMRIGHT", bar.texts[count], "BOTTOMRIGHT", PAD_X, -PAD_Y)
	bar.bg = bg
	-- invisible fontstring, anchored only to the bar, used to measure text (see TextWidth)
	bar.ruler = NewText(bar)
	bar.ruler:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	bar.ruler:SetAlpha(0)

	PlaceBar(bar)
	ApplyLock(bar)
	bars[key] = bar
	return bar
end

-- size the bar (= the drag area) from the texts; secret texts can't be measured, so they get a guess
-- Measuring is done on a separate "ruler" fontstring: a fontstring placed after a secret text has a secret
-- position, and its size can come back secret too (in dungeons, where names and types are hidden). A secret
-- width can't be compared, so the bar would fail to size and vanish.
local function TextWidth(bar, text)
	bar.ruler:SetText(text or "")
	local width = bar.ruler:GetStringWidth()
	if IsSecret(width) or type(width) ~= "number" then
		width = #(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") * db.fontSize * 0.5
	end
	return width
end

local function SizeBar(bar, secretCount)
	local width = PAD_X * 2
	for _, fs in ipairs(bar.texts) do
		if not fs.secret then width = width + TextWidth(bar, fs.plain) end
	end
	width = width + (secretCount or 0) * 7 * db.fontSize
	bar:SetSize(math.max(width, 40), db.fontSize + PAD_Y * 2 + 2)
end

local function SetPart(bar, i, text, secret)
	local fs = bar.texts[i]
	if secret then
		fs.secret, fs.plain = true, nil
		fs:SetText(text) -- no tests on a secret value, not even "text or"
	else
		fs.secret, fs.plain = nil, text or ""
		fs:SetText(text or "")
	end
	fs:SetTextColor(1, 1, 1)
	return fs
end

---------------------------------------------------------------------------
-- Line 1: where am I
---------------------------------------------------------------------------

local lastLocation -- for the tooltip and /waiaway debug

---------------------------------------------------------------------------
-- Biomes the game proves: the buff of a biome item ("In a Snowy area, ...", Buffs.lua)
---------------------------------------------------------------------------

-- A buff is there: this place has that biome, whatever the table says. No buff proves nothing (the bonus may
-- need a mount, the item may be off), so it never removes a biome. A buff that disagrees with the table counts
-- only after a few seconds in one place, as it can lag behind a zone change. Then the place is remembered in
-- db.learned, but only when the buff STARTED there (or was on you when you logged in there): a buff you bring
-- along on a boat, a flight, through a loading screen or a /reload proves nothing about where you arrive (1.16;
-- the Menethil boat brought a Marsh buff to Stormwind Harbor). Dungeon rooms without a subzone name are shown
-- live but not remembered (rooms can differ).

local SETTLE = 5
local MAX_AURAS = 80
local live = { biomes = {} } -- key, biomes = { [biome] = buff name }
local placeKey, placeSince

-- "Zone|Subzone" or "i<instanceID>|Subzone", and whether it may be remembered
-- A dungeon room without a subzone name is keyed by its map floor and a patch of the map around you (a tenth
-- of the map each way), when the game tells addons your position there; otherwise it is not remembered.
local CELL = 10
local function PlaceKey(ctx)
	local inside = ctx.instType and ctx.instType ~= "none"
	local sub = ctx.subzone or ""
	local base = inside and ("i" .. tostring(ctx.instID)) or tostring(ctx.zone)
	if not inside or sub ~= "" then return base .. "|" .. sub, true end
	local map = ctx.mapID
	if map and C_Map and C_Map.GetPlayerMapPosition then
		local ok, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
		if ok and pos and not IsSecret(pos) then
			local okXY, x, y = pcall(pos.GetXY, pos)
			if okXY and Plain(x) and Plain(y) and (x > 0 or y > 0) then
				return string.format("%s|m%d:%d,%d", base, map, math.floor(x * CELL), math.floor(y * CELL)), true
			end
		end
	end
	return base .. "|", false
end

local function BiomesInText(text)
	text = " " .. text:lower()
	local phrase = text:match(" in an? ([%a%s,']-) area%f[%A]") or text:match("^ in an? ([%a%s']-),")
	if not phrase then return nil end
	local found, seen = {}, {}
	for word in phrase:gmatch("%a+") do
		local id = ns.BIOME_WORDS[word]
		if id and not seen[id] then
			seen[id] = true
			found[#found + 1] = id
		end
	end
	return #found > 0 and found or nil
end
ns.BiomesInBuffText = BiomesInText

local textCache = {} -- [spellID] = biomes from the buff's text, or false
local function BiomesOfBuff(index, spellID, unit)
	if ns.BIOME_BUFFS[spellID] then return ns.BIOME_BUFFS[spellID] end
	if not IS_ENGLISH then return nil end
	if textCache[spellID] ~= nil then return textCache[spellID] or nil end
	local getter = C_TooltipInfo and (C_TooltipInfo.GetUnitAura or C_TooltipInfo.GetUnitBuff)
	if not getter then return nil end
	local ok, data = pcall(getter, unit or "player", index, "HELPFUL")
	local line = ok and type(data) == "table" and data.lines and data.lines[2]
	local text = line and line.leftText
	if text == nil or IsSecret(text) or type(text) ~= "string" or text == "" then return nil end
	textCache[spellID] = BiomesInText(text) or false
	return textCache[spellID] or nil
end

-- { { name, spellID, biomes }, ... }, or nil while the game hides buffs (combat)
-- one unit's biome buffs into out; false if the game hides them
local function ReadUnitBuffs(unit, into, who)
	local get = C_UnitAuras.GetAuraDataByIndex
	local out = {}
	for i = 1, MAX_AURAS do
		local ok, aura = pcall(get, unit, i, "HELPFUL")
		if not ok or IsSecret(aura) then return false end
		if not aura then break end
		if IsSecret(aura.name) or IsSecret(aura.spellId) then return false end
		local biomes = aura.spellId and BiomesOfBuff(i, aura.spellId, unit)
		if biomes then
			local inst = Plain(aura.auraInstanceID)
			out[#out + 1] = { name = aura.name, spellID = aura.spellId, biomes = biomes, who = who,
				inst = type(inst) == "number" and inst or nil }
		end
	end
	for _, buff in ipairs(out) do into[#into + 1] = buff end
	return true
end

-- group members close enough to be in the same spot (within 40 yards, as far as the game says)
-- within 40 yards? Forever hides UnitInRange's answer from addons, so the distance is asked first; nil when the
-- game tells neither
local RANGE_SQ = 40 * 40
local function InRange(unit)
	if UnitDistanceSquared then
		local ok, distSq, checked = pcall(UnitDistanceSquared, unit)
		if ok and type(Plain(distSq)) == "number" and Plain(checked) ~= false and not IsSecret(checked) then
			return distSq <= RANGE_SQ
		end
	end
	if UnitInRange then
		local ok, inRange, checked = pcall(UnitInRange, unit)
		if ok and Plain(inRange) ~= nil and Plain(checked) ~= false and not IsSecret(checked) then
			return inRange == true
		end
	end
	return nil
end

local groupCache = {} -- [unit] = { who, buffs, at }: the last read of a member's biome buffs
local GROUP_BUDGET, GROUP_KEEP = 8, 15 -- keep: at least this long, longer when a big raid takes more checks to go round
ns.ClearGroupCache = function() wipe(groupCache) end

local function NearbyGroup()
	local units = {}
	local n = GetNumGroupMembers and GetNumGroupMembers() or 0
	if n == 0 then return units end
	local raid = IsInRaid and IsInRaid()
	for i = 1, raid and n or (n - 1) do
		local unit = raid and ("raid" .. i) or ("party" .. i)
		if UnitExists(unit) and not UnitIsUnit(unit, "player") then
			if InRange(unit) == true and Plain(UnitIsConnected(unit)) then
				units[#units + 1] = unit
			end
		end
	end
	return units
end

-- Where each biome buff started: origins[who] = { [aura instance ID or spell ID] = { born = place key, or false
-- when not known (it was already on at the first look after a /reload or a loading screen, or appeared after the
-- game had hidden the buffs while you moved, or a group member was not looked at for a while), counted = true
-- once it added to db.learnedTimes } }. who = "player" or "m:" .. a group member's name. A buff seen for the first
-- time while the last look at that person saw it missing started here, now.
local origins, missedRead, lastKey, lastAt = {}, {}, {}, {}
local freshLogin = false -- the first look after logging in: the game put the buffs on here
local MEMBER_GAP = 30 -- a member not looked at for longer may have come from anywhere
local function TrackOrigins(whoKey, list, key)
	local prev = origins[whoKey]
	local now = {}
	local fresh = prev and not missedRead[whoKey]
		and (whoKey == "player" or GetTime() - (lastAt[whoKey] or 0) <= MEMBER_GAP)
	for _, buff in ipairs(list) do
		local id = buff.inst or buff.spellID
		local entry = prev and prev[id]
		if not entry then
			local born = false
			if fresh then born = key
			elseif not prev and whoKey == "player" and freshLogin then born = key end
			entry = { born = born }
		end
		now[id] = entry
		buff.origin = entry
	end
	origins[whoKey] = now
	missedRead[whoKey], lastKey[whoKey], lastAt[whoKey] = nil, key, GetTime()
	if whoKey == "player" then freshLogin = false end
end
-- the game hid someone's buffs: a buff seen next may have started elsewhere, if you moved meanwhile
local function MissedRead(whoKey, key)
	if origins[whoKey] and lastKey[whoKey] ~= key then missedRead[whoKey] = true end
end
-- PLAYER_ENTERING_WORLD: a login (buffs put on here) or a loading screen / reload (buffs carried in)
ns.BuffsNewWorld = function(isLogin)
	wipe(origins)
	wipe(missedRead)
	wipe(lastKey)
	wipe(lastAt)
	freshLogin = isLogin == true
end

-- your biome buffs and those of group members near you: { { name, spellID, biomes, who, origin }, ... },
-- or nil while the game hides your own (combat)
local function ReadBiomeBuffs(key)
	if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
	local out = {}
	if not ReadUnitBuffs("player", out) then MissedRead("player", key); return nil end
	TrackOrigins("player", out, key)
	if db.groupBuffs then
		-- a big raid is read in turns: at most GROUP_BUDGET members a check, the longest unread first; the others count
		-- with what was read of them in the last GROUP_KEEP seconds (only while they are still near you)
		local now = GetTime()
		local units = NearbyGroup()
		table.sort(units, function(a, b)
			local ca, cb = groupCache[a], groupCache[b]
			return (ca and ca.at or -1) < (cb and cb.at or -1)
		end)
		local read = 0
		local keep = math.max(GROUP_KEEP, math.ceil(#units / GROUP_BUDGET) * 5 + 10)
		for _, unit in ipairs(units) do
			local who = Plain(UnitName(unit)) or unit
			local cached = groupCache[unit]
			if read < GROUP_BUDGET then
				read = read + 1
				local got = {}
				if ReadUnitBuffs(unit, got, who) then
					TrackOrigins("m:" .. who, got, key)
				else
					got = {} -- hidden for this one: nothing from it
					MissedRead("m:" .. who, key)
				end
				cached = { who = who, buffs = got, at = now }
				groupCache[unit] = cached
			end
			if cached and cached.who == who and now - cached.at <= keep then
				for _, buff in ipairs(cached.buffs) do out[#out + 1] = buff end
			end
		end
	end
	return out
end

local function SameKeys(a, b)
	for k in pairs(a) do if b[k] == nil then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end

local ScheduleCheck
local function CheckBuffs()
	local ctx = Location()
	local key, mayStore = PlaceKey(ctx)
	local now = GetTime()
	local moved = key ~= placeKey
	-- a step into the next patch of the same unnamed room is not a new place for the 5 s wait
	local function Room(k) return k and (k:gsub(":%d+,%d+$", "")) end
	if moved then
		if Room(key) ~= Room(placeKey) then placeSince = now end
		placeKey = key
	end
	local buffs = ReadBiomeBuffs(key)
	if not buffs then
		if not moved then
			-- hidden (combat): keep what we saw here, and look again later
			ScheduleCheck(SETTLE)
			return
		end
		buffs = {}
	end
	local row = LookupBiome(ctx)
	local known = {}
	for _, id in ipairs(row and row.biomes or {}) do known[id] = true end
	for _, id in ipairs((PlaceBiomes(ctx))) do known[id] = true end
	local settled = now - placeSince >= SETTLE
	local biomes = {}
	for _, buff in ipairs(buffs) do
		-- "In a Forest or Marsh area" does not say which of them it is
		if #buff.biomes == 1 then
			local id = buff.biomes[1]
			if known[id] or settled then
				biomes[id] = (buff.name or "a buff") .. (buff.who and (" on " .. buff.who) or "")
				local origin = buff.origin
				if not known[id] and mayStore and origin and origin.born == key and not origin.counted then
					origin.counted = true
					local times = db.learnedTimes[key] or {}
					db.learnedTimes[key] = times
					times[id] = (times[id] or 0) + 1
					local learned = db.learned[key] or {}
					db.learned[key] = learned
					if not learned[id] then
						learned[id] = buff.spellID
						local b = ns.BIOMES[id]
						Print("learned " .. Colored(b and b.color or "FFFFFF", b and b.name or id) .. " here from "
							.. (buff.who and (buff.who .. "'s ") or "your ") .. tostring(buff.name) .. " buff.")
					end
				end
			else
				ScheduleCheck(SETTLE - (now - placeSince) + 0.1)
			end
		end
	end
	local changed = live.key ~= key or not SameKeys(biomes, live.biomes)
	live = { key = key, biomes = biomes }
	if changed and ns.RefreshLocation then ns.RefreshLocation() end
end

-- one pending check per kind of delay: buffs and zone events come in bursts
local pendingChecks = {}
function ScheduleCheck(delay)
	local slot = delay > 1 and "late" or "soon"
	if pendingChecks[slot] then return end
	pendingChecks[slot] = true
	C_Timer.After(delay, function()
		pendingChecks[slot] = nil
		if ns.Safe then ns.Safe(CheckBuffs) else CheckBuffs() end
	end)
end

-- biomes the game proved here: [biome] = buff name (live) or "learned"
local function ProvenBiomes(ctx)
	local key = PlaceKey(ctx)
	local out = {}
	for id in pairs(db.learned[key] or {}) do
		if ns.BIOMES[id] then out[id] = "learned" end
	end
	if live.key == key then
		for id, name in pairs(live.biomes) do out[id] = name end
	end
	return out
end
ns.ProvenBiomes = ProvenBiomes

local function UpdateLocation()
	local bar = bars.location
	if not db.showLocation then
		bar:Hide()
		if ns.SetHighlight then ns.SetHighlight("location", nil) end
		return
	end
	local ctx = Location()
	local row, how = LookupBiome(ctx)
	ctx.row, ctx.how = row, how
	-- the table's biomes plus the ones a buff proved here
	local proven = ProvenBiomes(ctx)
	local biomes, have = {}, {}
	for _, id in ipairs(row and row.biomes or {}) do biomes[#biomes + 1] = id; have[id] = true end
	local placeBiomes, placeNames = PlaceBiomes(ctx)
	for _, id in ipairs(placeBiomes) do
		if not have[id] then biomes[#biomes + 1] = id; have[id] = true end
	end
	ctx.placeBiomes, ctx.placeNames = placeBiomes, placeNames
	for id in pairs(proven) do
		if not have[id] then biomes[#biomes + 1] = id; have[id] = true end
	end
	ctx.biomes, ctx.proven = biomes, proven

	local parts = {}
	if db.showPlace then
		local place = ctx.instType ~= "none" and ctx.instName or ctx.zone
		if ctx.subzone and ctx.subzone ~= "" and ctx.subzone ~= place then place = place .. ", " .. ctx.subzone end
		if place and place ~= "" then parts[#parts + 1] = Colored("FFFFFF", place) end
	end
	if #biomes == 0 and row then
		parts[#parts + 1] = GRAY .. "Biome " .. (row.note or "unknown") .. "|r"
	elseif #biomes > 0 then
		local names = {}
		for _, id in ipairs(SortedBiomes(biomes)) do
			local b = ns.BIOMES[id]
			if b then names[#names + 1] = Colored(b.color, b.name) end
		end
		parts[#parts + 1] = table.concat(names, GRAY .. " + |r")
	else
		parts[#parts + 1] = GRAY .. "Unknown biome|r"
	end
	local day = IsDay()
	ctx.day = day
	if day then
		parts[#parts + 1] = "|A:UI-HUD-Minimap-DayCycle:14:14|a " .. Colored("FFD966", "Day")
	else
		parts[#parts + 1] = "|A:UI-HUD-Minimap-NightCycle:14:14|a " .. Colored("9FB4FF", "Night")
	end
	local weather = WeatherText()
	if weather then parts[#parts + 1] = weather end

	local conds = { biome = {}, time = { [day and "Day" or "Night"] = true }, zone = {} }
	for _, id in ipairs(biomes) do
		if ns.BIOMES[id] then conds.biome[ns.BIOMES[id].name] = true end
	end
	for _, name in ipairs({ ctx.zone, ctx.subzone, ctx.instType ~= "none" and ctx.instName or nil }) do
		if name and name ~= "" then conds.zone[name] = true end
	end
	if IsSwimming and IsSwimming() then conds.water = { Water = true } end
	ctx.items = MatchingItems(conds)
	local icons = WornIcons(ctx.items)
	if icons ~= "" then parts[#parts + 1] = icons end

	SetPart(bar, 1, table.concat(parts, SEP))
	SizeBar(bar)
	lastLocation = ctx
	if ns.SetHighlight then ns.SetHighlight("location", ctx.items) end
	bar:Show()
end

local function LocationTooltip(bar)
	local ctx = lastLocation
	if not ctx then return end
	GameTooltip:SetOwner(bar, "ANCHOR_BOTTOM")
	GameTooltip:AddLine("Where am I")
	local place = ctx.instType ~= "none" and ctx.instName or ctx.zone
	GameTooltip:AddDoubleLine("Place", (place or "?") .. ((ctx.subzone and ctx.subzone ~= "") and (" / " .. ctx.subzone) or ""), 1, 0.82, 0, 1, 1, 1)
	if ctx.row then
		GameTooltip:AddDoubleLine("Biome entry", ctx.row.name .. " (" .. ctx.how .. ")", 1, 0.82, 0, 1, 1, 1)
	else
		GameTooltip:AddDoubleLine("Biome entry", "none (" .. ctx.how .. ")", 1, 0.82, 0, 0.6, 0.6, 0.6)
	end
	for _, id in ipairs(ctx.placeBiomes or {}) do
		local b = ns.BIOMES[id]
		GameTooltip:AddDoubleLine(b and b.name or id, "confirmed place (players' biome item buffs)", 1, 0.82, 0, 1, 1, 1)
	end
	for id, from in pairs(ctx.proven or {}) do
		local b = ns.BIOMES[id]
		GameTooltip:AddDoubleLine(b and b.name or id, from == "learned" and "seen here before (biome item buff)"
			or ("proven now by " .. tostring(from == true and "a buff" or from)), 1, 0.82, 0, 0.3, 1, 0.3)
	end
	local h, m = GetGameTime()
	GameTooltip:AddDoubleLine("Realm time", string.format("%02d:%02d (%s)", h, m, ctx.day and "day" or "night"), 1, 0.82, 0, 1, 1, 1)
	local kind, intensity = Weather()
	GameTooltip:AddDoubleLine("Weather", tostring(WEATHER[kind] and WEATHER[kind][1] or kind) .. ", intensity " .. tostring(intensity), 1, 0.82, 0, 1, 1, 1)
	AddItemLines(ctx.items or {}, "Items that work here (green = you wear it)", 12)
	if not db.locked then GameTooltip:AddLine("Drag to move, /waiaway lock to lock", 0.5, 0.5, 0.5) end
	GameTooltip:Show()
end

---------------------------------------------------------------------------
-- Line 2: who are you
---------------------------------------------------------------------------

-- C_CreatureInfo type IDs
local TYPE_COLORS = {
	[1] = "C69B6D", -- Beast
	[2] = "FF8C40", -- Dragonkin
	[3] = "E05050", -- Demon
	[4] = "5FD3E0", -- Elemental
	[5] = "B0A090", -- Giant
	[6] = "B48CFF", -- Undead
	[7] = "E8D3A8", -- Humanoid
	[8] = "A8C890", -- Critter
	[9] = "A8B8C8", -- Mechanical
	[10] = "A0A0A0", -- Not specified
}
local SUBTYPE_COLOR = "FFC864"
-- English names, for the types the list shows before you met one (items name them)
local TYPE_IDS = { Beast = 1, Dragonkin = 2, Demon = 3, Elemental = 4, Giant = 5, Undead = 6, Humanoid = 7, Critter = 8, Mechanical = 9 }

local CLASSIFICATION = {
	elite = "|cffffd100Elite|r",
	rareelite = "|cffc0c0ffRare Elite|r",
	rare = "|cffc0c0ffRare|r",
	worldboss = "|cffff6060Boss|r",
}

local lastTarget

local function NpcID(unit)
	if UnitCreatureID then
		local ok, id = pcall(UnitCreatureID, unit)
		if ok and Plain(id) then return id end
	end
	local guid = Plain(UnitGUID(unit))
	if not guid then return nil end
	local kind, _, _, _, _, id = strsplit("-", guid)
	if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

-- creature type id -> name, in the client's language when it can tell
local TYPE_NAMES_EN = { "Beast", "Dragonkin", "Demon", "Elemental", "Giant", "Undead", "Humanoid", "Critter", "Mechanical",
	"Not specified", "Totem", "Non-combat Pet", "Gas Cloud", "Wild Pet", "Aberration" }
local typeNames = {}
local function TypeName(id)
	if not id then return nil end
	if typeNames[id] == nil then
		local name
		if C_CreatureInfo and C_CreatureInfo.GetCreatureTypeInfo then
			local ok, info = pcall(C_CreatureInfo.GetCreatureTypeInfo, id)
			if ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "" then name = info.name end
		end
		typeNames[id] = name or TYPE_NAMES_EN[id] or false
	end
	return typeNames[id] or nil
end

-- an NPC by name, for when its ID is hidden (in dungeons): the one in this instance or zone if several share it
local byName
local function NpcIDByName(name)
	if not name or not ns.NPC_DB then return nil end
	if not byName then
		byName = {}
		for id, npc in pairs(ns.NPC_DB) do
			local list = byName[npc[1]]
			if not list then list = {}; byName[npc[1]] = list end
			list[#list + 1] = id
		end
	end
	local list = byName[name]
	if not list then return nil end
	if #list == 1 then return list[1] end
	local instName, instType = GetInstanceInfo()
	local here = (instType and instType ~= "none" and instName) or GetRealZoneText()
	local best
	for _, id in ipairs(list) do
		local z = ns.NPC_DB[id][6]
		if type(z) == "number" then z = { z } end
		for _, zi in ipairs(z or {}) do
			if ns.NPC_ZONES[zi] == here then return id end
		end
		if not best or id < best then best = id end
	end
	return best
end
ns.TypeName, ns.NpcIDByName = TypeName, NpcIDByName

-- subtypes for an NPC: list of { name, guessed }, where they came from (for the tooltip) or nil
-- the 3D model a unit uses (a FileDataID), read through an invisible model frame. The server decides subtypes
-- such as Dinosaur by itself, but a devilsaur model is a strong hint, even on an undead one. Models load in the
-- background: if it is not there yet, onLoaded runs once it is.
local modelByNpc = {} -- [npcID] = the last model seen for it (for the list window)
local modelByGuid = {} -- [GUID] = model: one spawn keeps its model (an NPC can spawn with several)
-- hidden PlayerModels that read a unit's 3D model: one for the target, one for mouseover / nameplates, so a
-- mouseover never takes over the target's pending load
local probes = {}
local function Probe(slot)
	local p = probes[slot]
	if p then return p end
	local frame = CreateFrame("PlayerModel", nil, UIParent)
	frame:SetSize(1, 1)
	frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10, 10)
	frame:SetAlpha(0)
	p = { frame = frame }
	frame:SetScript("OnModelLoaded", function()
		local okID, id = pcall(frame.GetModelFileID, frame)
		id = okID and Plain(id) or nil
		local npc, cb, guid = p.npc, p.cb, p.guid
		p.npc, p.cb, p.guid = nil, nil, nil
		if type(id) ~= "number" or id == 0 then return end
		if guid then modelByGuid[guid] = id end
		if npc then
			modelByNpc[npc] = id
			if db.seen[npc] and db.seen[npc].m ~= id then
				db.seen[npc].m = id
				if ns.ListSeenChanged then ns.ListSeenChanged() end
			end
		end
		if cb then cb() end
	end)
	probes[slot] = p
	return p
end

local function ModelOf(unit, npcID, onLoaded)
	if not ns.SUBTYPE_BY_MODEL then return nil end
	local guid = Plain(UnitGUID(unit))
	if guid and modelByGuid[guid] then return modelByGuid[guid] end
	local p = Probe(unit == "target" and "target" or "other")
	local frame = p.frame
	-- cleared first: right after SetUnit the frame can still answer with the previous unit's model
	pcall(frame.ClearModel, frame)
	if not pcall(frame.SetUnit, frame, unit) then return nil end
	local okID, id = pcall(frame.GetModelFileID, frame)
	id = okID and Plain(id) or nil
	if type(id) ~= "number" or id == 0 then
		p.npc, p.cb, p.guid = npcID, onLoaded, guid
		return nil
	end
	p.npc, p.cb, p.guid = nil, nil, nil -- answered at once: nothing is waiting any more
	if guid then modelByGuid[guid] = id end
	if npcID then modelByNpc[npcID] = id end
	return id
end

-- player-race subtypes a model can suggest; only for humanoids and undead (a dragon in elf form is no elf)
local RACE_SUBTYPES = { Elf = true, Dwarf = true, Orc = true, Gnome = true, Troll = true, Human = true, Tauren = true,
	Goblin = true, Worgen = true }

local function Subtypes(npcID, name, model, typeID)
	local found, seen, from = {}, {}, {}
	-- subtypes a combat log proved this NPC does not have: never guessed
	local denied = npcID and ns.SUBTYPE_NOT_BY_NPC and ns.SUBTYPE_NOT_BY_NPC[npcID]
	if denied then for _, s in ipairs(denied) do seen[s] = true end end
	local function Add(list, guessed, source)
		local any = false
		for _, s in ipairs(list) do
			if not seen[s] then
				any = true
				seen[s] = true
				found[#found + 1] = { s, guessed }
			end
		end
		if any then from[#from + 1] = source end
	end
	if npcID then
		local label = ns.SUBTYPE_BY_NPC and ns.SUBTYPE_BY_NPC[npcID]
		if label then Add(label, false, "game data") end
		local guess = ns.SUBTYPE_GUESS_BY_NPC and ns.SUBTYPE_GUESS_BY_NPC[npcID]
		if guess then Add(guess, false, "list (guessed from name)") end
	end
	-- the model only when the lists know nothing: coyotes share the wolf model, beetles the silithid one...
	-- (the one you saw, else the one the NPC list has for classic NPCs)
	if not model and npcID and ns.NPC_DB and ns.NPC_DB[npcID] then model = ns.NPC_DB[npcID][7] end
	local byModel = #found == 0 and model and ns.SUBTYPE_BY_MODEL and ns.SUBTYPE_BY_MODEL[model]
	if byModel then
		typeID = typeID or (npcID and ns.NPC_DB and ns.NPC_DB[npcID] and ns.NPC_DB[npcID][2])
		local raceOK = not typeID or typeID == 6 or typeID == 7
		local new = {}
		for _, sub in ipairs(byModel) do
			if not seen[sub] and (raceOK or not RACE_SUBTYPES[sub]) then new[#new + 1] = sub end
		end
		if #new > 0 then Add(new, true, "its 3D model (guess, shown with ?)") end
	end
	if #found == 0 and name and ns.SUBTYPE_PATTERNS then
		local lower = name:lower()
		local hits = {}
		for _, p in ipairs(ns.SUBTYPE_PATTERNS) do
			if lower:find(p[1]) then hits[#hits + 1] = p[2] end
		end
		if #hits > 0 then Add(hits, true, "name pattern (guess, shown with ?)") end
	end
	if #found == 0 then return nil end
	return found, table.concat(from, " + ")
end

-- remember an NPC for the list window: the one you target, mouse over or see a nameplate of. Only what can be
-- read (nothing in instances, where the identity is hidden); a known level range only grows.
local function RememberUnit(unit)
	if not UnitExists(unit) or Plain(UnitIsPlayer(unit)) ~= false then return end
	-- pets, demons, totems and other things a player controls are no creatures you met
	if UnitPlayerControlled and Plain(UnitPlayerControlled(unit)) ~= false then return end
	local npcID = NpcID(unit)
	local name = Plain(UnitName(unit))
	local typeName, typeID = UnitCreatureType(unit)
	if npcID and PET_IDS[npcID] then return end
	if not npcID or not name or IsSecret(typeName) or not typeName then return end
	local level = Plain(UnitLevel(unit))
	local class = Plain(UnitClassification(unit))
	local family = Plain((UnitCreatureFamily(unit)))
	-- the model too, for what you target or mouse over (not every nameplate: loading models costs time)
	-- (the target is probed by the target line itself, with its refresh)
	if unit == "mouseover" and not (db.seen[npcID] and db.seen[npcID].m) then ModelOf(unit, npcID) end
	local zone = GetRealZoneText and GetRealZoneText() or GetZoneText()
	local instName, instType = GetInstanceInfo()
	if instType and instType ~= "none" and instName then zone = instName end
	local old = db.seen[npcID]
	local minLevel, maxLevel = level, level
	if old then
		if not level or level <= 0 then
			minLevel, maxLevel = old.lo or level, old.hi or level
		elseif old.lo and old.lo > 0 then
			minLevel, maxLevel = math.min(old.lo, level), math.max(old.hi or level, level)
		end
	end
	db.seen[npcID] = {
		n = name, t = typeName, tid = Plain(typeID), f = family,
		lo = minLevel, hi = maxLevel, c = class or nil, z = zone, sz = GetSubZoneText(),
		m = modelByNpc[npcID] or (old and old.m) or nil,
	}
	if not old and ns.ListSeenChanged then ns.ListSeenChanged() end
end

-- the target again once its model has loaded (set up below, next to RefreshTarget)
-- (once per target, so a model that never reports back cannot keep the line refreshing)
local modelRetried = false
local function RefreshTargetLater()
	if modelRetried then return end
	modelRetried = true
	if ns.RefreshTarget then ns.RefreshTarget() end
end

-- the creature type a 3D model belongs to, when every NPC known to use it has the same type (the built-in list's
-- models plus the ones you met): for dungeons, where the type itself is hidden but the model may not be
local typeByModel
local function TypeByModel(model)
	if not model then return nil end
	if not typeByModel then
		local types = {}
		local function Add(m, tid)
			if type(m) ~= "number" or type(tid) ~= "number" or tid == 10 then return end
			local t = types[m]
			if t == nil then types[m] = tid elseif t ~= tid then types[m] = false end
		end
		for _, npc in pairs(ns.NPC_DB or {}) do Add(npc[7], npc[2]) end
		for _, seen in pairs(db.seen) do Add(seen.m, seen.tid) end
		typeByModel = types
	end
	local tid = typeByModel[model]
	if tid == nil then
		-- a model met since the map was built
		for _, seen in pairs(db.seen) do
			if seen.m == model and type(seen.tid) == "number" then return seen.tid end
		end
	end
	return tid or nil
end

-- every creature type and subtype among the NPCs the built-in list has for this dungeon: the last resort when
-- the game hides your target there (the glow then marks what MAY work on it)
local dungeonCache = {}
-- level / elite: the hidden target's own level and classification when the game shows them (plain numbers):
-- only the dungeon's NPCs that fit them count (level within 2, elite or not); none fit -> the whole dungeon
local ELITE_CLASS = { elite = true, worldboss = true, rareelite = true }
local function DungeonKinds(instName, level, classification)
	if not instName or not ns.NPC_ZONES then return nil end
	if type(level) ~= "number" or level <= 0 then level = nil end
	local elite = level and classification and ELITE_CLASS[classification] or nil
	if level and classification and not elite then elite = false end
	local key = instName .. "|" .. tostring(level) .. "|" .. tostring(elite)
	if dungeonCache[key] ~= nil then return dungeonCache[key] or nil end
	if level then
		local function Fits(npc)
			local low, high = npc[3] or 0, npc[4] or npc[3] or 0
			if level < low - 2 or level > high + 2 then return false end
			if elite ~= nil then
				local npcElite = npc[5] == 1 or npc[5] == 3 or npc[5] == 4
				if npcElite ~= elite then return false end
			end
			return true
		end
		local narrowed = ns.DungeonKindsWhere(instName, Fits)
		if narrowed then
			narrowed.narrowed = true
			dungeonCache[key] = narrowed
			return narrowed
		end
	end
	local all = ns.DungeonKindsWhere(instName)
	dungeonCache[key] = all or false
	return all
end

function ns.DungeonKindsWhere(instName, fits)
	local index
	for i, zone in pairs(ns.NPC_ZONES) do if zone == instName then index = i end end
	local kinds = index and { types = {}, subtypes = {}, typeList = {} } or false
	if index then
		for id, npc in pairs(ns.NPC_DB or {}) do
			local z = npc[6]
			local here = z == index
			if type(z) == "table" then for _, zi in ipairs(z) do if zi == index then here = true end end end
			if here and npc[2] ~= 8 and npc[2] ~= 10 and npc[2] ~= 12 and npc[2] ~= 14 and npc[2] ~= 11 -- no critters, pets, totems
				and (not fits or fits(npc)) then
				local name = TypeName(npc[2])
				if name and not kinds.types[name] then
					kinds.types[name] = true
					kinds.typeList[#kinds.typeList + 1] = name
				end
				for _, sub in ipairs(Subtypes(id, npc[1], npc[7]) or {}) do
					if not sub[2] then kinds.subtypes[sub[1]] = true end -- known ones only, no guesses
				end
			end
		end
		table.sort(kinds.typeList)
		if #kinds.typeList == 0 then kinds = false end
	end
	return kinds or nil
end

-- "this dungeon has Humanoid, Undead", or with the level / elite fit "enemies like it here are Demon, Elemental"
local function DungeonPhrase(info)
	return (info.narrowed and "enemies like it here are " or "this dungeon has ") .. tostring(info.dungeonTypes)
end

local function UpdateTarget()
	local bar = bars.target
	local unit = "target"
	if not db.showTarget then
		bar:Hide()
		if ns.SetHighlight then ns.SetHighlight("target", nil) end
		return
	end
	if not UnitExists(unit) then
		lastTarget = nil
		if ns.SetHighlight then ns.SetHighlight("target", nil) end
		if testMode then
			SetPart(bar, 1, "Target line")
			SetPart(bar, 2, SEP .. GRAY .. "drag me|r")
			SetPart(bar, 3, ""); SetPart(bar, 4, "")
			SizeBar(bar)
			bar:Show()
		else
			bar:Hide()
		end
		return
	end

	local info = { secret = {} }
	local secretCount = 0

	-- 1: name, colored by reaction
	local name = UnitName(unit)
	local nameFs
	if db.showName then
		nameFs = SetPart(bar, 1, name, IsSecret(name))
		if IsSecret(name) then secretCount = secretCount + 1; info.secret.name = true end
	else
		nameFs = SetPart(bar, 1, "")
	end
	local isPlayer = Plain(UnitIsPlayer(unit))
	local reaction = Plain(UnitReaction(unit, "player"))
	if isPlayer then
		local _, classFile = UnitClass(unit)
		classFile = Plain(classFile)
		local c = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
		if c then nameFs:SetTextColor(c.r, c.g, c.b) end
	elseif reaction then
		if reaction <= 3 then nameFs:SetTextColor(1, 0.35, 0.3)
		elseif reaction == 4 then nameFs:SetTextColor(1, 0.9, 0.3)
		else nameFs:SetTextColor(0.4, 1, 0.4) end
	end

	-- 2: separator, 3: creature type (may be secret), 4: everything we can work out ourselves
	SetPart(bar, 2, db.showName and SEP or "")
	local rest = {}
	if isPlayer then
		local race = UnitRace(unit)
		local _, classFile = UnitClass(unit)
		local className = UnitClass(unit)
		if IsSecret(race) then
			SetPart(bar, 3, race, true); secretCount = secretCount + 1; info.secret.race = true
		else
			SetPart(bar, 3, Colored(TYPE_COLORS[7], "Humanoid") .. (race and (GRAY .. " \194\183 |r" .. Colored(SUBTYPE_COLOR, race)) or ""))
		end
		if Plain(className) then rest[#rest + 1] = Plain(className) end
		info.player, info.race, info.class = true, Plain(race), Plain(classFile)
		-- item effects against creature types and subtypes do not work on players
		info.items = {}
	else
		local typeName, typeID = UnitCreatureType(unit)
		if IsSecret(typeName) then
			SetPart(bar, 3, typeName, true); secretCount = secretCount + 1; info.secret.type = true
			-- the type itself is hidden here (dungeons), but the name may not be: look the NPC up by name
			local npcID = NpcIDByName(Plain(name))
			local model = ModelOf(unit, npcID, RefreshTargetLater)
			info.model = model
			local modelType = not npcID and TypeName(TypeByModel(model)) or nil
			info.modelType = modelType
			if npcID or model then
				local npc = npcID and ns.NPC_DB[npcID] or {}
				local subs, how = Subtypes(npcID, npc[1], model)
				local known = TypeName(npc[2]) or modelType
				info.npcID, info.subHow, info.byName = npcID, how, true
				local subSet, extra = {}, {}
				for _, s in ipairs(subs or {}) do
					subSet[s[1]] = true
					if s[1] ~= known then extra[#extra + 1] = Colored(SUBTYPE_COLOR, s[1] .. (s[2] and "?" or "")) end
				end
				info.items = MatchingItems({ type = known and { [known] = true } or {}, subtype = subSet })
				-- known = a type, or a subtype that is no guess; guessed ones (shown with ?) still add the dungeon's kinds
				local sure = known ~= nil
				for _, s in ipairs(subs or {}) do if not s[2] then sure = true end end
				info.known, info.subSet = sure, subSet
				if #extra > 0 then rest[#rest + 1] = table.concat(extra, GRAY .. " \194\183 |r") end
			end
			-- nothing worked out: what this dungeon's enemies are
			if not info.known then
				local instName, instType = GetInstanceInfo()
				local kinds = db.dungeonGuess ~= false and (instType == "party" or instType == "raid")
					and DungeonKinds(instName, Plain(UnitLevel(unit)), Plain(UnitClassification(unit)))
				if kinds then
					local subtypes = {}
					for k in pairs(kinds.subtypes) do subtypes[k] = true end
					for k in pairs(info.subSet or {}) do subtypes[k] = true end
					info.items = MatchingItems({ type = kinds.types, subtype = subtypes })
					info.maybe, info.dungeonTypes = true, table.concat(kinds.typeList, ", ")
					info.narrowed = kinds.narrowed
				end
			end
		else
			typeID = Plain(typeID)
			local text = typeName and typeName ~= "" and Colored(TYPE_COLORS[typeID] or "FFFFFF", typeName) or (GRAY .. "No type|r")
			-- subtypes (own table) and family
			local npcID = NpcID(unit) or NpcIDByName(Plain(name))
			local model = ModelOf(unit, npcID, RefreshTargetLater)
			info.model = model
			local subs, how = Subtypes(npcID, Plain(name), model, typeID)
			info.npcID, info.typeName, info.typeID, info.subHow = npcID, typeName, typeID, how
			local subSet = {}
			for _, s in ipairs(subs or {}) do subSet[s[1]] = true end
			info.items = MatchingItems({ type = typeName and { [typeName] = true } or {}, subtype = subSet })
			local extra = {}
			if subs then
				for _, s in ipairs(subs) do
					if s[1] ~= typeName then extra[#extra + 1] = Colored(SUBTYPE_COLOR, s[1] .. (s[2] and "?" or "")) end
				end
			end
			if db.showFamily then
				local family = Plain((UnitCreatureFamily(unit)))
				info.family = family
				local dupe = family == nil
				if subs and family then
					for _, s in ipairs(subs) do if s[1] == family then dupe = true end end
				end
				if not dupe then extra[#extra + 1] = GRAY .. family .. "|r" end
			end
			if #extra > 0 then text = text .. GRAY .. " \194\183 |r" .. table.concat(extra, GRAY .. " \194\183 |r") end
			SetPart(bar, 3, text)
		end
	end

	local level = Plain(UnitLevel(unit))
	local levelText = level and (level < 0 and "??" or tostring(level))
	local class = not isPlayer and Plain(UnitClassification(unit))
	local tail = db.showLevel and levelText or ""
	if db.showRank ~= false and class and CLASSIFICATION[class] then tail = (tail ~= "" and (tail .. " ") or "") .. CLASSIFICATION[class] end
	if tail ~= "" then rest[#rest + 1] = tail end
	local icons = info.items and WornIcons(info.items) or ""
	if icons ~= "" then rest[#rest + 1] = icons end
	SetPart(bar, 4, #rest > 0 and (SEP .. table.concat(rest, " ")) or "")

	SizeBar(bar, secretCount)
	lastTarget = info
	-- the glow in bags and on the character sheet: only for an NPC you can attack
	if ns.SetHighlight then
		local enemy = isPlayer == false and Plain(UnitCanAttack("player", unit)) == true
		if not enemy and info.secret.type then
			-- in a dungeon that hides the target, an answer the game hides counts as an enemy, as long as it is not
			-- one of your group
			local rawPlayer, rawAttack = UnitIsPlayer(unit), UnitCanAttack("player", unit)
			local _, instType = GetInstanceInfo()
			local pve = instType == "party" or instType == "raid"
			local mine = Plain(UnitInParty(unit)) == true or Plain(UnitInRaid(unit)) ~= nil
			enemy = pve and not mine and (IsSecret(rawPlayer) or rawPlayer == false)
				and (IsSecret(rawAttack) or rawAttack == true)
		end
		ns.SetHighlight("target", enemy and info.items or nil, info.maybe and DungeonPhrase(info) or nil)
	end

	-- remember the NPC for the list window (only what could be read: nothing in instances where it is hidden)
	if not isPlayer then RememberUnit(unit) end
	bar:Show()
end

-- shared with the list window (List.lua)
ns.Colored, ns.SortedBiomes, ns.Subtypes = Colored, SortedBiomes, Subtypes
ns.TYPE_COLORS, ns.SUBTYPE_COLOR, ns.CLASSIFICATION, ns.GRAY = TYPE_COLORS, SUBTYPE_COLOR, CLASSIFICATION, GRAY
ns.TYPE_IDS = TYPE_IDS
ns.GetDB = function() return db end
ns.BuildBiomeIndexes = BuildIndexes

local function TargetTooltip(bar)
	local info = lastTarget
	GameTooltip:SetOwner(bar, "ANCHOR_BOTTOM")
	GameTooltip:AddLine("Who are you")
	if info then
		if info.player then
			GameTooltip:AddLine("Player: race and class", 1, 1, 1)
		else
			GameTooltip:AddDoubleLine("NPC ID", tostring(info.npcID or "hidden"), 1, 0.82, 0, 1, 1, 1)
			if info.typeName then GameTooltip:AddDoubleLine("Type", tostring(info.typeName) .. " (" .. tostring(info.typeID) .. ")", 1, 0.82, 0, 1, 1, 1) end
			GameTooltip:AddDoubleLine("Subtype from", info.subHow or "none known", 1, 0.82, 0, 1, 1, 1)
			if info.model then GameTooltip:AddDoubleLine("Model file", tostring(info.model), 1, 0.82, 0, 0.7, 0.7, 0.7) end
			if info.family then GameTooltip:AddDoubleLine("Family", info.family, 1, 0.82, 0, 1, 1, 1) end
		end
		AddItemLines(info.items or {}, info.maybe
			and ("Items that may work on this target: " .. DungeonPhrase(info) .. " (green = you wear it)")
			or "Items that work on this target (green = you wear it)", 12)
		if next(info.secret) then
			GameTooltip:AddLine("Some of this is hidden by the game here (instance): shown as-is; subtypes are looked up by name or model where possible.", 0.6, 0.6, 0.6, true)
		end
	end
	if not db.locked then GameTooltip:AddLine("Drag to move, /waiaway lock to lock", 0.5, 0.5, 0.5) end
	GameTooltip:Show()
end

---------------------------------------------------------------------------
-- Updates and events
---------------------------------------------------------------------------

-- never let one bad value spam errors: drop errors about secret values, report others once
local reported = {}
local function Safe(fn)
	local ok, err = xpcall(fn, function(e) return tostring(e) end)
	if not ok then
		if err:find("secret") then
			ns.lastSecretError = err -- shown by /waiaway debug
		elseif not reported[err] then
			reported[err] = true
			Print("error: " .. err)
		end
	end
	return ok
end

local function RefreshLocation() Safe(UpdateLocation) end
ns.Safe, ns.RefreshLocation = Safe, RefreshLocation
-- if the target line fails half way (a hidden value somewhere unexpected), show the name alone
-- rather than the last target's details
local function RefreshTarget()
	if Safe(UpdateTarget) then return end
	if ns.SetHighlight then ns.SetHighlight("target", nil) end
	local bar = bars.target
	local ok = pcall(function()
		local name = UnitName("target")
		SetPart(bar, 1, name, IsSecret(name))
		for i = 2, #bar.texts do SetPart(bar, i, "") end
		SizeBar(bar, IsSecret(name) and 1 or 0)
		bar:Show()
	end)
	if not ok then bar:Hide() end
end
ns.RefreshTarget = RefreshTarget

local frame = CreateFrame("Frame")
local LOCATION_EVENTS = {
	"PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
	"DIEL_CYCLE_CHANGED", "WEATHER_CHANGED",
}
local GEAR_EVENTS = { PLAYER_EQUIPMENT_CHANGED = true }
local LEARN_EVENTS = { UPDATE_MOUSEOVER_UNIT = "mouseover", NAME_PLATE_UNIT_ADDED = true }
local TARGET_EVENTS = { "PLAYER_TARGET_CHANGED", "UNIT_CLASSIFICATION_CHANGED", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION" }
local isLocationEvent = {}
for _, e in ipairs(LOCATION_EVENTS) do isLocationEvent[e] = true end

local function Setup()
	WAIAWAYDB = WAIAWAYDB or {}
	db = WAIAWAYDB
	for k, v in pairs(DEFAULTS) do
		if db[k] == nil then db[k] = type(v) == "table" and {} or v end
	end
	-- players' pets that older versions saved as creatures you met (and that the outside NPC lists carry under
	-- the names players gave them)
	if not db.modelsChecked then
		for _, seen in pairs(db.seen) do seen.m = nil end -- read again with the fixed probe (v1.10)
		db.modelsChecked = 1
	end
	-- 1.16: only a buff that starts in a place proves it. What older versions learned may come from a buff carried
	-- in (the boat from Menethil Harbor brought a Marsh buff to Stormwind Harbor): kept aside for /waiaway export
	if db.learnRule ~= 2 then
		for key, biomes in pairs(db.learned) do
			local old = db.learnedOld[key] or {}
			db.learnedOld[key] = old
			for id, spell in pairs(biomes) do old[id] = old[id] or spell end
		end
		wipe(db.learned)
		db.learnRule = 2
	end
	for id in pairs(PET_IDS) do
		db.seen[id] = nil
		if ns.NPC_DB then ns.NPC_DB[id] = nil end
	end
	if GameFontHighlight and GameFontHighlight.GetFont then
		fontPath = GameFontHighlight:GetFont() or fontPath
	end
	CreateBar("location", 1).ShowTooltip = LocationTooltip
	CreateBar("target", 4).ShowTooltip = TargetTooltip
	CreateBar("items", 1).ShowTooltip = ItemsTooltip
	if db.minimap.angle == nil then db.minimap.angle = 200 end
	if ns.CreateMinimapButton then ns.CreateMinimapButton() end

	for _, e in ipairs(LOCATION_EVENTS) do pcall(frame.RegisterEvent, frame, e) end
	for _, e in ipairs(TARGET_EVENTS) do pcall(frame.RegisterEvent, frame, e) end
	for e in pairs(GEAR_EVENTS) do pcall(frame.RegisterEvent, frame, e) end
	for e in pairs(LEARN_EVENTS) do pcall(frame.RegisterEvent, frame, e) end
	pcall(frame.RegisterUnitEvent, frame, "UNIT_AURA", "player")
	pcall(frame.RegisterEvent, frame, "PLAYER_REGEN_ENABLED")
	pcall(frame.RegisterEvent, frame, "GROUP_ROSTER_UPDATE")
	-- safety net for anything without an event (subzones you walk into, day/night on older clients, group
	-- members' buffs and range, steps into the next patch of an unnamed room)
	C_Timer.NewTicker(5, function()
		RefreshLocation()
		ScheduleCheck(0.4)
	end)
	RefreshLocation()
	RefreshTarget()
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 == ADDON then
			frame:UnregisterEvent("ADDON_LOADED")
			Setup()
		end
	elseif isLocationEvent[event] then
		if event == "PLAYER_ENTERING_WORLD" then
			wipe(worn)
			if ns.BuffsNewWorld then ns.BuffsNewWorld(arg1) end
		end
		RefreshLocation()
		ScheduleCheck(0.4)
	elseif event == "UNIT_AURA" then
		if arg1 == "player" then ScheduleCheck(0.4) end
	elseif event == "GROUP_ROSTER_UPDATE" then
		ns.ClearGroupCache() -- unit tokens now point at other people
		ScheduleCheck(0.4)
	elseif event == "PLAYER_REGEN_ENABLED" then
		ScheduleCheck(0.4) -- buffs can be read again after combat
	elseif LEARN_EVENTS[event] then
		local unit = LEARN_EVENTS[event]
		if unit == true then unit = arg1 end
		if type(unit) == "string" then Safe(function() RememberUnit(unit) end) end
	elseif GEAR_EVENTS[event] then
		wipe(worn)
		RefreshLocation()
		RefreshTarget()
		if ns.ListSeenChanged then ns.ListSeenChanged() end
	elseif event == "PLAYER_TARGET_CHANGED" or arg1 == "target" then
		if event == "PLAYER_TARGET_CHANGED" then modelRetried = false end
		RefreshTarget()
	end
end)

---------------------------------------------------------------------------
-- /waiaway
---------------------------------------------------------------------------

local function RefreshFonts()
	for _, bar in pairs(bars) do
		for _, fs in ipairs(bar.texts) do fs:SetFont(fontPath, db.fontSize, "") end
		bar.ruler:SetFont(fontPath, db.fontSize, "")
	end
end

---------------------------------------------------------------------------
-- Line 3: your items that work right now
---------------------------------------------------------------------------
local ITEM_KIND_COLORS = { location = "4DFF59", target = "FF8026", both = "FFD933" }
local ITEM_KIND_WORDS = { location = "here", target = "on your target", both = "here and on your target" }

local function UpdateItemsBar()
	local bar = bars.items
	if not bar then return end
	if not db.showItems then bar:Hide(); return end
	local list = ns.OwnedMatches and ns.OwnedMatches() or {}
	if #list == 0 then
		if testMode then
			SetPart(bar, 1, "Items line" .. SEP .. GRAY .. "drag me|r")
			SizeBar(bar)
			bar:Show()
		else
			bar:Hide()
		end
		return
	end
	local size = db.iconSize or 18
	local icons = {}
	for _, m in ipairs(list) do
		local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(m.id)
		icons[#icons + 1] = "|T" .. (icon or 134400) .. ":" .. size .. ":" .. size .. ":0:0:64:64:5:59:5:59|t"
	end
	SetPart(bar, 1, table.concat(icons, " "))
	SizeBar(bar)
	bar:SetHeight(math.max(db.fontSize, size) + PAD_Y * 2 + 2)
	bar:Show()
end
local function RefreshItemsBar() Safe(UpdateItemsBar) end
ns.OnMatchesChanged = RefreshItemsBar

function ItemsTooltip(bar)
	GameTooltip:SetOwner(bar, "ANCHOR_BOTTOM")
	GameTooltip:AddLine("Your items that work right now")
	local list, maybe = {}, nil
	if ns.OwnedMatches then list, maybe = ns.OwnedMatches() end
	if #list == 0 then GameTooltip:AddLine("None of the items you carry work here or on your target.", 0.7, 0.7, 0.7, true) end
	for _, m in ipairs(list) do
		local word = ITEM_KIND_WORDS[m.kind] or ""
		if maybe and m.kind ~= "location" then word = word:gsub("on your target", "maybe on your target") end
		GameTooltip:AddDoubleLine("|cff" .. (ITEM_KIND_COLORS[m.kind] or "FFFFFF") .. m.item.name .. "|r",
			(m.worn and "worn" or "in your bags") .. ", " .. word, 1, 1, 1, 0.7, 0.7, 0.7)
		GameTooltip:AddLine("   " .. m.item.effect, 0.6, 0.6, 0.6, true)
	end
	if maybe then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("The game hides your target here: orange items may work on it (" .. maybe .. ").", 0.7, 0.7, 0.7, true)
	end
	GameTooltip:Show()
end

local function RefreshAll()
	RefreshLocation()
	RefreshTarget()
	RefreshItemsBar()
end

local function SetLocked(locked)
	db.locked = locked and true or false
	for _, bar in pairs(bars) do ApplyLock(bar) end
end

local function SetFontSize(size)
	db.fontSize = math.floor(math.min(30, math.max(8, size)))
	RefreshFonts()
	RefreshAll()
end

local function SetBackgroundAlpha(alpha)
	db.bgAlpha = math.min(1, math.max(0, alpha))
	for _, bar in pairs(bars) do bar.bg:SetColorTexture(0, 0, 0, db.bgAlpha) end
end

local function SetScale(scale)
	db.scale = math.min(3, math.max(0.5, scale))
	for _, bar in pairs(bars) do bar:SetScale(db.scale) end
end

local function ResetPositions()
	db.pos = {}
	for _, bar in pairs(bars) do PlaceBar(bar) end
end

local function SetTestMode(on)
	testMode = on and true or false
	RefreshTarget()
	RefreshItemsBar()
end

local function Toggle(key, label)
	db[key] = not db[key]
	Print(label .. ": " .. (db[key] and "on" or "off"))
	RefreshAll()
end

---------------------------------------------------------------------------
-- Settings window
---------------------------------------------------------------------------

local options
local widgets = {}
local widgetCount = 0
local UpdateMinimapButton -- set with the minimap button below

local OPTIONS_WIDTH = 340
local function CreateCheckbox(parent, label, get, set)
	widgetCount = widgetCount + 1
	local check = CreateFrame("CheckButton", "WAIAWAYOptionsCheck" .. widgetCount, parent, "UICheckButtonTemplate")
	check:SetSize(24, 24)
	local templateText = check.Text or check.text or _G[check:GetName() .. "Text"]
	if templateText then templateText:SetText("") end
	check.Label = check:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	check.Label:SetPoint("LEFT", check, "RIGHT", 2, 0)
	check.Label:SetWidth(OPTIONS_WIDTH - 90) -- stays inside the window (longer text is cut with ...)
	check.Label:SetJustifyH("LEFT")
	check.Label:SetWordWrap(false)
	check.Label:SetText(label)
	check:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
	check.Refresh = function(self) self:SetChecked(get() and true or false) end
	widgets[#widgets + 1] = check
	return check
end

-- get / set work in the slider's own units; format turns a value into the label text
local function CreateSlider(parent, label, minValue, maxValue, step, get, set, format)
	widgetCount = widgetCount + 1
	local name = "WAIAWAYOptionsSlider" .. widgetCount
	local slider = CreateFrame("Slider", name, parent, "OptionsSliderTemplate")
	slider:SetWidth(OPTIONS_WIDTH - 70)
	slider:SetMinMaxValues(minValue, maxValue)
	slider:SetValueStep(step)
	slider:SetObeyStepOnDrag(true)
	for _, part in ipairs({ "Low", "High", "Text" }) do
		local text = slider[part] or _G[name .. part]
		if text then text:SetText("") end
	end
	format = format or tostring
	slider.Label = slider:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	slider.Label:SetPoint("BOTTOMLEFT", slider, "TOPLEFT", 0, 3)
	slider:SetScript("OnValueChanged", function(self, value)
		value = math.floor(value / step + 0.5) * step
		self.Label:SetText(label .. ": " .. format(value))
		if not self.refreshing then set(value) end
	end)
	slider.Refresh = function(self)
		self.refreshing = true
		local value = get()
		self:SetValue(value)
		self.Label:SetText(label .. ": " .. format(value))
		self.refreshing = nil
	end
	widgets[#widgets + 1] = slider
	return slider
end

local function CreateButton(parent, text, width, onClick)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, 24)
	local label = button.GetFontString and button:GetFontString()
	if label then label:SetWidth(width - 16); label:SetWordWrap(false) end
	button:SetText(text)
	button:SetScript("OnClick", onClick)
	return button
end

local function Percent(value) return value .. "%" end

local function CreateOptions()
	options = CreateFrame("Frame", "WAIAWAYOptions", UIParent, "BasicFrameTemplateWithInset")
	options:SetSize(OPTIONS_WIDTH, 698)
	options:SetPoint("CENTER")
	options:SetFrameStrata("DIALOG")
	options:SetMovable(true)
	options:EnableMouse(true)
	options:RegisterForDrag("LeftButton")
	options:SetScript("OnDragStart", options.StartMoving)
	options:SetScript("OnDragStop", options.StopMovingOrSizing)
	options:SetClampedToScreen(true)
	options:Hide()
	if UISpecialFrames then tinsert(UISpecialFrames, "WAIAWAYOptions") end -- Escape closes it

	local title = options:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", 0, -5)
	title:SetText("WAIAWAY")
	local subtitle = options:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	subtitle:SetPoint("TOP", 0, -32)
	subtitle:SetText("Where Am I And Who Are You")

	local lock = CreateCheckbox(options, "Lock the lines (click-through)",
		function() return db.locked end, function(value) SetLocked(value) end)
	lock:SetPoint("TOPLEFT", 28, -52)

	local fontSize = CreateSlider(options, "Font size", 8, 30, 1,
		function() return db.fontSize end, SetFontSize)
	fontSize:SetPoint("TOPLEFT", lock, "BOTTOMLEFT", 6, -26)
	local transparency = CreateSlider(options, "Background transparency", 0, 100, 5,
		function() return math.floor((1 - db.bgAlpha) * 100 + 0.5) end,
		function(value) SetBackgroundAlpha(1 - value / 100) end, Percent)
	transparency:SetPoint("TOPLEFT", fontSize, "BOTTOMLEFT", 0, -32)
	local scale = CreateSlider(options, "Scale", 50, 300, 5,
		function() return math.floor(db.scale * 100 + 0.5) end,
		function(value) SetScale(value / 100) end, Percent)
	scale:SetPoint("TOPLEFT", transparency, "BOTTOMLEFT", 0, -32)
	local iconSize = CreateSlider(options, "Items line icon size", 12, 48, 1,
		function() return db.iconSize or 18 end,
		function(value) db.iconSize = value; RefreshAll() end)
	iconSize:SetPoint("TOPLEFT", scale, "BOTTOMLEFT", 0, -32)

	local showLocation = CreateCheckbox(options, "Show the location line",
		function() return db.showLocation end, function(value) db.showLocation = value; RefreshAll() end)
	showLocation:SetPoint("TOPLEFT", iconSize, "BOTTOMLEFT", -6, -20)
	local showTarget = CreateCheckbox(options, "Show the target line",
		function() return db.showTarget end, function(value) db.showTarget = value; RefreshAll() end)
	showTarget:SetPoint("TOPLEFT", showLocation, "BOTTOMLEFT", 0, -2)
	local showItems = CreateCheckbox(options, "Show the items line (item icons)",
		function() return db.showItems end, function(value) db.showItems = value; RefreshAll() end)
	showItems:SetPoint("TOPLEFT", showTarget, "BOTTOMLEFT", 0, -2)
	local showPlace = CreateCheckbox(options, "Zone name in front of the biomes",
		function() return db.showPlace end, function(value) db.showPlace = value; RefreshAll() end)
	showPlace:SetPoint("TOPLEFT", showItems, "BOTTOMLEFT", 0, -2)
	local showFamily = CreateCheckbox(options, "Beast family on the target line",
		function() return db.showFamily end, function(value) db.showFamily = value; RefreshAll() end)
	showFamily:SetPoint("TOPLEFT", showPlace, "BOTTOMLEFT", 0, -2)
	local showName = CreateCheckbox(options, "Target name on the target line",
		function() return db.showName end, function(value) db.showName = value; RefreshAll() end)
	showName:SetPoint("TOPLEFT", showFamily, "BOTTOMLEFT", 0, -2)
	local showLevel = CreateCheckbox(options, "Target level on the target line",
		function() return db.showLevel end, function(value) db.showLevel = value; RefreshAll() end)
	showLevel:SetPoint("TOPLEFT", showName, "BOTTOMLEFT", 0, -2)
	local showRank = CreateCheckbox(options, "Target rank (Elite, Rare, Boss)",
		function() return db.showRank ~= false end, function(value) db.showRank = value; RefreshAll() end)
	showRank:SetPoint("TOPLEFT", showLevel, "BOTTOMLEFT", 0, -2)
	local showMinimap = CreateCheckbox(options, "Minimap button",
		function() return not db.minimap.hide end,
		function(value) db.minimap.hide = not value; if UpdateMinimapButton then UpdateMinimapButton() end end)
	showMinimap:SetPoint("TOPLEFT", showRank, "BOTTOMLEFT", 0, -2)
	local dungeonGuess = CreateCheckbox(options, "Dungeons: guess the hidden target's type",
		function() return db.dungeonGuess ~= false end, function(value) db.dungeonGuess = value; RefreshAll() end)
	dungeonGuess:SetPoint("TOPLEFT", showMinimap, "BOTTOMLEFT", 0, -2)
	local highlight = CreateCheckbox(options, "Highlight matching items in bags",
		function() return db.highlight end,
		function(value) db.highlight = value; if ns.RefreshHighlights then ns.RefreshHighlights() end end)
	highlight:SetPoint("TOPLEFT", dungeonGuess, "BOTTOMLEFT", 0, -2)

	local list = CreateButton(options, "Open the list (zones, enemies, categories)", OPTIONS_WIDTH - 40, function()
		if ns.ToggleList then ns.ToggleList() end
	end)
	list:SetPoint("BOTTOM", 0, 78)
	local test = CreateButton(options, "", OPTIONS_WIDTH - 40, function(self)
		SetTestMode(not testMode)
		self:Refresh()
	end)
	test.Refresh = function(self)
		self:SetText(testMode and "Hide the sample target line" or "Show a sample target line")
	end
	test:SetPoint("BOTTOM", 0, 48)
	widgets[#widgets + 1] = test
	local reset = CreateButton(options, "Reset positions", OPTIONS_WIDTH - 40, ResetPositions)
	reset:SetPoint("BOTTOM", 0, 18)

	options:SetScript("OnShow", function()
		for _, widget in ipairs(widgets) do widget:Refresh() end
	end)
end

local function ToggleOptions()
	if not options then CreateOptions() end
	options:SetShown(not options:IsShown())
end

local function RefreshOptions()
	if options and options:IsShown() then
		for _, widget in ipairs(widgets) do widget:Refresh() end
	end
end

---------------------------------------------------------------------------
-- Minimap button: left-click settings, right-click lock / unlock, drag to move around the minimap
---------------------------------------------------------------------------

local minimapButton

local function PlaceMinimapButton()
	local angle = math.rad(db.minimap.angle)
	local radius = Minimap:GetWidth() / 2 + 5
	minimapButton:ClearAllPoints()
	minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function MinimapButtonOnUpdateDrag()
	local centerX, centerY = Minimap:GetCenter()
	local scale = Minimap:GetEffectiveScale()
	local x, y = GetCursorPosition()
	db.minimap.angle = math.deg(math.atan2(y / scale - centerY, x / scale - centerX)) % 360
	PlaceMinimapButton()
end

function UpdateMinimapButton()
	if minimapButton then minimapButton:SetShown(not db.minimap.hide) end
end

function ns.CreateMinimapButton()
	if not Minimap or minimapButton then return end
	minimapButton = CreateFrame("Button", "WAIAWAYMinimapButton", Minimap)
	minimapButton:SetSize(31, 31)
	minimapButton:SetFrameStrata("MEDIUM")
	minimapButton:SetFrameLevel(8)
	minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	minimapButton:RegisterForDrag("LeftButton")
	minimapButton:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local background = minimapButton:CreateTexture(nil, "BACKGROUND")
	background:SetSize(20, 20)
	background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	background:SetPoint("TOPLEFT", 7, -5)
	local icon = minimapButton:CreateTexture(nil, "ARTWORK")
	icon:SetSize(19, 19)
	icon:SetTexture("Interface\\AddOns\\WAIAWAY\\icon") -- icon.tga, round with its own rim
	icon:SetPoint("TOPLEFT", 7, -5)
	local border = minimapButton:CreateTexture(nil, "OVERLAY")
	border:SetSize(53, 53)
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetPoint("TOPLEFT")

	minimapButton:SetScript("OnClick", function(self, button)
		if button == "LeftButton" and IsShiftKeyDown() then
			if ns.ToggleList then ns.ToggleList() end
		elseif button == "RightButton" then
			SetLocked(not db.locked)
			RefreshOptions()
			Print(db.locked and "locked" or "unlocked: drag the lines to move them")
			if self:IsMouseOver() and self:GetScript("OnEnter") then self:GetScript("OnEnter")(self) end
		else
			ToggleOptions()
		end
	end)
	minimapButton:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", MinimapButtonOnUpdateDrag) end)
	minimapButton:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	minimapButton:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("WAIAWAY")
		GameTooltip:AddLine("Left-click: settings", 1, 1, 1)
		GameTooltip:AddLine("Shift-click: the list (zones, enemies, categories)", 1, 1, 1)
		GameTooltip:AddLine("Right-click: " .. (db.locked and "unlock" or "lock") .. " the lines", 1, 1, 1)
		GameTooltip:AddLine("Drag: move this button", 1, 1, 1)
		GameTooltip:Show()
	end)
	minimapButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

	PlaceMinimapButton()
	UpdateMinimapButton()
end

---------------------------------------------------------------------------
-- /waiaway
---------------------------------------------------------------------------

local function Debug()
	local ctx = Location()
	local row, how = LookupBiome(ctx)
	Print(string.format("zone=%s subzone=%s map=%s inst=%s/%s/%s -> %s (%s)", tostring(ctx.zone), tostring(ctx.subzone),
		tostring(ctx.mapID), tostring(ctx.instName), tostring(ctx.instType), tostring(ctx.instID),
		row and (row.name .. " [" .. row.kind .. " area=" .. tostring(row.area) .. "]") or "no entry", how))
	local ok, dayRaw = pcall(function() return C_DateAndTime.IsDayTime() end)
	local h, m = GetGameTime()
	Print(string.format("IsDayTime=%s realm time %02d:%02d", not ok and "n/a" or (IsSecret(dayRaw) and "secret" or tostring(dayRaw)), h, m))
	local kind, intensity = Weather()
	Print("weather type=" .. tostring(kind) .. " intensity=" .. tostring(intensity))
	local proven = {}
	for id, from in pairs(ProvenBiomes(ctx)) do proven[#proven + 1] = id .. "=" .. tostring(from) end
	Print("proven by buffs here: " .. (#proven > 0 and table.concat(proven, ", ") or "none") .. "  key=" .. PlaceKey(ctx))
	if ns.lastSecretError then Print("last hidden-value error: " .. ns.lastSecretError) end
	Print(ns.HighlightDebug and ns.HighlightDebug() or "glow: Highlight.lua not loaded (restart the game after an update that adds files)")
	if UnitExists("target") then
		local t, tid = UnitCreatureType("target")
		local secret = C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret and C_Secrets.ShouldUnitIdentityBeSecret("target")
		Print("target type secret=" .. tostring(IsSecret(t)) .. " identitySecret=" .. tostring(secret)
			.. (IsSecret(t) and "" or (" type=" .. tostring(t) .. " id=" .. tostring(tid) .. " npc=" .. tostring(NpcID("target")))))
		local info = lastTarget or {}
		local rawPlayer, rawAttack = UnitIsPlayer("target"), UnitCanAttack("player", "target")
		Print("target model=" .. tostring(info.model) .. " type from model=" .. tostring(info.modelType)
			.. " player=" .. (IsSecret(rawPlayer) and "secret" or tostring(rawPlayer))
			.. " canAttack=" .. (IsSecret(rawAttack) and "secret" or tostring(rawAttack))
			.. " level=" .. (IsSecret(UnitLevel("target")) and "secret" or tostring(UnitLevel("target")))
			.. " class=" .. (IsSecret(UnitClassification("target")) and "secret" or tostring(UnitClassification("target")))
			.. (info.maybe and (" -> maybe: " .. (info.narrowed and "enemies like it here are " or "this dungeon has ")
				.. tostring(info.dungeonTypes)) or ""))
	end
end

---------------------------------------------------------------------------
-- /waiaway export: what your characters learned, as text to copy and send in (Xn collects it with
-- tools/learned/collect.js and builds the places that check out into Places.lua, for everyone)
---------------------------------------------------------------------------

local EXPORT_FORMAT = 1
local function AddonVersion()
	local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	local ok, v = pcall(get or error, ADDON, "Version")
	return ok and type(v) == "string" and v or "?"
end

-- WAIAWAY biomes 1 | <version> | <locale>
-- <place> = <biome>:<buff spell ID>x<times> ...       (learned: the buff started there)
-- old <place> = <biome>:<buff spell ID> ...           (learned before 1.16: may be a buff carried in)
-- No names: no character, realm or account is in it.
function ns.ExportText()
	local lines = { string.format("WAIAWAY biomes %d | %s | %s", EXPORT_FORMAT, AddonVersion(), tostring(GetLocale())) }
	local function Add(prefix, store, times)
		local keys = {}
		for key in pairs(store) do keys[#keys + 1] = key end
		table.sort(keys)
		for _, key in ipairs(keys) do
			local ids = {}
			for id in pairs(store[key]) do ids[#ids + 1] = id end
			table.sort(ids)
			local parts = {}
			for _, id in ipairs(ids) do
				local n = times and times[key] and times[key][id]
				parts[#parts + 1] = id .. ":" .. tostring(store[key][id]) .. (n and ("x" .. n) or "")
			end
			if #parts > 0 then lines[#lines + 1] = prefix .. key .. " = " .. table.concat(parts, " ") end
		end
	end
	Add("", db.learned, db.learnedTimes)
	Add("old ", db.learnedOld)
	if #lines == 1 then lines[2] = "(nothing learned yet)" end
	return table.concat(lines, "\n"), #lines - 1
end

local exportFrame
local function ShowExport()
	local text = ns.ExportText()
	if not exportFrame then
		local f = CreateFrame("Frame", "WAIAWAYExport", UIParent, "BasicFrameTemplateWithInset")
		f:SetSize(460, 300)
		f:SetPoint("CENTER")
		f:SetFrameStrata("DIALOG")
		f:SetToplevel(true)
		f:SetMovable(true)
		f:EnableMouse(true)
		f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving)
		f:SetScript("OnDragStop", f.StopMovingOrSizing)
		if UISpecialFrames then tinsert(UISpecialFrames, "WAIAWAYExport") end -- Escape closes it
		local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		title:SetPoint("TOP", f, "TOP", 0, -5)
		title:SetText("WAIAWAY: learned biomes")
		local hint = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		hint:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -30)
		hint:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -30)
		hint:SetJustifyH("LEFT")
		hint:SetText("Ctrl+C copies it (it is selected). Send it to Xn, e.g. on Discord or GitHub: places that "
			.. "check out go into WAIAWAY for everyone. No character or account names are in it.")
		local scroll = CreateFrame("ScrollFrame", "WAIAWAYExportScroll", f, "UIPanelScrollFrameTemplate")
		scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -62)
		scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 12)
		local box = CreateFrame("EditBox", "WAIAWAYExportBox", scroll)
		box:SetMultiLine(true)
		box:SetAutoFocus(false)
		box:SetFontObject("ChatFontNormal")
		box:SetWidth(400)
		box:SetScript("OnEscapePressed", function() f:Hide() end)
		-- read only: typing puts the export back
		box:SetScript("OnTextChanged", function(self, user)
			if user and f.text then self:SetText(f.text); self:HighlightText() end
		end)
		scroll:SetScrollChild(box)
		f.box = box
		exportFrame = f
	end
	exportFrame.text = text
	exportFrame.box:SetText(text)
	exportFrame:Show()
	exportFrame.box:SetFocus()
	exportFrame.box:HighlightText()
end

local HELP = {
	"/waiaway - open the settings (or left-click the minimap button)",
	"/waiaway list - every zone, enemy and category, searchable and sortable (or shift-click the minimap button)",
	"/waiaway lock | unlock - lock the lines in place (click-through) or make them draggable",
	"/waiaway reset - put both lines back at the top of the screen",
	"/waiaway size <8-30> | alpha <0-100> | scale <0.5-3> - font size / background transparency % / scale",
	"/waiaway icons <12-48> - icon size on the items line",
	"/waiaway place - show the zone name in front of the biomes",
	"/waiaway family - show the beast family on the target line",
	"/waiaway name - show the target's name on the target line",
	"/waiaway level - show the target's level on the target line",
	"/waiaway rank - show the target's rank (Elite / Rare / Boss)",
	"/waiaway forget - forget the biomes learned from biome item buffs",
	"/waiaway export - the biomes your characters learned, as text to send in (they can go into WAIAWAY for everyone)",
	"/waiaway group - also use the biome item buffs of group members near you",
	"/waiaway glow - highlight the items in your bags and character sheet that work here or on your target",
	"/waiaway location | target | items - show or hide a line",
	"/waiaway minimap - show or hide the minimap button",
	"/waiaway test - show the target line without a target, to move it",
	"/waiaway debug - print the raw values",
	"/waiaway help - this list",
}

SLASH_WAIAWAY1 = "/waiaway"
SLASH_WAIAWAY2 = "/waw"
SlashCmdList.WAIAWAY = function(msg)
	if not db then return end
	local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
	if cmd == "" then
		ToggleOptions()
	elseif cmd == "list" then
		if ns.ToggleList then ns.ToggleList() end
	elseif cmd == "lock" or cmd == "unlock" then
		SetLocked(cmd == "lock")
		Print(db.locked and "locked" or "unlocked: drag the lines to move them")
	elseif cmd == "reset" then
		ResetPositions()
		Print("positions reset")
	elseif cmd == "scale" and tonumber(arg) then
		SetScale(tonumber(arg))
		Print("scale " .. db.scale)
	elseif cmd == "size" and tonumber(arg) then
		SetFontSize(tonumber(arg))
		Print("font size " .. db.fontSize)
	elseif cmd == "icons" and tonumber(arg) then
		db.iconSize = math.floor(math.min(48, math.max(12, tonumber(arg))))
		Print("items line icon size " .. db.iconSize)
		RefreshAll()
		RefreshOptions()
	elseif cmd == "alpha" and tonumber(arg) then
		SetBackgroundAlpha(1 - math.min(100, math.max(0, tonumber(arg))) / 100)
		Print("background transparency " .. math.floor((1 - db.bgAlpha) * 100 + 0.5) .. "%")
	elseif cmd == "place" then
		Toggle("showPlace", "zone name")
	elseif cmd == "family" then
		Toggle("showFamily", "beast family")
	elseif cmd == "name" then
		Toggle("showName", "target name")
	elseif cmd == "glow" then
		Toggle("highlight", "highlighting matching items")
		if ns.RefreshHighlights then ns.RefreshHighlights() end
	elseif cmd == "group" then
		Toggle("groupBuffs", "group members' biome buffs")
		ScheduleCheck(0.4)
	elseif cmd == "export" then
		ShowExport()
	elseif cmd == "forget" then
		wipe(db.learned)
		wipe(db.learnedTimes)
		wipe(db.learnedOld)
		Print("forgot the biomes learned from buffs.")
		RefreshLocation()
	elseif cmd == "level" then
		Toggle("showLevel", "target level")
	elseif cmd == "rank" or cmd == "elite" then
		Toggle("showRank", "target rank (Elite / Rare / Boss)")
	elseif cmd == "location" then
		Toggle("showLocation", "location line")
	elseif cmd == "target" then
		Toggle("showTarget", "target line")
	elseif cmd == "items" then
		Toggle("showItems", "items line")
	elseif cmd == "minimap" then
		db.minimap.hide = not db.minimap.hide
		UpdateMinimapButton()
		Print("minimap button " .. (db.minimap.hide and "hidden" or "shown"))
	elseif cmd == "test" then
		SetTestMode(not testMode)
		Print("target placeholder " .. (testMode and "on" or "off"))
	elseif cmd == "debug" then
		Safe(Debug)
	else
		Print("Where Am I And Who Are You")
		for _, line in ipairs(HELP) do DEFAULT_CHAT_FRAME:AddMessage("  " .. line) end
	end
	RefreshOptions()
end
