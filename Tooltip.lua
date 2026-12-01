-- Item tooltips on the Tier 0.5 chains.
--
-- Attune shows an item step's tooltip beside the step, and the game's Equipped
-- comparison then opens over the chain. For the item steps this addon added:
--   1. the tooltip and its comparison go outside Attune's window, so the chain
--      stays in view, and
--   2. the tooltip ends with a "How to get it" block: where the item comes from,
--      how it binds, and its auction price when it can be traded.
--
-- Attune's own steps are untouched. Nothing here changes Attune's cells: it reads
-- which cell is being hovered and moves the game tooltip.

local ADDON, NS = ...

local itemSteps = NS.itemSteps
if type(itemSteps) ~= "table" or type(Attune_CreateNode) ~= "function" or not hooksecurefunc then
	return
end

local GAP = 6

-------------------------------------------------------------------------
-- Which chain cell belongs to which item
-------------------------------------------------------------------------

-- Attune reuses one frame per step ID across every chain, so the entry is rewritten
-- on each draw: our item's ID, or nil when the frame is showing someone else's step.
local cellItem = setmetatable({}, { __mode = "k" })
-- The OnEnter script as it was after our hook went on. Attune sets the script again
-- on each draw, which drops the hook, so a different script means hook again.
local hookedScript = setmetatable({}, { __mode = "k" })

local arrange

local function onCellEnter(cell)
	if cellItem[cell] == nil then return end
	arrange(cell)
	-- The comparison can open a frame later, and the tooltip has its final width by then.
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function() arrange(cell) end)
	end
end

hooksecurefunc("Attune_CreateNode", function(step)
	if type(step) ~= "table" or step.ID == nil then return end
	local cell = _G["Attune_Node_" .. tostring(step.ID)]
	if type(cell) ~= "table" or type(cell.HookScript) ~= "function" then return end
	cellItem[cell] = itemSteps[step]
	if cellItem[cell] ~= nil and cell:GetScript("OnEnter") ~= hookedScript[cell] then
		cell:HookScript("OnEnter", onCellEnter)
		hookedScript[cell] = cell:GetScript("OnEnter")
	end
end)

-------------------------------------------------------------------------
-- Placement
-------------------------------------------------------------------------

-- The window a cell sits in: the last frame before UIParent.
local function windowOf(frame)
	for _ = 1, 24 do
		local parent = frame:GetParent()
		if parent == nil or parent == UIParent then return frame end
		frame = parent
	end
	return nil
end

-- Width on screen, in the same units for every frame whatever its scale.
local function screenWidth(frame, fallback)
	local width = frame:GetWidth()
	if width == nil or width < 20 then width = fallback or 0 end
	return width * frame:GetEffectiveScale()
end

-- Puts the tooltip against the outside of Attune's window, top edges level, with the
-- comparison tooltips beyond it. Right of the window when everything fits there, else
-- left. When neither side has the room, nothing is moved and the game's placement stands.
arrange = function(cell)
	local tip = GameTooltip
	if tip:GetOwner() ~= cell or cellItem[cell] == nil then return end
	local window = windowOf(cell)
	if window == nil or window:GetLeft() == nil then return end

	local pair = tip.shoppingTooltips
	local first = type(pair) == "table" and pair[1] or nil
	local second = type(pair) == "table" and pair[2] or nil
	local firstShown = first ~= nil and first:IsShown()
	local secondShown = firstShown and second ~= nil and second:IsShown()

	local need = screenWidth(tip, 320) + GAP * tip:GetEffectiveScale()
	if firstShown then need = need + screenWidth(first, 320) end
	if secondShown then need = need + screenWidth(second, 320) end

	local scale = window:GetEffectiveScale()
	local roomLeft = window:GetLeft() * scale
	local roomRight = UIParent:GetWidth() * UIParent:GetEffectiveScale() - window:GetRight() * scale

	local side
	if need <= roomRight then
		side = "right"
	elseif need <= roomLeft then
		side = "left"
	else
		return
	end

	local near = side == "right" and "TOPLEFT" or "TOPRIGHT"
	local far = side == "right" and "TOPRIGHT" or "TOPLEFT"
	tip:ClearAllPoints()
	tip:SetPoint(near, window, far, side == "right" and GAP or -GAP, 0)
	if firstShown then
		first:ClearAllPoints()
		first:SetPoint(near, tip, far, 0, 0)
		if secondShown then
			second:ClearAllPoints()
			second:SetPoint(near, first, far, 0, 0)
		end
	end
