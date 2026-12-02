-- LuckyTests (prompt 3, Tasks 9 and 10). Studio command bar:
--   require(game.ServerScriptService.Server.LuckyTests).run()          -- full: 1,000,000 rolls
--   require(game.ServerScriptService.Server.LuckyTests).run(100000)    -- quicker
-- Prints a report and returns true when every check passes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local L = require(Shared.Config.LuckyConfig)
local P = require(Shared.Config.ProgressionConfig)
local E = require(Shared.Config.EngagementConfig)
local Catalog = require(Shared.PetCatalog)
local OddsCounter = require(Shared.OddsCounter)
local Format = require(Shared.Format)
local Lucky = require(script.Parent.LuckySystem)

local Tests = {}

function Tests.run(N: number?, worlds: { number }?)
	N = N or 1000000
	local out = {}
	local failures = 0
	local function log(s: string)
		table.insert(out, s)
	end
	local function check(ok: boolean, what: string)
		if not ok then
			failures += 1
			log("  FAIL " .. what)
		end
	end
	local rng = Random.new(12345)

	-- 4. Pets.luau
	log("== 4. Pets ==")
	local ids, names = {}, {}
	for _, p in Catalog.pets do
		check(not ids[p.id], "duplicate id " .. p.id)
		check(not names[p.name:lower()], "duplicate name " .. p.name)
		ids[p.id], names[p.name:lower()] = true, true
		check(#p.name >= 3 and #p.name <= 22, "name length " .. p.name)
	end
	check(Catalog.count() == 500, "count is " .. Catalog.count())
	for w = 1, 14 do
		local pool = Catalog.byWorld(w)
		local sum = 0
		local maxT = 0
		for _, p in pool do
			sum += 1 / p.baseOdds
			maxT = math.max(maxT, p.tier)
		end
		check(#pool == (w == 14 and 32 or 36), "world " .. w .. " has " .. #pool)
		check(math.abs(sum - 1) < 0.001, string.format("world %d sums to %.5f", w, sum))
		check(maxT == L.maxTier(w), "world " .. w .. " max tier " .. maxT)
	end
	log(string.format("  500 pets, unique ids and names, every world sums to 1 (%d failures so far)", failures))

	-- 1. rolls per world at luck 1, 10, 100
	log("== 1. Rolls (" .. Format.commas(N) .. " per world and luck) ==")
	local tierNames = {}
	for i, t in L.Tiers do
		tierNames[i] = t.name:sub(1, 4)
	end
	for _, w in worlds or { 1, 6, 11, 14 } do
		for _, luck in { 1, 10, 100 } do
			local pool, cum, total = Lucky.weights(w, luck)
			local hits = {}
			local tiers = {}
			for _ = 1, N do
				local pet = Lucky.pick(pool, cum, total, rng)
				hits[pet.id] = (hits[pet.id] or 0) + 1
				tiers[pet.tier] = (tiers[pet.tier] or 0) + 1
			end
			local parts = {}
			for t = 1, L.maxTier(w) do
				table.insert(parts, string.format("%s %.3f%%", tierNames[t], (tiers[t] or 0) / N * 100))
			end
			log(string.format("  world %2d luck %3d: %s", w, luck, table.concat(parts, "  ")))
			if luck == 1 then
				for _, pet in pool do
					local expected = N / pet.baseOdds
					if expected >= 100 then
						local got = hits[pet.id] or 0
						-- 5 % as asked, widened to 4 standard deviations where chance alone is bigger
						local tol = math.max(0.05 * expected, 4 * math.sqrt(expected))
						check(math.abs(got - expected) <= tol, string.format("pet %d hit %d vs expected %.0f", pet.id, got, expected))
					end
				end
			end
		end
	end

	-- 2. variants
	log("== 2. Variants (" .. Format.commas(N) .. " openings at luck 1) ==")
	local g, go, d, both = 0, 0, 0, 0
	for _ = 1, N do
		local v = Lucky.rollVariants(rng, 1)
		if v.giant then
			g += 1
		end
		if v.gold then
			go += 1
		end
		if v.diamond then
			d += 1
		end
		if v.gold and v.diamond then
			both += 1
		end
	end
	log(string.format("  Giant %.3f%%  Gold %.3f%%  Diamond %.4f%%  Gold+Diamond %d", g / N * 100, go / N * 100, d / N * 100, both))
	check(math.abs(g / N - 0.04) < 0.004, "giant rate")
	check(math.abs(go / N - 0.0099) < 0.0015, "gold rate")
	check(math.abs(d / N - 0.001) < 0.0003, "diamond rate")
	check(both == 0, "gold and diamond together")

	-- 3. odds counter
	log("== 3. OddsCounter ==")
	for _, n in { 50, 1200, 10000, 1000000, 1e9, 1e12 } do
		local a = OddsCounter.sequence(n)
		local b = OddsCounter.sequence(n)
		local keys = a.keyframes
		local ok = keys[1].value == (a.mode == "none" and n or 1) and keys[#keys].value == n
		for i = 2, #keys do
			ok = ok and keys[i].value >= keys[i - 1].value and keys[i].t >= keys[i - 1].t
		end
		local same = #keys == #b.keyframes
		for i = 1, math.min(#keys, #b.keyframes) do
			same = same and keys[i].value == b.keyframes[i].value and keys[i].t == b.keyframes[i].t
		end
		local flashes = 0
		for _, k in keys do
			if k.flash then
				flashes += 1
			end
		end
		log(string.format("  %-14s mode %-5s keys %4d  %.2f s  flashes %d  %s", Format.odds(n), a.mode, #keys, a.duration, flashes, (ok and same and a.duration <= 12.5) and "ok" or "BAD"))
		check(ok and same and a.duration <= 12.5, "counter " .. n)
		if a.mode == "full" then
			for i = 1, 10 do
				check(keys[i].value == i, "full counter starts 1..10")
			end
		end
	end

	-- Task 10: free pets
	local M = math.max(1000, math.floor(N / 10))
	log("== Task 10. Free pets (" .. Format.commas(M) .. " each) ==")
	for source, maxT in L.FreePetMaxTier do
		local over, fg, fgo, fd, badN = 0, 0, 0, 0, 0
		for i = 1, M do
			local w = ((i - 1) % 13) + 1
			local pet = Lucky.rollPet(rng, w, 1, maxT)
			local v = Lucky.rollVariants(rng, 1)
			if pet.tier > maxT then
				over += 1
			end
			fg += v.giant and 1 or 0
			fgo += v.gold and 1 or 0
			fd += v.diamond and 1 or 0
			if Lucky.finalN(pet, v) ~= Catalog.finalOdds({ petId = pet.id, giant = v.giant, gold = v.gold, diamond = v.diamond }) then
				badN += 1
			end
		end
		log(string.format("  %-7s max tier %d: over %d, Giant %.2f%% Gold %.2f%% Diamond %.3f%%, finalN mismatches %d", source, maxT, over, fg / M * 100, fgo / M * 100, fd / M * 100, badN))
		check(over == 0 and badN == 0, "free pet " .. source)
	end
	-- AFK: the playtime only grows while active (same rule as Engagement)
	local seconds, lastActive = 0, 0
	for t = 1, 600 do
		if t <= 100 then
			lastActive = t -- active for 100 s, then AFK
		end
		if t - lastActive <= E.FreePet.activeWindow then
			seconds += 1
		end
	end
	log(string.format("  AFK sim: 100 s active then idle for 500 s -> %d s counted (expected %d)", seconds, 100 + E.FreePet.activeWindow))
	check(seconds == 100 + E.FreePet.activeWindow, "afk playtime")
	-- friend bonus: +10 % each, capped at 5
	local okFriends = true
	for n = 0, 8 do
		local bonus = math.min(n, E.FriendBonus.maxFriends) * E.FriendBonus.perFriend
		okFriends = okFriends and math.abs(bonus - math.min(n, 5) * 0.1) < 1e-9
	end
	log("  friend bonus 0..8 friends: " .. (okFriends and "ok (capped at +50 %)" or "BAD"))
	check(okFriends, "friend bonus")
	-- landing world with the slider and bonus power
	check(Lucky.landingWorld(0, 1, 0) == 1, "0 power lands in Savanna")
	check(Lucky.landingWorld(P.worldThreshold(4), 1, 0) == 4, "threshold lands in world 4")
	check(Lucky.landingWorld(P.worldThreshold(4), 0.1, 0) < 4, "slider lowers the world")
	check(Lucky.landingWorld(1e30, 1, 20) == 13, "world 14 only with an event chest")

	log(failures == 0 and "ALL CHECKS PASSED" or (failures .. " CHECKS FAILED"))
	print(table.concat(out, "\n"))
	return failures == 0
end

return Tests
