--[[ WAIAWAY - the list window ]]--

-- /waiaway list (or shift-click the minimap button, or the button in the settings): every zone with its biomes,
-- every enemy WAIAWAY knows (the built-in subtype data plus every NPC you have targeted), every item whose effect
-- depends on a biome, time, zone or creature, and every category (biomes, subtypes, creature types...).
-- Search box, click a column header to sort, click a row to dig in: a zone lists the enemies you met there, a
-- category its zones or enemies (shift-click: its items), an item the places or enemies it works on.

local _, ns = ...

local W, H = 800, 500
local ROW_H, ROWS = 18, 20
local LEFT = 16

local frame, searchBox, filterText, countText, scroll
local tabButtons, headerButtons, rowButtons = {}, {}, {}
local state = {
	tab = "zones",
	query = "",
	filter = nil, -- { field, values = { [value] = true }, label }: set by clicking a row
	sort = {
		zones = { key = "name", asc = true },
		enemies = { key = "name", asc = true },
		categories = { key = "group", asc = true },
		items = { key = "condition", asc = true },
	},
}
local data = {} -- rows of the current tab after search and filter
-- built rows per tab: rebuilt when the list opens, the tab changes, your gear changes or you meet a new enemy,
-- not on every keystroke in the search box
local cache = {}

local TABS = { "zones", "enemies", "items", "categories" }
local TAB_TITLES = { zones = "Zones", enemies = "Enemies", items = "Items", categories = "Categories" }
local COLUMNS = {
	zones = {
		{ key = "name", label = "Place", width = 230 },
		{ key = "kind", label = "Kind", width = 110 },
		{ key = "biomes", label = "Biomes", width = 300 },
		{ key = "npcs", label = "NPCs", width = 52, numeric = true },
		{ key = "count", label = "Met", width = 48, numeric = true },
	},
	enemies = {
		{ key = "name", label = "Name", width = 200 },
		{ key = "type", label = "Type", width = 90 },
		{ key = "subtypes", label = "Subtypes", width = 140 },
		{ key = "level", label = "Level", width = 58, numeric = true },
		{ key = "zone", label = "Zone", width = 190 },
	},
	items = {
		{ key = "name", label = "Item", width = 215 },
		{ key = "condition", label = "Works on / in", width = 175 },
		{ key = "effect", label = "Effect", width = 290 },
		{ key = "slot", label = "Slot", width = 68 },
	},
	categories = {
		{ key = "name", label = "Category", width = 190 },
		{ key = "group", label = "Group", width = 120 },
		{ key = "count", label = "Count", width = 60, numeric = true },
		{ key = "items", label = "Items", width = 60, numeric = true },
		{ key = "what", label = "Click to list (shift-click: its items)", width = 318 },
	},
}

local KIND = { zone = "Zone", sub = "Town", inst = "Dungeon / raid", room = "Room", place = "Forever place" }
local BATTLEGROUNDS = { [30] = true, [529] = true, [489] = true }

local function Gray(text) return ns.GRAY .. text .. "|r" end

-- a filter: rows whose field has one of the values
local function Filter(field, values, label)
	local set = {}
	if type(values) == "table" then
		for _, v in ipairs(values) do set[v] = true end
	else
		set[values] = true
	end
	return { field = field, values = set, label = label }
end

