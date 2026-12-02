-- Economy: the core money loop (prompt 1, section 7.3).
-- The only sources of money are pets standing in pens (every second) and selling pets.
-- Remotes: EquipAnimal, PlaceAnimal, PickUpAnimal, SellAnimal, SellAll, EquipBest, LockAnimal,
-- BuyChest, EquipChest, SetSlider. The server is the only place that changes money.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage.Shared
local P = require(Shared.Config.ProgressionConfig)
local Catalog = require(Shared.PetCatalog)
local Remotes = require(Shared.Remotes)
local State = require(script.Parent.State)
local PenService = require(script.Parent.PenService)

local Economy = {}
Economy.onPlaced = Instance.new("BindableEvent") -- (player, uid)
Economy.onIncome = Instance.new("BindableEvent") -- (player, amount)
local rng = Random.new()

local function isUid(v: any): boolean
	return type(v) == "string" and #v > 0 and #v <= 64
end

local function publish(player: Player)
	local data = State.get(player)
	if data then
		PenService.publish(player, data, State.findPet)
	end
end
Economy.publish = publish

local function sellValue(rec: any): number
	return Catalog.incomePerSec(rec) * P.sellSeconds
end

-- puts a pet from the backpack into the pen at a point (already validated)
local function placeAt(player: Player, data: any, rec: any, point: Vector3): boolean
	if State.inPen(data, rec.uid) then
		return false
	end
	if #data.pen >= P.penCapacity(data.practiceLevel) then
		State.toast(player, "PEN FULL", "error")
		return false
	end
	table.insert(data.pen, rec.uid)
	rec.new = nil
	Economy.onPlaced:Fire(player, rec.uid)
	publish(player)
	Remotes.event("PetPlaced"):FireAllClients(player.UserId, rec.uid, rec.petId, { giant = rec.giant, gold = rec.gold, diamond = rec.diamond }, point)
	State.dirty(player)
	return true
end

function Economy.equip(player: Player, uid: string): boolean
	local data = State.get(player)
	local rec = data and State.findPet(data, uid)
	if not rec then
		return false
	end
	local point = PenService.randomPoint(player, rng)
	if not point then
		return false
	end
	return placeAt(player, data, rec, point)
end

function Economy.place(player: Player, uid: string, point: Vector3): boolean
	local data = State.get(player)
	local rec = data and State.findPet(data, uid)
	if not rec then
		return false
	end
	if not PenService.contains(player, point, 1) then
		return false
	end
	return placeAt(player, data, rec, point)
end

function Economy.pickUp(player: Player, uid: string): boolean
	local data = State.get(player)
	if not data then
		return false
	end
	local i = table.find(data.pen, uid)
	if not i then
		return false
	end
	if State.backpackFull(data) then
		State.toast(player, "BACKPACK FULL", "error")
		return false
	end
	table.remove(data.pen, i)
	Remotes.event("PetPlaced"):FireAllClients(player.UserId, uid, nil, nil, nil) -- nil point = removed
	publish(player)
	State.dirty(player)
	return true
end

function Economy.sell(player: Player, uid: string): boolean
	local data = State.get(player)
	if not data then
		return false
	end
	local rec, idx = State.findPet(data, uid)
	if not rec or not idx then
		return false
	end
	if rec.locked then
		State.toast(player, "LOCKED", "error")
		return false
	end
	local penIdx = table.find(data.pen, uid)
	if penIdx then
		table.remove(data.pen, penIdx)
		Remotes.event("PetPlaced"):FireAllClients(player.UserId, uid, nil, nil, nil)
	end
	table.remove(data.inventory, idx)
	if penIdx then
		publish(player)
	end
	data.money += sellValue(rec)
	State.dirty(player)
	return true
end

-- sells every unlocked pet in the backpack (not the ones standing in the pen)
function Economy.sellAll(player: Player): number
	local data = State.get(player)
	if not data then
		return 0
	end
	local total = 0
	for i = #data.inventory, 1, -1 do
		local rec = data.inventory[i]
		if not rec.locked and not State.inPen(data, rec.uid) then
			total += sellValue(rec)
			table.remove(data.inventory, i)
		end
	end
	data.money += total
	State.dirty(player)
	return total
end

function Economy.backpackValue(data: any): number
	local total = 0
	for _, rec in data.inventory do
		if not rec.locked and not State.inPen(data, rec.uid) then
			total += sellValue(rec)
		end
	end
	return total
end