end

-- The game places the comparison while it fills the item tooltip, and again whenever
-- the tooltip refreshes. Each time, ours are put back.
local function afterCompareAnchored(tooltip)
	if tooltip ~= GameTooltip then return end
	local cell = tooltip:GetOwner()
	if cell ~= nil and cellItem[cell] ~= nil then
		arrange(cell)
	end
end

if type(TooltipComparisonManager) == "table" and type(TooltipComparisonManager.AnchorShoppingTooltips) == "function" then
	hooksecurefunc(TooltipComparisonManager, "AnchorShoppingTooltips", function(manager)
		afterCompareAnchored(manager.tooltip)
	end)
elseif type(GameTooltip_AnchorComparisonTooltips) == "function" then
	hooksecurefunc("GameTooltip_AnchorComparisonTooltips", afterCompareAnchored)
end

-------------------------------------------------------------------------
-- How to get it
-------------------------------------------------------------------------

local function money(copper)
	if GetMoneyString then return GetMoneyString(copper, true) end
	if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then return C_CurrencyInfo.GetCoinTextureString(copper) end
	return string.format("%dg %ds", math.floor(copper / 10000), math.floor(copper / 100) % 100)
end

-- The price from Auctionator's last scan, as a line of text.
local function auctionLine(id)
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not api or not api.GetAuctionPriceByItemID then
		return "Check the auction house."
	end
	local ok, price = pcall(api.GetAuctionPriceByItemID, ADDON, id)
	if ok and type(price) == "number" and price > 0 then
		return "Auction house: " .. money(price)
	end
	return "Auction house: none in Auctionator's last scan"
end

-- Lines for one item: { text, r, g, b }.
function NS.HowToGet(id)
	local lines = {}
	local function add(text, r, g, b)
		lines[#lines + 1] = { text, r or 1, g or 1, b or 1 }
	end

	local source = NS.SOURCES[id]
	local material = NS.MATERIALS[id]
	local tradeable = false
	if source then
		if source.boss then
			add(source.boss .. ", " .. source.place)
		else
			add("Trash in " .. source.trash)
		end
		if source.boe then
			add("Binds when equipped. It can be traded or bought.", 0.6, 0.6, 0.6)
			tradeable = true
		else
			add("Binds when picked up. You have to loot it yourself.", 0.6, 0.6, 0.6)
		end
	elseif material then
		add(material[1])
		tradeable = material[2]
	else
		return lines
	end
	if tradeable then
		add(auctionLine(id), 0.4, 0.8, 1)
	end
	return lines
end

local function onItemTooltip(tooltip)
	if tooltip ~= GameTooltip then return end
	local cell = tooltip:GetOwner()
	local id = cell ~= nil and cellItem[cell] or nil
	if id == nil then return end
	local lines = NS.HowToGet(id)
	if #lines == 0 then return end
	tooltip:AddLine(" ")
	tooltip:AddLine("How to get it", 1, 0.82, 0)
	for _, line in ipairs(lines) do
		tooltip:AddLine(line[1], line[2], line[3], line[4], true)
	end
end

-- The same two ways the game offers for adding to an item tooltip, newest first.
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, onItemTooltip)
else
	GameTooltip:HookScript("OnTooltipSetItem", onItemTooltip)
end
