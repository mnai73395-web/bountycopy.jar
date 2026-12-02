-- Offline earnings (prompt 1, section 7.8). Server time only.
-- At leave (and every 60 s) the server saves offlineIncomePerSec = pen income x permanent
-- multipliers (no friend bonus, no temporary boosts) and lastSeen. On join:
-- earned = min(secondsAway, maxHours * 3600) * offlineIncomePerSec * rate.
-- The amount waits in pendingOffline until CLAIM (1x) or CLAIM x2 (Robux, ProcessReceipt).
-- Closing the window or leaving credits 1x on the next join: never lost, never doubled.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local OfflineConfig = require(Shared.Config.OfflineConfig)
local Remotes = require(Shared.Remotes)
local State = require(script.Parent.State)

local Offline = {}

function Offline.snapshot(player: Player)
	local data = State.get(player)
	if not data then
		return
	end
	data.offlineIncomePerSec = State.penIncomeBase(data) * State.permanentCashMultiplier(player)
	data.lastSeen = os.time()
end

-- called right after the profile loads
function Offline.onJoin(player: Player)
	local data = State.get(player)
	if not data then
		return
	end
	-- an unclaimed amount from last time is credited at 1x now
	if (data.pendingOffline or 0) > 0 then
		data.money += data.pendingOffline
		data.pendingOffline = 0
	end
	local earned, away, capped = 0, 0, false
	if data.lastSeen then
		away = math.max(0, os.time() - data.lastSeen)
		if away >= OfflineConfig.minMinutes * 60 then
			local cap = OfflineConfig.maxHours * 3600
			capped = away >= cap
			earned = math.min(away, cap) * (data.offlineIncomePerSec or 0) * OfflineConfig.rate
		end
	end
	data.lastSeen = os.time()
	if earned > 0 then
		data.pendingOffline = earned
		Remotes.event("OfflineInfo"):FireClient(player, {
			earned = earned,
			away = away,
			capped = capped,
			rate = OfflineConfig.rate,
			maxHours = OfflineConfig.maxHours,
			productId = OfflineConfig.doubleProductId,
			price = OfflineConfig.doublePriceFallback,
			perHour = (data.offlineIncomePerSec or 0) * OfflineConfig.rate * 3600,
		})
	end
	State.dirty(player)
end

-- CLAIM (1x). CLAIM x2 is granted by Products.ProcessReceipt.
function Offline.claim(player: Player)
	local data = State.get(player)
	if not data or (data.pendingOffline or 0) <= 0 then
		return
	end
	data.money += data.pendingOffline
	data.pendingOffline = 0
	State.dirty(player)
end

function Offline.claimDouble(player: Player): boolean
	local data = State.get(player)
	if not data or (data.pendingOffline or 0) <= 0 then
		return false
	end
	data.money += data.pendingOffline * 2
	data.pendingOffline = 0
	State.dirty(player)
	return true
end

Remotes.event("ClaimOffline").OnServerEvent:Connect(function(player, double)
	if not State.rateLimit(player, "ClaimOffline", 0.5) then
		return
	end
	if double ~= nil and type(double) ~= "boolean" then
		return
	end
	if double == true then
		-- the client prompts the purchase itself; the grant happens in ProcessReceipt
		return
	end
	Offline.claim(player)
end)

return Offline