-- puts the best backpack pets into the pen while there is room
function Economy.equipBest(player: Player): number
	local data = State.get(player)
	if not data then
		return 0
	end
	local cap = P.penCapacity(data.practiceLevel)
	local candidates = {}
	for _, rec in data.inventory do
		if not State.inPen(data, rec.uid) then
			table.insert(candidates, rec)
		end
	end
	table.sort(candidates, function(a, b)
		return Catalog.incomePerSec(a) > Catalog.incomePerSec(b)
	end)
	-- swap weaker pen pets out for stronger backpack pets
	local placed = 0
	for _, rec in candidates do
		if #data.pen < cap then
			if Economy.equip(player, rec.uid) then
				placed += 1
			end
		else
			local weakest, wi = nil, nil
			for i, uid in data.pen do
				local r = State.findPet(data, uid)
				if r and (not weakest or Catalog.incomePerSec(r) < Catalog.incomePerSec(weakest)) then
					weakest, wi = r, i
				end
			end
			if weakest and wi and Catalog.incomePerSec(rec) > Catalog.incomePerSec(weakest) then
				table.remove(data.pen, wi)
				Remotes.event("PetPlaced"):FireAllClients(player.UserId, weakest.uid, nil, nil, nil)
				publish(player)
				if Economy.equip(player, rec.uid) then
					placed += 1
				end
			end
		end
	end
	State.dirty(player)
	return placed
end

function Economy.buyChest(player: Player, k: number): boolean
	local data = State.get(player)
	if not data or type(k) ~= "number" or k ~= math.floor(k) or k < 1 or k > P.chestCount then
		return false
	end
	if data.chestsOwned[k] or data.chestsOwned[tostring(k)] then
		data.equippedChest = k
		State.dirty(player)
		return true
	end
	local price = P.chestPrice(k)
	if data.money < price then
		State.toast(player, "NOT ENOUGH $", "error")
		return false
	end
	data.money -= price
	data.chestsOwned[tostring(k)] = true
	data.equippedChest = k
	State.dirty(player)
	return true
end

-- the 1-second payout
local acc = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 then
		return
	end
	acc -= 1
	for _, player in Players:GetPlayers() do
		local data = State.get(player)
		if data and #data.pen > 0 then
			local income = State.incomePerSec(player)
			if income > 0 then
				data.money += income
				Remotes.event("IncomeTick"):FireClient(player, income)
				Economy.onIncome:Fire(player, income)
				State.dirty(player)
			end
		end
	end
end)

-- remotes
local function on(name: string, interval: number, fn: (Player, ...any) -> ())
	Remotes.event(name).OnServerEvent:Connect(function(player, ...)
		if not State.get(player) or not State.rateLimit(player, name, interval) then
			return
		end
		fn(player, ...)
	end)
end

on("EquipAnimal", 0.15, function(player, uid)
	if isUid(uid) then
		Economy.equip(player, uid)
	end
end)
on("PlaceAnimal", 0.15, function(player, uid, point)
	if isUid(uid) and typeof(point) == "Vector3" then
		if not Economy.place(player, uid, point) then
			State.toast(player, "CAN'T PLACE", "error")
		end
	end
end)
on("PickUpAnimal", 0.15, function(player, uid)
	if isUid(uid) then
		Economy.pickUp(player, uid)
	end
end)
on("SellAnimal", 0.1, function(player, uid)
	if isUid(uid) then
		Economy.sell(player, uid)
	end
end)
on("SellAll", 1, function(player)
	local total = Economy.sellAll(player)
	if total > 0 then
		State.toast(player, "+$" .. require(Shared.Format).number(total), "money")
	end
end)
on("EquipBest", 1, function(player)
	Economy.equipBest(player)
end)
on("LockAnimal", 0.1, function(player, uid, locked)
	local data = State.get(player)
	local rec = data and isUid(uid) and State.findPet(data, uid)
	if rec then
		rec.locked = locked == true
		State.dirty(player)
	end
end)
on("BuyChest", 0.3, function(player, k)
	Economy.buyChest(player, k)
end)
on("EquipChest", 0.3, function(player, k)
	local data = State.get(player)
	if data and type(k) == "number" and (data.chestsOwned[k] or data.chestsOwned[tostring(k)]) then
		data.equippedChest = k
		State.dirty(player)
	end
end)
on("SetSlider", 0.1, function(player, frac)
	local data = State.get(player)
	if data and type(frac) == "number" and frac == frac then
		data.sliderFraction = math.clamp(frac, 0, 1)
		State.dirty(player)
	end
end)

return Economy
