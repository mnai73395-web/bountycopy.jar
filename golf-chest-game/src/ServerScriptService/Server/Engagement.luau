-- Engagement (prompt 1, sections 7.7.2-7.7.4): friend bonus, daily reward, one-time free pet.
-- Everything is decided on the server; the client only shows it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local E = require(Shared.Config.EngagementConfig)
local Remotes = require(Shared.Remotes)
local State = require(script.Parent.State)

local Engagement = {}

-- rollFreePet comes from the lucky system (phase 3). Set by Main.
Engagement.rollFreePet = function(player: Player, source: string): any?
	return nil
end
Engagement.payload = nil :: ((any, any) -> any)?
-- called when a pet reward is delivered (the client plays the gift-box animation)
local function deliverPet(player: Player, roll: any, source: string): boolean
	local rec = State.addPet(player, roll.petId, roll.variant, source)
	if not rec then
		return false
	end
	local result = Engagement.payload and Engagement.payload(rec, roll) or { source = source, pet = { uid = rec.uid, id = rec.petId, variant = roll.variant }, oddsDenominator = roll.finalN }
	Remotes.event("SwingResult"):FireClient(player, result)
	return true
end

----------------------------------------------------------------------------------------
-- Friend bonus: +10 % per friend in the server, capped at 5
----------------------------------------------------------------------------------------
local function areFriends(a: Player, b: Player): boolean
	local ok, result = pcall(function()
		return a:IsFriendsWith(b.UserId)
	end)
	return ok and result == true
end

local function recomputeFriends()
	local list = Players:GetPlayers()
	for _, p in list do
		local s = State.sess(p)
		local before = State.friendCount(p)
		for _, q in list do
			if q ~= p and s.friends[q.UserId] == nil then
				-- cache per pair, recomputed only for new pairs
				local f = areFriends(p, q)
				s.friends[q.UserId] = f and q.Name or false
			end
		end
		-- drop players who left, and false entries do not count
		for uid, name in s.friends do
			if name == false or not Players:GetPlayerByUserId(uid) then
				s.friends[uid] = nil
			end
		end
		local after = State.friendCount(p)
		if after ~= before then
			local names = {}
			for _, name in s.friends do
				table.insert(names, name)
			end
			Remotes.event("FriendBonus"):FireClient(p, after, State.friendBonus(p), E.FriendBonus.mode, names, after > before)
			State.dirty(p)
		end
	end
end
Players.PlayerAdded:Connect(function()
	task.defer(recomputeFriends)
end)
Players.PlayerRemoving:Connect(function(left)
	for _, p in Players:GetPlayers() do
		local s = State.session[p]
		if s then
			s.friends[left.UserId] = nil
		end
	end
	task.defer(recomputeFriends)
end)
Engagement.recomputeFriends = recomputeFriends

----------------------------------------------------------------------------------------
-- Daily reward: one claim per UTC day, streak 1..7, a missed day resets to day 1
----------------------------------------------------------------------------------------
local function grantDailyItem(player: Player, data: any, item: any)
	if item.kind == "money" then
		local perSec = State.incomePerSec(player)
		local amount = math.max(E.Daily.minMoney, perSec * item.minutes * 60)
		data.money += amount
		return "+$" .. require(Shared.Format).number(amount)
	elseif item.kind == "trainingBoost" then
		data.boosts.trainingUntil = math.max(os.time(), data.boosts.trainingUntil or 0) + item.minutes * 60
		return "BOOST x2 " .. item.minutes .. "m"
	elseif item.kind == "luckBoost" then
		data.boosts.luckUntil = math.max(os.time(), data.boosts.luckUntil or 0) + item.minutes * 60
		data.boosts.luckMultiplier = item.multiplier or 2
		return "LUCK x2 " .. item.minutes .. "m"
	elseif item.kind == "extraChest" then
		data.extraSwings += item.count or 1
		return "+1 CHEST"
	elseif item.kind == "pet" then
		local roll = Engagement.rollFreePet(player, item.source or "daily7")
		if roll and not deliverPet(player, roll, "daily7") then
			table.insert(data.pendingRewards, { kind = "pet", roll = roll, source = "daily7" })
		end
		return "FREE PET"
	end
	return ""
end

function Engagement.claimDaily(player: Player): boolean
	local data = State.get(player)
	if not data then
		return false
	end
	local today = State.utcDay()
	if data.lastDailyDay == today then
		return false
	end
	if data.lastDailyDay == today - 1 then
		data.dailyStreak = (data.dailyStreak % 7) + 1
	else
		data.dailyStreak = 1
	end
	data.lastDailyDay = today
	local results = {}
	for _, item in E.Daily.days[data.dailyStreak] do
		table.insert(results, grantDailyItem(player, data, item))
	end
	State.toast(player, "DAY " .. data.dailyStreak .. ": " .. table.concat(results, " + "), "reward")
	State.dirty(player)
	return true
end

----------------------------------------------------------------------------------------
-- Free pet: once, after 20 minutes of active play (AFK pauses the timer)
----------------------------------------------------------------------------------------
local lastPos: { [Player]: Vector3 } = {}

function Engagement.markActive(player: Player)
	State.sess(player).lastActive = os.clock()
end

function Engagement.claimFreePet(player: Player): boolean
	local data = State.get(player)
	if not data or data.freePetClaimed then
		return false
	end
	if data.activePlaySeconds < E.FreePet.minutesToUnlock * 60 then
		return false
	end
	local roll = Engagement.rollFreePet(player, "start")
	if not roll then
		return false
	end
	data.freePetClaimed = true -- saved for good: one free pet per player, ever
	if not deliverPet(player, roll, "start") then
		table.insert(data.pendingRewards, { kind = "pet", roll = roll, source = "start" })
		State.toast(player, "BACKPACK FULL - PET WAITING", "info")
	end
	State.dirty(player)
	return true
end

-- delivers rewards that waited for backpack room
function Engagement.flushPending(player: Player)
	local data = State.get(player)
	if not data or #data.pendingRewards == 0 then
		return
	end
	while #data.pendingRewards > 0 and not State.backpackFull(data) do
		local r = table.remove(data.pendingRewards, 1)
		if r.kind == "pet" then
			deliverPet(player, r.roll, r.source)
		end
	end
	State.dirty(player)
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 then
		return
	end
	acc -= 1
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local data = State.get(player)
		local s = State.session[player]
		if data and s then
			-- movement counts as activity (checked on the server, not trusted from the client)
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				local p = hrp.Position
				if lastPos[player] and (p - lastPos[player]).Magnitude > 2 then
					s.lastActive = now
				end
				lastPos[player] = p
			end
			if not data.freePetClaimed and now - (s.lastActive or 0) <= E.FreePet.activeWindow then
				local need = E.FreePet.minutesToUnlock * 60
				if data.activePlaySeconds < need then
					data.activePlaySeconds += 1
					if data.activePlaySeconds % 5 == 0 or data.activePlaySeconds >= need then
						State.dirty(player)
					end
				end
			end
			Engagement.flushPending(player)
		end
	end
end)
Players.PlayerRemoving:Connect(function(p)
	lastPos[p] = nil
end)

Remotes.event("ClaimDaily").OnServerEvent:Connect(function(player)
	if State.rateLimit(player, "ClaimDaily", 1) then
		Engagement.claimDaily(player)
	end
end)
Remotes.event("ClaimFreePet").OnServerEvent:Connect(function(player)
	if State.rateLimit(player, "ClaimFreePet", 1) then
		Engagement.claimFreePet(player)
	end
end)

return Engagement
