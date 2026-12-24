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

local function UpdateBagFrame(frame)
	if not (frame and frame.EnumerateValidItems) then return end
	pcall(function()
		for _, button in frame:EnumerateValidItems() do Glow(button, BagItemID(button)) end
	end)
end

local function EachBagFrame(fn)
	local seen = {}
	if ContainerFrameUtil_EnumerateContainerFrames then
		pcall(function()
			for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
				if not seen[frame] then seen[frame] = true; fn(frame) end
			end
		end)
	end
	for i = 1, (NUM_CONTAINER_FRAMES or 13) do
		local frame = _G["ContainerFrame" .. i]
		if frame and not seen[frame] then seen[frame] = true; fn(frame) end
	end
	local combined = _G.ContainerFrameCombinedBags
	if combined and not seen[combined] then fn(combined) end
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
function ns.SetHighlight(source, items)
	items = items or {}
	local ids = {}
	for _, item in ipairs(items) do ids[#ids + 1] = item.id end
	table.sort(ids)
	local sig = table.concat(ids, ",")
	if sig == signature[source] then return end
	signature[source] = sig
	sources[source] = items
	Rebuild()
	RefreshAll()
end

-- one line in the item tooltip of a marked item
local function OnItemTooltip(tooltip, data)
	if not Enabled() or tooltip ~= GameTooltip then return end
	local id = data and data.id
	if (issecretvalue and issecretvalue(id)) or id == nil then return end
	local kind = active[id]
	if not kind then return end
	local c = COLORS[kind]
	tooltip:AddLine("WAIAWAY: " .. LABELS[kind], c[1], c[2], c[3])
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
	HookBags()
	HookPaperDoll()
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
		pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, function(tooltip, data)
			pcall(OnItemTooltip, tooltip, data)
		end)
	end
	RefreshAll()
end)
