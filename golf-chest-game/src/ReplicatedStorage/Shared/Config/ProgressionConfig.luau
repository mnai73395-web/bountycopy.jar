-- ProgressionConfig (prompt 1, section 7.6): every progression number in one place.
-- Run the progression simulator (ServerScriptService.Server.ProgressionSim) after changing these.

local P = {}

-- Practice level
P.xpBase = 50
P.xpGrowth = 1.35
function P.xpNeeded(level: number): number
	return math.floor(P.xpBase * P.xpGrowth ^ level + 0.5)
end
function P.powerPerHit(level: number): number
	return 1 + math.floor(level ^ 1.15)
end
function P.xpPerHit(level: number): number
	return P.powerPerHit(level)
end
function P.swingInterval(level: number): number
	return math.max(0.45, 1.0 - 0.012 * level)
end
function P.bullseyeChance(level: number): number
	return math.min(0.6, 0.15 + 0.01 * level)
end
P.bullseyeBonus = 0.5 -- +50 % of the hit's power
P.maxCombo = 5 -- combo x5 adds up to +100 %
function P.bullseyeMultiplier(combo: number): number
	-- combo 1 -> +50 %, combo 5 -> +100 %
	local c = math.clamp(combo, 1, P.maxCombo)
	return 1 + P.bullseyeBonus + (1 - P.bullseyeBonus) * (c - 1) / (P.maxCombo - 1)
end

-- Swing Power -> landing world: T[1] = 0, T[k] = round(2000 * 7^(k-2)) (k = 2..14)
P.worldCount = 14
P.eventWorld = 14 -- only reachable with an event chest
function P.worldThreshold(k: number): number
	if k <= 1 then
		return 0
	end
	return math.floor(2000 * 7 ^ (k - 2) + 0.5)
end
function P.landingWorld(power: number, allowEvent: boolean?): number
	local last = allowEvent and P.worldCount or P.worldCount - 1
	local w = 1
	for k = 2, last do
		if power >= P.worldThreshold(k) then
			w = k
		end
	end
	return w
end

-- Pen capacity (pets standing in the pen); the backpack stays at 16
P.backpackSize = 16
P.penMax = 20
function P.penCapacity(level: number): number
	return math.min(P.penMax, 4 + math.floor(level / 2))
end
function P.levelForCapacity(cap: number): number
	return math.max(0, (cap - 4) * 2)
end

-- Chests: chest 1 is the free starter. Prompt 1 gives 1000 * 48^(k-1); the simulator showed the first
-- upgrade after 8.5 min with the real pets (target 30-60 min), so the base is 20000.
P.chestCount = 10
function P.chestPrice(k: number): number
	if k <= 1 then
		return 0
	end
	return math.floor(20000 * 48 ^ (k - 1) + 0.5) -- base tuned 1000 -> 20000 by the simulator (phase 3 pet incomes)
end
function P.chestLuck(k: number): number
	return 1.8 ^ (k - 1)
end

-- Pet income (prompt 3, Task 2)
function P.petBaseIncome(baseOdds: number, worldIndex: number): number
	return math.floor(1.6 * baseOdds ^ 0.85 * 1.45 ^ (worldIndex - 1) + 0.5)
end
P.variantIncome = { giant = 3, gold = 5, diamond = 15 }

-- Selling a pet pays this many seconds of its income
P.sellSeconds = 60

-- Pacing targets the simulator checks (seconds)
P.targets = {
	level10 = 10 * 60,
	level20 = 40 * 60, -- 10 min + 30 min
	level30 = 5 * 3600 + 40 * 60,
	world2 = 5 * 60,
	world4 = 45 * 60,
	firstChestMin = 30 * 60,
	firstChestMax = 60 * 60,
}

return P