-- a subtype as items name it, plus the names WAIAWAY's own data uses for the same creatures
local function WithAliases(values)
	local out = {}
	for _, v in ipairs(values) do
		out[#out + 1] = v
		for alias in pairs(ns.ITEM_ALIASES and ns.ITEM_ALIASES[v] or {}) do out[#out + 1] = alias end
	end
	return out
end

local ITEM_KIND = { biome = "Biome", time = "Time", water = "Water", zone = "Zone", type = "Type", subtype = "Subtype" }

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------

local function BiomeNames(list)
	local plain, colored = {}, {}
	for _, id in ipairs(ns.SortedBiomes(list)) do
		local b = ns.BIOMES[id]
		if b then
			plain[#plain + 1] = b.name
			colored[#colored + 1] = ns.Colored(b.color, b.name)
		end
	end
	return table.concat(plain, ", "), table.concat(colored, Gray(" + "))
end

-- enemies met per zone name
local function MetPerZone()
	local count = {}
	for _, seen in pairs(ns.GetDB().seen) do
		if seen.z then count[seen.z] = (count[seen.z] or 0) + 1 end
		if seen.sz and seen.sz ~= "" and seen.sz ~= seen.z then count[seen.sz] = (count[seen.sz] or 0) + 1 end
	end
	return count
end

-- NPCs per zone name in the built-in list
local function NpcsPerZone()
	local count = {}
	for _, npc in pairs(ns.NPC_DB or {}) do
		local z = npc[6]
		if type(z) == "number" then
			count[z] = (count[z] or 0) + 1
		elseif z then
			for _, zi in ipairs(z) do count[zi] = (count[zi] or 0) + 1 end
		end
	end
	local byName = {}
	for zi, n in pairs(count) do
		if ns.NPC_ZONES[zi] then byName[ns.NPC_ZONES[zi]] = n end
	end
	return byName
end

local function ZoneRows()
	if ns.BuildBiomeIndexes then ns.BuildBiomeIndexes() end
	local rows, done, met, npcs = {}, {}, MetPerZone(), NpcsPerZone()
	for _, row in ipairs(ns.BIOME_ROWS) do
		-- one line per name; row.list names the places that share an English name but not the biomes
		local key = row.list or row.name
		if not done[key] then
			done[key] = true
			local localName = not row.list and row.area and C_Map.GetAreaInfo and C_Map.GetAreaInfo(row.area)
			local name = (type(localName) == "string" and localName ~= "") and localName or key
			local kind = row.kindLabel or (row.kind == "inst" and BATTLEGROUNDS[row.instance]) and "Battleground" or KIND[row.kind] or row.kind
			local plain, colored = BiomeNames(row.biomes)
			if #row.biomes == 0 and row.note then colored = Gray(row.note) end
			local npcCount = npcs[name] or npcs[row.name] or 0
			rows[#rows + 1] = {
				name = name, english = row.name, kind = kind, biomes = plain, count = met[name] or met[row.name] or 0, npcs = npcCount,
				show = { name, Gray(kind), colored, npcCount > 0 and tostring(npcCount) or Gray("0"), tostring(met[name] or met[row.name] or 0) },
				search = (name .. " " .. kind .. " " .. plain):lower(),
				fields = { zone = name, biome = plain, kind = kind },
			}
		end
	end
	return rows
end

-- subtypes per NPC, kept between rebuilds (working them out for 15,000 NPCs is the slow part)
local subCache = {}

local function EnemyRows()
	local db = ns.GetDB()
	local ids = {}
	for id in pairs(ns.NPC_NAMES or {}) do ids[id] = true end
	for id in pairs(ns.SUBTYPE_BY_NPC or {}) do ids[id] = true end
	for id in pairs(ns.SUBTYPE_GUESS_BY_NPC or {}) do ids[id] = true end
	for id in pairs(db.seen) do ids[id] = true end
	local npcDB, npcZones = ns.NPC_DB or {}, ns.NPC_ZONES or {}
	for id in pairs(npcDB) do ids[id] = true end
	local CLASS = { "elite", "rare", "rareelite", "worldboss" }

	local rows = {}
	for id in pairs(ids) do
		local seen = db.seen[id]
		local npc = npcDB[id]
		local name = seen and seen.n or (npc and npc[1]) or (ns.NPC_NAMES and ns.NPC_NAMES[id]) or ("NPC " .. id)
		local model = seen and seen.m
		local key = name .. "|" .. tostring(model)
		local cached = subCache[id]
		local subs
		if cached and cached.key == key then
			subs = cached.subs or nil
		else
			subs = ns.Subtypes(id, name, model)
			subCache[id] = { key = key, subs = subs or false }
		end
		local plainSubs, coloredSubs = {}, {}
		for _, s in ipairs(subs or {}) do
			local text = s[1] .. (s[2] and "?" or "")
			plainSubs[#plainSubs + 1] = text
			coloredSubs[#coloredSubs + 1] = ns.Colored(ns.SUBTYPE_COLOR, text)
		end
		-- what you saw yourself wins over the built-in list
		local typeID = seen and seen.tid or (npc and npc[2])
		local typeName = seen and seen.t ~= "" and seen.t or (npc and ns.TypeName(npc[2])) or nil
		local typeText = typeName and ns.Colored(ns.TYPE_COLORS[typeID] or "FFFFFF", typeName) or Gray("?")
		local lo, hi, class
		if seen and seen.lo then
			lo, hi, class = seen.lo, seen.hi, seen.c
		elseif npc then
			lo, hi, class = npc[3], npc[4] or npc[3], CLASS[npc[5]]
		end
		local level, levelText = lo, ""
		if lo then
			if lo < 0 then levelText = "??"
			elseif hi and hi ~= lo then levelText = lo .. "-" .. hi
			else levelText = tostring(lo) end
		elseif class == "worldboss" then
			level, levelText = -1, "??"
		end
		local rank = class and ns.CLASSIFICATION[class]
		if rank then levelText = levelText .. " " .. rank:gsub("Rare Elite", "R+"):gsub("Elite", "+"):gsub("Rare", "R"):gsub("Boss", "B") end
		-- zones: where you met it, else where the list says it lives
		local zones = {}
		if seen and seen.z then zones[1] = seen.z end
		if seen and seen.sz and seen.sz ~= "" and seen.sz ~= seen.z then zones[#zones + 1] = seen.sz end
		local z = npc and npc[6]
		if type(z) == "number" then z = { z } end
		local listed = {}
		for _, zi in ipairs(z or {}) do
			local zn = npcZones[zi]
			if zn and zn ~= zones[1] then listed[#listed + 1] = zn; zones[#zones + 1] = zn end
		end
		local zone = seen and seen.z or table.concat(listed, ", ")
		local subText = table.concat(plainSubs, ", ")
		rows[#rows + 1] = {
			id = id, name = name, type = typeName or "", subtypes = subText, level = level, zone = zone,
			show = {
				seen and name or Gray(name), typeText, table.concat(coloredSubs, Gray(", ")), levelText,
				seen and zone or Gray(zone),
			},
			search = (name .. " " .. (typeName or "") .. " " .. subText .. " " .. table.concat(zones, " ") .. " " .. (seen and seen.f or "")):lower(),
			fields = { zone = zones, subtype = plainSubs, type = typeName or "" },
			typeID = typeID,
			seen = seen and true or false,
		}
	end
	return rows
end

local function ItemRows()
	local rows = {}
	for _, item in ipairs(ns.ITEMS or {}) do
		local values = table.concat(item.values, ", ")
		local condition = (item.kind == "time" or item.kind == "water") and values or (ITEM_KIND[item.kind] .. ": " .. values)
		local worn = ns.IsWornItem(item)
		local open
		if item.kind == "biome" then
			open = { tab = "zones", filter = Filter("biome", item.values, "Biome: " .. values) }
		elseif item.kind == "subtype" then
			open = { tab = "enemies", filter = Filter("subtype", WithAliases(item.values), "Subtype: " .. values) }
		elseif item.kind == "type" then
			open = { tab = "enemies", filter = Filter("type", item.values, "Type: " .. values) }
		elseif item.kind == "zone" then
			open = { tab = "enemies", filter = Filter("zone", item.values, "Zone: " .. values) }
		end
		rows[#rows + 1] = {
			id = item.id, item = item, name = item.name, condition = condition, effect = item.effect, slot = item.slot,
			show = {
				ns.ItemIcon(item) .. " " .. (worn and ("|cff40ff40" .. item.name .. "|r") or item.name),
				condition, Gray(item.effect), Gray(item.slot),
			},
			search = (item.name .. " " .. condition .. " " .. item.effect .. " " .. item.slot):lower(),
			fields = { kind = item.kind, value = item.values },
			open = open,
		}
	end
	return rows
end

-- how many items care about each kind:value
local function ItemCounts()
	local counts = {}
	for _, item in ipairs(ns.ITEMS or {}) do
		for _, v in ipairs(item.values) do
			local key = item.kind .. ":" .. v
			counts[key] = (counts[key] or 0) + 1
		end
	end
	return counts
end

local function CategoryRows()
	if ns.BuildBiomeIndexes then ns.BuildBiomeIndexes() end
	local rows = {}
	-- biomes: how many places
	local places = {}
	local counted = {}
	for _, row in ipairs(ns.BIOME_ROWS) do
		if not counted[row.list or row.name] then
			counted[row.list or row.name] = true
			for _, id in ipairs(row.biomes) do places[id] = (places[id] or 0) + 1 end
		end
	end
	for _, id in ipairs(ns.BIOME_ORDER) do
		local b = ns.BIOMES[id]
		rows[#rows + 1] = {
			name = b.name, group = "1 Biome", count = places[id] or 0, what = "zones", kind = "biome",
			show = { ns.Colored(b.color, b.name), "Biome", tostring(places[id] or 0), "", Gray("its zones and dungeons") },
			search = (b.name .. " biome"):lower(),
			open = { tab = "zones", filter = Filter("biome", b.name, "Biome: " .. b.name) },
		}
	end
	-- subtypes and creature types: how many enemies
	local subCount, typeCount, typeID = {}, {}, {}
	cache.enemies = cache.enemies or EnemyRows()
	for _, row in ipairs(cache.enemies) do
		for _, s in ipairs(row.fields.subtype) do
			local key = s:gsub("%?$", "")
			subCount[key] = (subCount[key] or 0) + 1
		end
		if row.type ~= "" then
			typeCount[row.type] = (typeCount[row.type] or 0) + 1
			typeID[row.type] = typeID[row.type] or row.typeID
		end
	end
	for _, seen in pairs(ns.GetDB().seen) do
		if seen.t and seen.tid then typeID[seen.t] = seen.tid end
	end
	-- every subtype and type an item names shows up too, even with no enemies known yet
	for _, item in ipairs(ns.ITEMS or {}) do
		for _, v in ipairs(item.values) do
			if item.kind == "subtype" and not ns.ITEM_ALIASES[v] then subCount[v] = subCount[v] or 0 end
			if item.kind == "type" then typeCount[v] = typeCount[v] or 0 end
		end
	end
	for name, count in pairs(subCount) do
		rows[#rows + 1] = {
			name = name, group = "2 Subtype", count = count, what = "enemies", kind = "subtype",
			show = { ns.Colored(ns.SUBTYPE_COLOR, name), "Subtype", tostring(count), "", Gray("its enemies") },
			search = (name .. " subtype"):lower(),
			open = { tab = "enemies", filter = Filter("subtype", name, "Subtype: " .. name) },
		}
	end
	for name, count in pairs(typeCount) do
		rows[#rows + 1] = {
			name = name, group = "3 Creature type", count = count, what = "enemies", kind = "type",
			show = { ns.Colored(ns.TYPE_COLORS[typeID[name] or ns.TYPE_IDS[name]] or "FFFFFF", name), "Creature type", tostring(count), "",
				Gray("its enemies") },
			search = (name .. " creature type"):lower(),
			open = { tab = "enemies", filter = Filter("type", name, "Type: " .. name) },
		}
	end
	-- time of day and water: only items care
	for _, entry in ipairs({ { "Day", "time" }, { "Night", "time" }, { "Water", "water" } }) do
		rows[#rows + 1] = {
			name = entry[1], group = "5 Time and water", count = 0, what = "items", kind = entry[2],
			show = { entry[1], entry[2] == "time" and "Time of day" or "Water", "", "", Gray("its items") },
			search = (entry[1] .. " " .. entry[2]):lower(),
		}
	end
	-- kinds of place
	local kinds = {}
	for _, row in ipairs(ZoneRows()) do kinds[row.kind] = (kinds[row.kind] or 0) + 1 end
	for kind, count in pairs(kinds) do
		rows[#rows + 1] = {
			name = kind, group = "4 Kind of place", count = count, what = "zones",
			show = { kind, "Kind of place", tostring(count), "", Gray("those places") },
			search = (kind .. " kind place"):lower(),
			open = { tab = "zones", filter = Filter("kind", kind, "Kind: " .. kind) },
		}
	end
	-- items per category; shift-click lists them
	local itemCounts = ItemCounts()
	for _, row in ipairs(rows) do
		row.show[2] = Gray(row.show[2])
		if row.kind then
			local n = itemCounts[row.kind .. ":" .. row.name] or 0
			if row.kind == "subtype" then
				for value, aliases in pairs(ns.ITEM_ALIASES) do
					if aliases[row.name] then n = n + (itemCounts["subtype:" .. value] or 0) end
				end
			end
			row.items = n
			row.show[4] = n > 0 and tostring(n) or Gray("0")
			if n > 0 then
				local values = { row.name }
				if row.kind == "subtype" then
					for value, aliases in pairs(ns.ITEM_ALIASES) do
						if aliases[row.name] then values[#values + 1] = value end
					end
				end
				row.openItems = { tab = "items", filter = Filter("value", values, "Items for " .. row.name) }
				row.openItems.filter.kind = row.kind
			end
			if not row.open then row.open = row.openItems end
		end
	end
	return rows
end

local BUILD = { zones = ZoneRows, enemies = EnemyRows, items = ItemRows, categories = CategoryRows }

local function MatchesFilter(row, filter)
	local fields = row.fields
	if not fields then return false end
	if filter.kind and fields.kind ~= filter.kind then return false end
	local value, set = fields[filter.field], filter.values
	if type(value) == "table" then
		for _, v in ipairs(value) do
			if set[(v:gsub("%?$", ""))] then return true end
		end
		return false
	elseif filter.field == "biome" then
		for name in (value or ""):gmatch("[^,]+") do
			if set[strtrim(name)] then return true end
		end
		return false
	end
	return value ~= nil and set[value] == true
end

local function SortRows(rows)
	local sort = state.sort[state.tab]
	local key, asc = sort.key, sort.asc
	-- lower-case once per row, not in every comparison
	for _, row in ipairs(rows) do
		local v = row[key]
		if type(v) == "string" then v = v:lower() end
		if v == "" then v = nil end
		row.sortValue = v
		row.sortName = row.sortName or (row.name or ""):lower()
	end
	table.sort(rows, function(a, b)
		local x, y = a.sortValue, b.sortValue
		if x == y then
			local nx, ny = a.sortName, b.sortName
			if nx ~= ny then return nx < ny end
			return (a.id or 0) < (b.id or 0)
		end
		if x == nil then return false end -- empty last, either way
		if y == nil then return true end
		if asc then return x < y else return x > y end
	end)
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------

local Refresh

local function UpdateRows()
	local offset = FauxScrollFrame_GetOffset(scroll)
	local columns = COLUMNS[state.tab]
	for i = 1, ROWS do
		local button = rowButtons[i]
		local row = data[offset + i]
		if row then
			for c, fs in ipairs(button.cells) do
				local column = columns[c]
				if column then
					fs:SetWidth(column.width - 6)
					fs:SetText(row.show[c] or "")
					fs:Show()
				else
					fs:Hide()
				end
			end
			button.row = row
			button:Show()
		else
			button.row = nil
			button:Hide()
		end
	end
	FauxScrollFrame_Update(scroll, #data, ROWS, ROW_H)
end

-- place the cells of every row under their column headers
local function LayoutCells()
	local columns = COLUMNS[state.tab]
	for _, button in ipairs(rowButtons) do
		local x = 4
		for c, fs in ipairs(button.cells) do
			fs:ClearAllPoints()
			fs:SetPoint("LEFT", button, "LEFT", x, 0)
			x = x + (columns[c] and columns[c].width or 0)
		end
	end
end


local function UpdateHeaders()
	local columns = COLUMNS[state.tab]
	local sort = state.sort[state.tab]
	local x = LEFT
	for i, button in ipairs(headerButtons) do
		local column = columns[i]
		if column then
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -88)
			button:SetWidth(column.width)
			button.text:SetText(column.label)
			if sort.key == column.key then
				-- the auction house sort arrow; flipped for descending
				if sort.asc then button.arrow:SetTexCoord(0, 1, 0, 1) else button.arrow:SetTexCoord(0, 1, 1, 0) end
				button.arrow:Show()
			else
				button.arrow:Hide()
			end
			button.key = column.key
			button:Show()
			x = x + column.width
		else
			button:Hide()
		end
	end
	for i, tab in ipairs(TABS) do
		if tab == state.tab then tabButtons[i]:Disable() else tabButtons[i]:Enable() end
	end
	LayoutCells()
end


local function ResetScroll()
	FauxScrollFrame_SetOffset(scroll, 0)
	if scroll.ScrollBar then scroll.ScrollBar:SetValue(0) else scroll:SetVerticalScroll(0) end
end

function Refresh(rebuild)
	if not frame then return end
	if rebuild or not cache[state.tab] then cache[state.tab] = BUILD[state.tab]() end
	local all = cache[state.tab]
	local total = #all
	wipe(data)
	local query = state.query
	local filter = state.filter
	for _, row in ipairs(all) do
		if (query == "" or row.search:find(query, 1, true)) and (not filter or MatchesFilter(row, filter)) then
			data[#data + 1] = row
		end
	end
	SortRows(data)
	UpdateHeaders()
	countText:SetText(#data .. " of " .. total)
	if filter then
		filterText:SetText("|cffffd100" .. filter.label .. "|r  " .. Gray("(right-click a row or press Clear to remove)"))
		frame.clearFilter:Show()
	else
		filterText:SetText(Gray("Click a row to dig in. Click a column header to sort."))
		frame.clearFilter:Hide()
	end
	UpdateRows()
end

local function ShowTab(tab, filter)
	state.tab = tab
	state.filter = filter
	ResetScroll()
	Refresh(true)
end

local function OnRowClick(button, mouse)
	local row = button.row
	if not row then return end
	if mouse == "RightButton" then
		state.filter = nil
		Refresh()
	elseif IsShiftKeyDown() and row.openItems then
		ShowTab(row.openItems.tab, row.openItems.filter)
	elseif state.tab == "zones" then
		ShowTab("enemies", Filter("zone", { row.name, row.english }, "Zone: " .. row.name))
	elseif row.open then
		ShowTab(row.open.tab, row.open.filter)
	end
end

local function OnRowEnter(button)
	local row = button.row
	if not row then return end
	GameTooltip:SetOwner(button, "ANCHOR_CURSOR")
	if state.tab == "enemies" then
		GameTooltip:AddLine(row.name)
		GameTooltip:AddDoubleLine("NPC ID", tostring(row.id), 1, 0.82, 0, 1, 1, 1)
		local seen = ns.GetDB().seen[row.id]
		if seen then
			if seen.f then GameTooltip:AddDoubleLine("Family", seen.f, 1, 0.82, 0, 1, 1, 1) end
			if seen.sz and seen.sz ~= "" then GameTooltip:AddDoubleLine("Met in", (seen.z or "?") .. " / " .. seen.sz, 1, 0.82, 0, 1, 1, 1) end
		else
			GameTooltip:AddLine("Not met yet: type, level and zone are from the built-in list.", 0.6, 0.6, 0.6, true)
			if row.zone ~= "" then GameTooltip:AddDoubleLine("Lives in", row.zone, 1, 0.82, 0, 1, 1, 1) end
		end
		local seenRow = ns.GetDB().seen[row.id]
		local _, how = ns.Subtypes(row.id, row.name, seenRow and seenRow.m)
		if how then GameTooltip:AddDoubleLine("Subtype from", how, 1, 0.82, 0, 1, 1, 1) end
	elseif state.tab == "zones" then
		GameTooltip:AddLine(row.name)
		GameTooltip:AddLine("Click: the NPCs that live here and the enemies you met here", 1, 1, 1)
	elseif state.tab == "items" then
		local item = row.item
		GameTooltip:AddLine(ns.ItemIcon(item) .. " " .. item.name)
		GameTooltip:AddLine(item.effect, 1, 1, 1, true)
		GameTooltip:AddDoubleLine("Works on / in", row.condition, 1, 0.82, 0, 1, 1, 1)
		if item.items then
			GameTooltip:AddDoubleLine("Set", #item.items .. " pieces, bonus at " .. (item.need or 2), 1, 0.82, 0, 1, 1, 1)
		else
			GameTooltip:AddDoubleLine("Item ID", tostring(item.id), 1, 0.82, 0, 1, 1, 1)
		end
		if ns.IsWornItem(item) then GameTooltip:AddLine("You are wearing it", 0.3, 1, 0.3) end
		if row.open then GameTooltip:AddLine("Click: the places or enemies it works on", 0.6, 0.6, 0.6) end
	else
		GameTooltip:AddLine(row.name)
		if row.open and row.open ~= row.openItems then GameTooltip:AddLine("Click: list " .. row.what, 1, 1, 1) end
		if row.openItems then GameTooltip:AddLine("Shift-click: its " .. row.items .. (row.items == 1 and " item" or " items"), 1, 1, 1) end
	end
	GameTooltip:Show()
end

local function CreateList()
	frame = CreateFrame("Frame", "WAIAWAYList", UIParent, "BasicFrameTemplateWithInset")
	frame:SetSize(W, H)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:SetClampedToScreen(true)
	frame:Hide()
	if UISpecialFrames then tinsert(UISpecialFrames, "WAIAWAYList") end -- Escape closes it

	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", 0, -5)
	title:SetText("WAIAWAY - list")

	-- tabs
	for i, tab in ipairs(TABS) do
		local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
		button:SetSize(110, 22)
		button:SetText(TAB_TITLES[tab])
		button:SetPoint("TOPLEFT", LEFT + (i - 1) * 114, -30)
		button:SetScript("OnClick", function() ShowTab(tab, nil) end)
		tabButtons[i] = button
	end

	-- search
	searchBox = CreateFrame("EditBox", "WAIAWAYListSearch", frame, "SearchBoxTemplate")
	searchBox:SetSize(220, 20)
	searchBox:SetPoint("TOPRIGHT", -20, -31)
	searchBox:SetAutoFocus(false)
	searchBox:HookScript("OnTextChanged", function(self)
		state.query = strtrim(self:GetText() or ""):lower()
		ResetScroll()
		Refresh()
	end)
	searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

	-- filter line
	filterText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	filterText:SetPoint("TOPLEFT", LEFT + 2, -62)
	filterText:SetJustifyH("LEFT")
	local clear = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	clear:SetSize(60, 20)
	clear:SetText("Clear")
	clear:SetPoint("LEFT", filterText, "RIGHT", 8, 0)
	clear:SetScript("OnClick", function() state.filter = nil; Refresh() end)
	frame.clearFilter = clear

	-- column headers
	for i = 1, 5 do
		local button = CreateFrame("Button", nil, frame)
		button:SetHeight(20)
		local bg = button:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(1, 1, 1, 0.08)
		button.text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		button.text:SetPoint("LEFT", 4, 0)
		button.arrow = button:CreateTexture(nil, "OVERLAY")
		button.arrow:SetAtlas("auctionhouse-ui-sortarrow")
		button.arrow:SetSize(10, 6)
		button.arrow:SetPoint("LEFT", button.text, "RIGHT", 4, 0)
		button:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		button:SetScript("OnClick", function(self)
			local sort = state.sort[state.tab]
			if sort.key == self.key then sort.asc = not sort.asc else sort.key, sort.asc = self.key, true end
			Refresh()
		end)
		headerButtons[i] = button
	end

	-- rows
	scroll = CreateFrame("ScrollFrame", "WAIAWAYListScroll", frame, "FauxScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", LEFT, -110)
	scroll:SetPoint("BOTTOMRIGHT", -36, 32)
	scroll:SetScript("OnVerticalScroll", function(self, offset)
		FauxScrollFrame_OnVerticalScroll(self, offset, ROW_H, UpdateRows)
	end)
	for i = 1, ROWS do
		local button = CreateFrame("Button", nil, frame)
		button:SetSize(W - LEFT - 36, ROW_H)
		button:SetPoint("TOPLEFT", LEFT, -110 - (i - 1) * ROW_H)
		button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		button:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		if i % 2 == 0 then
			local stripe = button:CreateTexture(nil, "BACKGROUND")
			stripe:SetAllPoints()
			stripe:SetColorTexture(1, 1, 1, 0.03)
		end
		button.cells = {}
		for c = 1, 5 do
			local fs = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			fs:SetJustifyH("LEFT")
			fs:SetWordWrap(false)
			fs:SetHeight(ROW_H)
			button.cells[c] = fs
		end
		button:SetScript("OnClick", OnRowClick)
		button:SetScript("OnEnter", OnRowEnter)
		button:SetScript("OnLeave", function() GameTooltip:Hide() end)
		rowButtons[i] = button
	end

	countText = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	countText:SetPoint("BOTTOMLEFT", LEFT + 2, 12)
	local note = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	note:SetPoint("BOTTOMRIGHT", -20, 12)
	note:SetText("White: enemies you met (target, mouseover, nameplates). Gray: from the built-in list.")

	frame:SetScript("OnShow", function() wipe(cache); Refresh(true) end)
end

-- WAIAWAY.lua calls this when it remembers a new enemy
-- (and when your gear changes). Several in a row cost one rebuild, a few seconds later.
local refreshPending = false
function ns.ListSeenChanged()
	wipe(cache)
	if not (frame and frame:IsShown()) or refreshPending then return end
	refreshPending = true
	C_Timer.After(3, function()
		refreshPending = false
		if frame:IsShown() then Refresh(true) end
	end)
end

function ns.ToggleList()
	if not frame then CreateList() end
	frame:SetShown(not frame:IsShown())
end
