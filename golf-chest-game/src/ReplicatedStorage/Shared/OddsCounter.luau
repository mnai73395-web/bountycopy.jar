-- OddsCounter (prompt 3, Task 6): the keyframes the "1 in N" counter plays.
-- sequence(finalN) -> { mode = "none" | "short" | "full", keyframes = { { t, value, flash }, ... } }
-- Deterministic, strictly non-decreasing, starts at 1, ends exactly at finalN, at most 12.5 s.

local LuckyConfig = require(script.Parent.Config.LuckyConfig)
local Format = require(script.Parent.Format)

local OddsCounter = {}
local C = LuckyConfig.Counter

local function easeInOut(x: number): number
	return x < 0.5 and 2 * x * x or 1 - (-2 * x + 2) ^ 2 / 2
end

local function addFlashes(keys: { any })
	-- flash on the first keyframe at or above each power of ten
	local nextPow = 10
	for _, k in keys do
		k.flash = false
		while k.value >= nextPow do
			k.flash = true
			nextPow *= 10
		end
	end
end

function OddsCounter.mode(finalN: number): string
	if finalN < C.shortFrom then
		return "none"
	elseif finalN < C.fullFrom then
		return "short"
	end
	return "full"
end

function OddsCounter.sequence(finalN: number)
	finalN = math.max(1, math.floor(finalN + 0.5))
	local mode = OddsCounter.mode(finalN)
	local keys = {}
	if mode == "none" then
		keys = { { t = 0, value = finalN, flash = false } }
		return { mode = mode, keyframes = keys, duration = 0 }
	end
	local dt = 1 / C.fps
	local t = 0
	local last = 0
	local function push(v: number)
		v = math.floor(v)
		if v < last then
			v = last -- strictly non-decreasing
		end
		if v == last and #keys > 0 then
			return
		end
		table.insert(keys, { t = t, value = v, flash = false })
		last = v
	end
	local logStart = 1
	if mode == "full" then
		-- stage 1: 1, 2, 3 ... 10, one whole number every 0.125 s
		for v = 1, 10 do
			push(v)
			t += C.stepSeconds
		end
		logStart = 10
	end
	-- stage 2 (full) or the whole short count: logarithmic, ease-in-out, 30 keyframes per second
	local T2 = mode == "full" and math.clamp(1.5 * math.log10(finalN), C.minLogSeconds, C.maxLogSeconds) or C.shortSeconds
	if mode == "short" then
		push(1)
	end
	local steps = math.max(1, math.floor(T2 / dt))
	local l0, l1 = math.log10(logStart), math.log10(finalN)
	for i = 1, steps do
		t += dt
		local x = easeInOut(i / steps)
		local v = 10 ^ (l0 + (l1 - l0) * x)
		push(i == steps and finalN or math.min(v, finalN))
	end
	if last ~= finalN then
		t += dt
		push(finalN)
	end
	local endT = t + C.holdSeconds
	addFlashes(keys)
	return { mode = mode, keyframes = keys, duration = endT }
end

OddsCounter.formatOdds = Format.odds

return OddsCounter
