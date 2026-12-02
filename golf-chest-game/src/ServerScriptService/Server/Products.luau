-- Products: every Robux purchase goes through one ProcessReceipt (idempotent by receipt id).
-- Luck Hit (prompt 1, section 7.10), CLAIM x2 for offline money (7.8), boost packs, gamepasses.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ProductConfig = require(Shared.Config.ProductConfig)
local OfflineConfig = require(Shared.Config.OfflineConfig)
local Remotes = require(Shared.Remotes)
local State = require(script.Parent.State)
local Offline = require(script.Parent.Offline)

local Products = {}

local KEEP_RECEIPTS = 100

local function grant(player: Player, productId: number): boolean
	local data = State.get(player)
	if not data then
		return false
	end
	if productId == ProductConfig.LuckHit.productId and productId ~= 0 then
		data.luckCharges += 1
		State.toast(player, "LUCK HIT ARMED", "luck")
		return true
	end
	if productId == OfflineConfig.doubleProductId and productId ~= 0 then
		if (data.pendingOffline or 0) > 0 then
			return Offline.claimDouble(player)
		end
		return true -- nothing left to double (already credited); the purchase still completes
	end
	for _, pack in ProductConfig.BoostPacks do
		if pack.productId ~= 0 and productId == pack.productId then
			data.boosts.trainingUntil = math.max(os.time(), data.boosts.trainingUntil or 0) + pack.amount * 60
			State.toast(player, "BOOST x2 +" .. pack.amount .. "m", "reward")
			return true
		end
	end
	return false
end

MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and State.get(player)
	if not player or not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- retried on the next join
	end
	if table.find(data.receipts, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- already given
	end
	local ok, granted = pcall(grant, player, receipt.ProductId)
	if not ok or not granted then
		warn("[Products] grant failed", receipt.ProductId, granted)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(data.receipts, receipt.PurchaseId)
	while #data.receipts > KEEP_RECEIPTS do
		table.remove(data.receipts, 1)
	end
	State.dirty(player)
	-- save right away so a crash cannot grant twice
	local saveNow = Products.saveNow
	if saveNow then
		saveNow(player)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- gamepasses: checked on join and after an in-game purchase
function Products.refreshPasses(player: Player)
	local s = State.sess(player)
	for key, pass in ProductConfig.Gamepasses do
		if pass.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			s.passes[key] = ok and owns == true
		else
			s.passes[key] = false
		end
	end
	State.dirty(player)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if purchased then
		for key, pass in ProductConfig.Gamepasses do
			if pass.id == passId then
				State.sess(player).passes[key] = true
				State.dirty(player)
			end
		end
	end
end)

-- the client asks for a prompt; the server prompts (so only real product ids are used)
Remotes.event("BuyProduct").OnServerEvent:Connect(function(player, kind, key)
	if not State.rateLimit(player, "BuyProduct", 1) or type(kind) ~= "string" then
		return
	end
	local id = 0
	if kind == "LuckHit" then
		id = ProductConfig.LuckHit.productId
	elseif kind == "OfflineDouble" then
		id = OfflineConfig.doubleProductId
	elseif kind == "BoostPack" and type(key) == "string" then
		for _, pack in ProductConfig.BoostPacks do
			if pack.id == key then
				id = pack.productId
			end
		end
	elseif kind == "Gamepass" and type(key) == "string" and ProductConfig.Gamepasses[key] then
		local passId = ProductConfig.Gamepasses[key].id
		if passId ~= 0 then
			MarketplaceService:PromptGamePassPurchase(player, passId)
		else
			State.toast(player, "PASS NOT SET UP YET", "error")
		end
		return
	else
		return
	end
	if id == 0 then
		State.toast(player, "PRODUCT NOT SET UP YET", "error")
		return
	end
	MarketplaceService:PromptProductPurchase(player, id)
end)

return Products
