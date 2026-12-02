-- ProgressionSim (prompt 1, sections 7.6, 7.7.1 and 7.8): a Studio-only pacing check.
--   require(game.ServerScriptService.Server.ProgressionSim).run()
-- Simulates a player who practices, swings now and then (one swing every `swingEvery` seconds),
-- places the best pets in the pen and keeps the rest. No purchases. Prints: time to each level
-- up to 40, time to reach each world, time to afford each chest, income per second with the pen
-- full, the boost-clicker comparison, and the offline scenario. Expected values, no randomness.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local P = require(Shared.Config.ProgressionConfig)
local E = require(Shared.Config.EngagementConfig)
local OfflineConfig = require(Shared.Config.OfflineConfig)
local Catalog = require(Shared.PetCatalog)
local Format = require(Shared.Format)

local Sim = {}

local function clock(s: number): string
	if s == math.huge then
		return "never"
	end
	return Format.clock(s)
end

-- expected income of one pet rolled in a world at luck 1 (stand-in catalog until phase 3)
local function expectedPetIncome(world: number): number
	local pool = Catalog.byWorld(world)
	local sumP, sumI = 0, 0
	for _, pet in pool do
		local p = 1 / pet.baseOdds
		sumP += p
		sumI += p * pet.baseIncome
	end
	local variant = 1 + (1 / 25) * 2 + (1 / 100) * 4 + (1 / 1000) * 14 -- expected variant bonus
	return (sumI / sumP) * variant
end

-- boostShare: fraction of boost buttons clicked (0, 0.5, 1)
function Sim.simulate(opts: any?)
	opts = opts or {}
	local boostShare = opts.boostShare or 0
	local swingEvery = opts.swingEvery or 120
	local maxTime = opts.maxTime or 48 * 3600
	local t, level, xp, power, money = 0, 0, 0, 0, 0
	local pen = {} -- incomes, kept sorted best first
	local levelAt, worldAt, chestAt = {}, {}, {}
	local nextSwing = 30
	worldAt[1] = 0
	local boostMult = 1 + (E.TrainingBoost.multiplier - 1) * (E.TrainingBoost.duration / E.TrainingBoost.every) * boostShare
	while t < maxTime and level < 40 do
		local interval = P.swingInterval(level)
		local perHit = P.powerPerHit(level)
		local bull = P.bullseyeChance(level)
		local expMult = 1 + bull * P.bullseyeBonus -- no combo
		local gainP = perHit * expMult * boostMult
		local gainXp = P.xpPerHit(level) * boostMult
		-- advance one hit
		t += interval
		power += gainP
		xp += gainXp
		local income = 0
		for _, inc in pen do
			income += inc
		end
		money += income * interval
		while xp >= P.xpNeeded(level) do
			xp -= P.xpNeeded(level)
			level += 1
			levelAt[level] = t
		end
		local w = P.landingWorld(power)
		for k = 2, w do
			worldAt[k] = worldAt[k] or t
		end
		if t >= nextSwing then
			nextSwing = t + swingEvery
			table.insert(pen, expectedPetIncome(w))
			table.sort(pen, function(a, b)
				return a > b
			end)
			while #pen > P.penCapacity(level) do
				local sold = table.remove(pen)
				money += sold * P.sellSeconds
			end
		end
		for k = 2, P.chestCount do
			if not chestAt[k] and money >= P.chestPrice(k) then
				chestAt[k] = t
			end
		end
	end
	local income = 0
	for _, inc in pen do
		income += inc
	end
	return { levelAt = levelAt, worldAt = worldAt, chestAt = chestAt, income = income, level = level, power = power, t = t }
end

function Sim.run(opts: any?)
	local lines = {}
	local function out(s: string)
		table.insert(lines, s)
	end
	local base = Sim.simulate(opts)
	out("=== PROGRESSION SIM (no boosts, one swing every 2 min, stand-in pets) ===")
	out("Level   time        power/hit  pen cap")
	for lv = 1, 40 do
		if lv <= 10 or lv % 5 == 0 then
			out(string.format("%5d   %-10s  %8s   %d", lv, clock(base.levelAt[lv] or math.huge), Format.number(P.powerPerHit(lv)), P.penCapacity(lv)))
		end
	end
	out("World   needs power   reached")
	for k = 1, P.worldCount - 1 do
		out(string.format("%5d   %11s   %s", k, Format.number(P.worldThreshold(k)), clock(base.worldAt[k] or math.huge)))
	end
	out("Chest   price         affordable")
	for k = 2, P.chestCount do
		out(string.format("%5d   %11s   %s", k, Format.money(P.chestPrice(k)), clock(base.chestAt[k] or math.huge)))
	end
	out("Income with the pen full at the end: " .. Format.money(base.income) .. "/s")
	-- targets
	local T = P.targets
	local function check(name: string, got: number?, lo: number, hi: number, knob: string)
		got = got or math.huge
		local ok = got >= lo and got <= hi
		out(string.format("%-28s %-10s target %s-%s  %s", name, clock(got), clock(lo), clock(hi), ok and "OK" or ("MISS: tune " .. knob)))
	end
	out("--- pacing targets ---")
	check("Level 10", base.levelAt[10], T.level10 * 0.5, T.level10 * 1.5, "xpBase / xpGrowth")
	check("Level 20", base.levelAt[20], T.level20 * 0.5, T.level20 * 1.5, "xpGrowth")
	check("Level 30", base.levelAt[30], T.level30 * 0.5, T.level30 * 1.5, "xpGrowth / powerPerHit")
	check("World 2", base.worldAt[2], T.world2 * 0.5, T.world2 * 1.5, "worldThreshold base (2000)")
	check("World 4", base.worldAt[4], T.world4 * 0.5, T.world4 * 1.5, "worldThreshold growth (7)")
	check("First chest upgrade", base.chestAt[2], T.firstChestMin, T.firstChestMax, "chestPrice base (1000) or petBaseIncome")
	-- boost clickers
	out("--- training boost (x" .. E.TrainingBoost.multiplier .. " for " .. E.TrainingBoost.duration .. " s every " .. E.TrainingBoost.every .. " s) ---")
	for _, share in { 0, 0.5, 1 } do
		local r = Sim.simulate({ boostShare = share })
		out(string.format("clicks %3d%%: level 20 at %-9s level 30 at %-9s world 4 at %s", share * 100, clock(r.levelAt[20] or math.huge), clock(r.levelAt[30] or math.huge), clock(r.worldAt[4] or math.huge)))
	end
	-- offline: away 8 h with the pen of the level-20 moment
	local cap = OfflineConfig.maxHours * 3600
	local offline = base.income * OfflineConfig.rate * cap
	out(string.format("--- offline: back after 8 h with a %s/s pen: %s (= %.1f h of online income) ---", Format.money(base.income), Format.money(offline), OfflineConfig.rate * OfflineConfig.maxHours))
	local text = table.concat(lines, "\n")
	print(text)
	return text
end

return Sim
