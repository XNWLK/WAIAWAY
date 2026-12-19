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
	showLocation = true,
	showTarget = true,
	pos = {}, -- [bar key] = { point, relativePoint, x, y }
}
local DEFAULT_POS = {
	location = { "TOP", "TOP", 0, -110 },
	target = { "TOP", "TOP", 0, -134 },
}

local db
local bars = {} -- location, target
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

local byMap, byInst, byName, byLocal = {}, {}, {}, {}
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
		if row.map and not byMap[row.map] then byMap[row.map] = row end
		if row.instance then byInst[row.instance] = row end
		AddTo(byName, row.name:lower(), row)
		if row.area and C_Map and C_Map.GetAreaInfo then
			local ok, localName = pcall(C_Map.GetAreaInfo, row.area)
			if ok and type(localName) == "string" then AddTo(byLocal, strtrim(localName), row) end
		end
	end
	-- a town also has the biomes of the zone around it
	for _, row in ipairs(ns.BIOME_ROWS) do
		local zone = row.kind == "sub" and row.parentMap and byMap[row.parentMap]
		if zone then
			local seen, merged = {}, {}
			for _, list in ipairs({ row.biomes, zone.biomes }) do
				for _, id in ipairs(list) do
					if not seen[id] then seen[id] = true; merged[#merged + 1] = id end
				end
			end
			row.biomes = merged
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

local function FirstOf(list, kinds, chain)
	if not list then return nil end
	for _, row in ipairs(list) do
		if kinds[row.kind] then
			local inScope = not row.parentMap
			if not inScope then
				for _, id in ipairs(chain) do
					if id == row.parentMap then inScope = true; break end
				end
			end
			if inScope then return row end
		end
	end
end

local KINDS_INST = { inst = true, place = true }
local KINDS_SUB = { sub = true, place = true }
local KINDS_ZONE = { zone = true, place = true }
local IS_ENGLISH = (GetLocale() == "enUS" or GetLocale() == "enGB")

local function ByAnyName(name, kinds, chain)
	if not name or name == "" then return nil end
	name = strtrim(name)
	return FirstOf(byLocal[name], kinds, chain) or (IS_ENGLISH and FirstOf(byName[name:lower()], kinds, chain)) or nil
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

-- row, how it was found
local function LookupBiome(ctx)
	BuildIndexes()
	local chain = ctx.chain
	if ctx.instType and ctx.instType ~= "none" then
		-- dungeons, raids, battlegrounds: their own biomes only
		local row = ctx.instID and byInst[ctx.instID]
		if row then return row, "instance ID" end
		row = ByAnyName(ctx.instName, KINDS_INST, chain)
		if row then return row, "instance name" end
		return nil, "instance not in table"
	end
	local row = ByAnyName(ctx.subzone, KINDS_SUB, chain)
	if row then return row, "subzone" end
	for _, id in ipairs(chain) do
		if byMap[id] then return byMap[id], "map " .. id end
	end
	row = ByAnyName(ctx.zone, KINDS_ZONE, chain)
	if row then return row, "zone name" end
	return nil, "not in table"
end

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
	bg:SetColorTexture(0, 0, 0, 0.55)
	bg:SetPoint("TOPLEFT", bar.texts[1], "TOPLEFT", -PAD_X, PAD_Y)
	bg:SetPoint("BOTTOMRIGHT", bar.texts[count], "BOTTOMRIGHT", PAD_X, -PAD_Y)
	bar.bg = bg

	PlaceBar(bar)
	ApplyLock(bar)
	bars[key] = bar
	return bar
end

-- size the bar (= the drag area) from the texts; secret texts can't be measured, so they get a guess
local function SizeBar(bar, secretCount)
	local width = PAD_X * 2
	for _, fs in ipairs(bar.texts) do
		if not fs.secret then width = width + (fs:GetStringWidth() or 0) end
	end
	width = width + (secretCount or 0) * 7 * db.fontSize
	bar:SetSize(math.max(width, 40), db.fontSize + PAD_Y * 2 + 2)
end

local function SetPart(bar, i, text, secret)
	local fs = bar.texts[i]
	fs.secret = secret or nil
	fs:SetText(text or "")
	fs:SetTextColor(1, 1, 1)
	return fs
end

---------------------------------------------------------------------------
-- Line 1: where am I
---------------------------------------------------------------------------

local lastLocation -- for the tooltip and /waiaway debug

local function UpdateLocation()
	local bar = bars.location
	if not db.showLocation then bar:Hide(); return end
	local ctx = Location()
	local row, how = LookupBiome(ctx)
	ctx.row, ctx.how = row, how

	local parts = {}
	if db.showPlace then
		local place = ctx.instType ~= "none" and ctx.instName or ctx.zone
		if ctx.subzone and ctx.subzone ~= "" and ctx.subzone ~= place then place = place .. ", " .. ctx.subzone end
		if place and place ~= "" then parts[#parts + 1] = Colored("FFFFFF", place) end
	end
	if row then
		local names = {}
		for _, id in ipairs(SortedBiomes(row.biomes)) do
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

	SetPart(bar, 1, table.concat(parts, SEP))
	SizeBar(bar)
	lastLocation = ctx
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
	local h, m = GetGameTime()
	GameTooltip:AddDoubleLine("Realm time", string.format("%02d:%02d (%s)", h, m, ctx.day and "day" or "night"), 1, 0.82, 0, 1, 1, 1)
	local kind, intensity = Weather()
	GameTooltip:AddDoubleLine("Weather", tostring(WEATHER[kind] and WEATHER[kind][1] or kind) .. ", intensity " .. tostring(intensity), 1, 0.82, 0, 1, 1, 1)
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

-- subtypes for an NPC: list of { name, guessed }, where they came from (for the tooltip) or nil
local function Subtypes(npcID, name)
	local found, seen, from = {}, {}, {}
	local function Add(list, guessed, source)
		for _, s in ipairs(list) do
			if not seen[s] then
				seen[s] = true
				found[#found + 1] = { s, guessed }
			end
		end
		from[#from + 1] = source
	end
	if npcID then
		local label = ns.SUBTYPE_BY_NPC and ns.SUBTYPE_BY_NPC[npcID]
		if label then Add(label, false, "game data") end
		local guess = ns.SUBTYPE_GUESS_BY_NPC and ns.SUBTYPE_GUESS_BY_NPC[npcID]
		if guess then Add(guess, false, "list (guessed from name)") end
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

local function UpdateTarget()
	local bar = bars.target
	local unit = "target"
	if not db.showTarget then bar:Hide(); return end
	if not UnitExists(unit) then
		lastTarget = nil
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
	local nameFs = SetPart(bar, 1, name, IsSecret(name))
	if IsSecret(name) then secretCount = secretCount + 1; info.secret.name = true end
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
	SetPart(bar, 2, SEP)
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
	else
		local typeName, typeID = UnitCreatureType(unit)
		if IsSecret(typeName) then
			SetPart(bar, 3, typeName, true); secretCount = secretCount + 1; info.secret.type = true
		else
			typeID = Plain(typeID)
			local text = typeName and typeName ~= "" and Colored(TYPE_COLORS[typeID] or "FFFFFF", typeName) or (GRAY .. "No type|r")
			-- subtypes (own table) and family
			local npcID = NpcID(unit)
			local subs, how = Subtypes(npcID, Plain(name))
			info.npcID, info.typeName, info.typeID, info.subHow = npcID, typeName, typeID, how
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
	local tail = levelText or ""
	if class and CLASSIFICATION[class] then tail = (tail ~= "" and (tail .. " ") or "") .. CLASSIFICATION[class] end
	if tail ~= "" then rest[#rest + 1] = tail end
	SetPart(bar, 4, #rest > 0 and (SEP .. table.concat(rest, " ")) or "")

	SizeBar(bar, secretCount)
	lastTarget = info
	bar:Show()
end

local function TargetTooltip(bar)
	local info = lastTarget
	GameTooltip:SetOwner(bar, "ANCHOR_BOTTOM")
	GameTooltip:AddLine("Who are you")
	if info then
		if info.player then
			GameTooltip:AddLine("Player: race and class", 1, 1, 1)
		else
			GameTooltip:AddDoubleLine("NPC ID", tostring(info.npcID or "hidden"), 1, 0.82, 0, 1, 1, 1)
			GameTooltip:AddDoubleLine("Type", tostring(info.typeName or "?") .. " (" .. tostring(info.typeID) .. ")", 1, 0.82, 0, 1, 1, 1)
			GameTooltip:AddDoubleLine("Subtype from", info.subHow or "none known", 1, 0.82, 0, 1, 1, 1)
			if info.family then GameTooltip:AddDoubleLine("Family", info.family, 1, 0.82, 0, 1, 1, 1) end
		end
		if next(info.secret) then
			GameTooltip:AddLine("Some of this is hidden by the game here (instance): shown as-is, no subtype lookup.", 0.6, 0.6, 0.6, true)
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
	if not ok and not err:find("secret") and not reported[err] then
		reported[err] = true
		Print("error: " .. err)
	end
	return ok
end

local function RefreshLocation() Safe(UpdateLocation) end
-- if the target line fails half way (a hidden value somewhere unexpected), show the name alone
-- rather than the last target's details
local function RefreshTarget()
	if Safe(UpdateTarget) then return end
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

local frame = CreateFrame("Frame")
local LOCATION_EVENTS = {
	"PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
	"DIEL_CYCLE_CHANGED", "WEATHER_CHANGED",
}
local TARGET_EVENTS = { "PLAYER_TARGET_CHANGED", "UNIT_CLASSIFICATION_CHANGED", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION" }
local isLocationEvent = {}
for _, e in ipairs(LOCATION_EVENTS) do isLocationEvent[e] = true end

local function Setup()
	WAIAWAYDB = WAIAWAYDB or {}
	db = WAIAWAYDB
	for k, v in pairs(DEFAULTS) do
		if db[k] == nil then db[k] = type(v) == "table" and {} or v end
	end
	if GameFontHighlight and GameFontHighlight.GetFont then
		fontPath = GameFontHighlight:GetFont() or fontPath
	end
	CreateBar("location", 1).ShowTooltip = LocationTooltip
	CreateBar("target", 4).ShowTooltip = TargetTooltip

	for _, e in ipairs(LOCATION_EVENTS) do pcall(frame.RegisterEvent, frame, e) end
	for _, e in ipairs(TARGET_EVENTS) do pcall(frame.RegisterEvent, frame, e) end
	-- safety net for anything without an event (subzones you walk into, day/night on older clients)
	C_Timer.NewTicker(5, RefreshLocation)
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
		RefreshLocation()
	elseif event == "PLAYER_TARGET_CHANGED" or arg1 == "target" then
		RefreshTarget()
	end
end)

---------------------------------------------------------------------------
-- /waiaway
---------------------------------------------------------------------------

local function RefreshFonts()
	for _, bar in pairs(bars) do
		for _, fs in ipairs(bar.texts) do fs:SetFont(fontPath, db.fontSize, "") end
	end
end

local function Toggle(key, label)
	db[key] = not db[key]
	Print(label .. ": " .. (db[key] and "on" or "off"))
	RefreshLocation(); RefreshTarget()
end

local function Debug()
	local ctx = Location()
	local row, how = LookupBiome(ctx)
	Print(string.format("zone=%s subzone=%s map=%s inst=%s/%s/%s -> %s (%s)", tostring(ctx.zone), tostring(ctx.subzone),
		tostring(ctx.mapID), tostring(ctx.instName), tostring(ctx.instType), tostring(ctx.instID),
		row and row.name or "no entry", how))
	local ok, dayRaw = pcall(function() return C_DateAndTime.IsDayTime() end)
	local h, m = GetGameTime()
	Print(string.format("IsDayTime=%s realm time %02d:%02d", not ok and "n/a" or (IsSecret(dayRaw) and "secret" or tostring(dayRaw)), h, m))
	local kind, intensity = Weather()
	Print("weather type=" .. tostring(kind) .. " intensity=" .. tostring(intensity))
	if UnitExists("target") then
		local t, tid = UnitCreatureType("target")
		local secret = C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret and C_Secrets.ShouldUnitIdentityBeSecret("target")
		Print("target type secret=" .. tostring(IsSecret(t)) .. " identitySecret=" .. tostring(secret)
			.. (IsSecret(t) and "" or (" type=" .. tostring(t) .. " id=" .. tostring(tid) .. " npc=" .. tostring(NpcID("target")))))
	end
end

local HELP = {
	"/waiaway lock | unlock - lock the lines in place (click-through) or make them draggable",
	"/waiaway reset - put both lines back at the top of the screen",
	"/waiaway scale <0.5-3> | size <8-30> - scale / font size",
	"/waiaway place - show the zone name in front of the biomes",
	"/waiaway family - show the beast family on the target line",
	"/waiaway location | target - show or hide a line",
	"/waiaway test - show the target line without a target, to move it",
	"/waiaway debug - print the raw values",
}

SLASH_WAIAWAY1 = "/waiaway"
SLASH_WAIAWAY2 = "/waw"
SlashCmdList.WAIAWAY = function(msg)
	if not db then return end
	local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
	if cmd == "lock" or cmd == "unlock" then
		db.locked = (cmd == "lock")
		for _, bar in pairs(bars) do ApplyLock(bar) end
		Print(db.locked and "locked" or "unlocked: drag the lines to move them")
	elseif cmd == "reset" then
		db.pos = {}
		for _, bar in pairs(bars) do PlaceBar(bar) end
		Print("positions reset")
	elseif cmd == "scale" and tonumber(arg) then
		db.scale = math.min(3, math.max(0.5, tonumber(arg)))
		for _, bar in pairs(bars) do bar:SetScale(db.scale) end
		Print("scale " .. db.scale)
	elseif cmd == "size" and tonumber(arg) then
		db.fontSize = math.floor(math.min(30, math.max(8, tonumber(arg))))
		RefreshFonts(); RefreshLocation(); RefreshTarget()
		Print("font size " .. db.fontSize)
	elseif cmd == "place" then
		Toggle("showPlace", "zone name")
	elseif cmd == "family" then
		Toggle("showFamily", "beast family")
	elseif cmd == "location" then
		Toggle("showLocation", "location line")
	elseif cmd == "target" then
		Toggle("showTarget", "target line")
	elseif cmd == "test" then
		testMode = not testMode
		RefreshTarget()
		Print("target placeholder " .. (testMode and "on" or "off"))
	elseif cmd == "debug" then
		Safe(Debug)
	else
		Print("Where Am I And Who Are You")
		for _, line in ipairs(HELP) do DEFAULT_CHAT_FRAME:AddMessage("  " .. line) end
	end
end
