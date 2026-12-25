--[[ WAIAWAY - glow on the items in your bags and character sheet that work where you are or on your target ]]--

-- WAIAWAY.lua hands over what the lines found: ns.SetHighlight("location", items) and ns.SetHighlight("target", items)
-- (the target only when it is an NPC you can attack: item effects do not work on players). This file marks those
-- items in the game's own bag windows (one bag or all bags in one) and on the character sheet. Bag addons that
-- draw their own buttons (Bagnon, Baganator...) are not covered.

local _, ns = ...

local COLORS = {
	location = { 0.30, 1.00, 0.35 }, -- works here
	target = { 1.00, 0.50, 0.15 }, -- works on your target
	both = { 1.00, 0.85, 0.20 },
}
local LABELS = {
	location = "works here",
	target = "works on your target",
	both = "works here and on your target",
}

local sources = { location = {}, target = {} } -- [source] = list of Items.lua entries
local targetMaybe -- the dungeon's enemy types, when the target is hidden and its items only MAY work
local active = {} -- [itemID] = "location" / "target" / "both"
local signature = { location = "", target = "" }
local glows = setmetatable({}, { __mode = "k" }) -- [button] = texture (kept here, not on the button: no taint)
local paperButtons = setmetatable({}, { __mode = "k" })
local hookedBags = setmetatable({}, { __mode = "k" })

local function Enabled()
	return not (WAIAWAYDB and WAIAWAYDB.highlight == false)
end

local function ItemIDs(item)
	return item.items or { item.id }
end

local function Rebuild()
	wipe(active)
	for source, items in pairs(sources) do
		for _, item in ipairs(items) do
			for _, id in ipairs(ItemIDs(item)) do
				local was = active[id]
				active[id] = (was and was ~= source) and "both" or source
			end
		end
	end
end

local function Glow(button, itemID)
	local kind = Enabled() and itemID and active[itemID]
	local tex = glows[button]
	if not kind then
		if tex then tex:Hide() end
		return
	end
	if not tex then
		tex = button:CreateTexture(nil, "OVERLAY", nil, 7)
		tex:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		tex:SetBlendMode("ADD")
		tex:SetPoint("CENTER")
		glows[button] = tex
	end
	local w, h = button:GetSize()
	tex:SetSize((w or 37) * 1.8, (h or 37) * 1.8)
	local c = COLORS[kind]
	tex:SetVertexColor(c[1], c[2], c[3], 1)
	tex:Show()
end

-- ---------------------------------------------------------------- bags
local function BagItemID(button)
	local okBag, bag = pcall(button.GetBagID, button)
	if not okBag or bag == nil then return nil end
	local slot = button:GetID()
	if C_Container and C_Container.GetContainerItemID then
		local ok, id = pcall(C_Container.GetContainerItemID, bag, slot)
		if ok then return id end
	end
	return nil
end

-- READ ONLY. Never call Blizzard's bag helpers here (ContainerFrameUtil_EnumerateContainerFrames, a window's
-- EnumerateValidItems / GetBagSize): they fill caches the first time they run (the list of bag windows, frame.size).
-- When an addon runs them first, those caches are tainted, the bag buttons set up from them are tainted, and using
-- an item from the bags gets "WAIAWAY has been blocked from an action only available to the Blizzard UI" (1.14).
-- So: the window's own button list (frame.Items), the buttons it shows, and nothing written anywhere.
local function UpdateBagFrame(frame)
	local items = type(frame) == "table" and rawget(frame, "Items")
	if type(items) ~= "table" then return end
	pcall(function()
		for _, button in ipairs(items) do
			Glow(button, button:IsShown() and BagItemID(button) or nil)
		end
	end)
end

local function EachBagFrame(fn)
	local seen = {}
	local function Visit(frame)
		if type(frame) == "table" and not seen[frame] then seen[frame] = true; fn(frame) end
	end
	local box = _G.ContainerFrameContainer
	local list = type(box) == "table" and rawget(box, "ContainerFrames")
	if type(list) == "table" then
		for _, frame in ipairs(list) do Visit(frame) end
	end
	for i = 1, (NUM_CONTAINER_FRAMES or 13) do Visit(_G["ContainerFrame" .. i]) end
	Visit(_G.ContainerFrameCombinedBags)
end

local function HookBags()
	EachBagFrame(function(frame)
		if hookedBags[frame] or type(frame.UpdateItems) ~= "function" then return end
		hookedBags[frame] = true
		hooksecurefunc(frame, "UpdateItems", UpdateBagFrame)
	end)
end

-- ---------------------------------------------------------------- character sheet
local function PaperItemID(button)
	local ok, id = pcall(GetInventoryItemID, "player", button:GetID())
	return ok and id or nil
end

local function OnPaperSlot(button)
	paperButtons[button] = true
	pcall(Glow, button, PaperItemID(button))
end

local paperHooked = false
local function HookPaperDoll()
	if paperHooked or type(PaperDollItemSlotButton_Update) ~= "function" then return end
	paperHooked = true
	hooksecurefunc("PaperDollItemSlotButton_Update", OnPaperSlot)
end

-- ---------------------------------------------------------------- refresh
local function RefreshAll()
	EachBagFrame(function(frame)
		if frame:IsShown() then UpdateBagFrame(frame) end
	end)
	for button in pairs(paperButtons) do Glow(button, PaperItemID(button)) end
end
ns.RefreshHighlights = RefreshAll

-- items: a list of Items.lua entries (nil / empty = none)
-- what you carry (bags 0 to the last bag, and your gear): [itemID] = "worn" / "bag", rebuilt when either changes
local owned
local function Owned()
	if owned then return owned end
	owned = {}
	if C_Container and C_Container.GetContainerNumSlots then
		for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) do
			local okN, n = pcall(C_Container.GetContainerNumSlots, bag)
			for slot = 1, (okN and type(n) == "number" and n or 0) do
				local ok, id = pcall(C_Container.GetContainerItemID, bag, slot)
				if ok and type(id) == "number" and not owned[id] then owned[id] = "bag" end
			end
		end
	end
	for slot = 1, 19 do
		local ok, id = pcall(GetInventoryItemID, "player", slot)
		if ok and type(id) == "number" then owned[id] = "worn" end
	end
	return owned
end

-- the Items.lua entries that work right now and that you carry, worn ones first:
-- { { item = entry, id = the piece you have, kind = "location" / "target" / "both", worn = true / false }, ... }
function ns.OwnedMatches()
	local have = Owned()
	local out, seen, shownIds = {}, {}, {}
	for _, source in ipairs({ "target", "location" }) do
		for _, item in ipairs(sources[source]) do
			if not seen[item] then
				local first, worn
				for _, id in ipairs(ItemIDs(item)) do
					if have[id] then
						first = first or id
						if have[id] == "worn" then worn = true end
					end
				end
				if first and not shownIds[first] then
					shownIds[first] = true
					seen[item] = true
					out[#out + 1] = { item = item, id = first, kind = active[first] or source, worn = worn or false }
				end
			end
		end
	end
	table.sort(out, function(a, b)
		if a.worn ~= b.worn then return a.worn end
		return a.item.name < b.item.name
	end)
	return out, targetMaybe
end

local function Changed()
	if ns.OnMatchesChanged then pcall(ns.OnMatchesChanged) end
end

-- items: a list of Items.lua entries (nil / empty = none); maybe: for the target, the dungeon's enemy types when
-- the game hides the target (the items then MAY work on it)
function ns.SetHighlight(source, items, maybe)
	items = items or {}
	local ids = {}
	for _, item in ipairs(items) do ids[#ids + 1] = item.id end
	table.sort(ids)
	local sig = table.concat(ids, ",") .. "|" .. tostring(maybe)
	if sig == signature[source] then return end
	signature[source] = sig
	sources[source] = items
	if source == "target" then targetMaybe = maybe end
	Rebuild()
	RefreshAll()
	Changed()
end

-- one line in the item tooltip of a marked item
local function OnItemTooltip(tooltip, data)
	if not Enabled() or tooltip ~= GameTooltip then return end
	local id = data and data.id
	if (issecretvalue and issecretvalue(id)) or id == nil then return end
	local kind = active[id]
	if not kind then return end
	local c = COLORS[kind]
	local label = LABELS[kind]
	if targetMaybe and kind ~= "location" then
		label = label:gsub("works on your target", "may work on your target (" .. targetMaybe .. ")")
	end
	tooltip:AddLine("WAIAWAY: " .. label, c[1], c[2], c[3])
end

-- for /waiaway debug: what the glow knows and what it found in your bags and gear
local tooltipHooked, hookedAt = false, nil
function ns.HighlightDebug()
	local hooked, shown = 0, 0
	for _ in pairs(hookedBags) do hooked = hooked + 1 end
	for _, tex in pairs(glows) do if tex:IsShown() then shown = shown + 1 end end
	local marked = { location = 0, target = 0 }
	for source, items in pairs(sources) do marked[source] = #items end
	-- matching items you have: bags 0-4 and the 19 gear slots
	local have = {}
	if C_Container and C_Container.GetContainerNumSlots then
		for bag = 0, 4 do
			local okN, n = pcall(C_Container.GetContainerNumSlots, bag)
			for slot = 1, (okN and n or 0) do
				local ok, id = pcall(C_Container.GetContainerItemID, bag, slot)
				if ok and id and active[id] then have[#have + 1] = id .. " in bag " .. bag .. " (" .. active[id] .. ")" end
			end
		end
	end
	for slot = 1, 19 do
		local ok, id = pcall(GetInventoryItemID, "player", slot)
		if ok and id and active[id] then have[#have + 1] = id .. " worn (" .. active[id] .. ")" end
	end
	return string.format("glow %s, hooked at login %s: bag windows %d, character sheet %s, tooltip %s; matching here %d, "
		.. "on target %d; glowing buttons %d; matching items you carry: %s",
		Enabled() and "on" or "off", tostring(hookedAt), hooked, tostring(paperHooked), tostring(tooltipHooked),
		marked.location, marked.target, shown, #have > 0 and table.concat(have, ", ") or "none")
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:RegisterEvent("BAG_UPDATE_DELAYED")
loader:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
loader:SetScript("OnEvent", function(_, event)
	owned = nil
	if event ~= "PLAYER_LOGIN" then Changed(); return end
	hookedAt = "yes"
	HookBags()
	HookPaperDoll()
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
		tooltipHooked = pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, function(tooltip, data)
			pcall(OnItemTooltip, tooltip, data)
		end)
	end
	RefreshAll()
	Changed()
end)
