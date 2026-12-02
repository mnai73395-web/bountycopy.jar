-- Format: one number formatter for money, income, XP, prices and odds (prompt 1, section 7.1).

local Format = {}

Format.Suffixes = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod", "Vg" }

local function trim(s: string): string
	-- 5.40 -> 5.4, 5.00 -> 5
	s = s:gsub("(%.%d-)0+$", "%1")
	return (s:gsub("%.$", ""))
end

-- formatNumber(5480) -> "5.48K"; below 1000 whole numbers stay whole.
function Format.number(n: number): string
	if n ~= n then
		return "0"
	end
	local neg = n < 0
	n = math.abs(n)
	local out
	if n < 1000 then
		out = (n == math.floor(n)) and tostring(math.floor(n)) or trim(string.format("%.2f", n))
	else
		local tier = math.floor(math.log10(n) / 3)
		if tier > #Format.Suffixes then
			tier = #Format.Suffixes
		end
		local v = n / 10 ^ (tier * 3)
		if v >= 999.995 and tier < #Format.Suffixes then
			tier += 1
			v = n / 10 ^ (tier * 3)
		end
		local digits = v >= 100 and 0 or (v >= 10 and 1 or 2)
		out = trim(string.format("%." .. digits .. "f", v)) .. Format.Suffixes[tier]
	end
	return (neg and "-" or "") .. out
end

function Format.money(n: number): string
	return "$" .. Format.number(n)
end

-- Full number with commas: 12847 -> "12,847"
function Format.commas(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- "1 in 12,847" below one million, then "1 in 2.5M"
function Format.odds(n: number): string
	n = math.max(1, math.floor(n + 0.5))
	if n < 1e6 then
		return "1 in " .. Format.commas(n)
	end
	return "1 in " .. Format.number(n)
end

-- 2:09, 1:02:05
function Format.clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor(seconds % 3600 / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

-- "3h 12m", "2d 6h 27m"
function Format.duration(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local d = math.floor(seconds / 86400)
	local h = math.floor(seconds % 86400 / 3600)
	local m = math.floor(seconds % 3600 / 60)
	if d > 0 then
		return string.format("%dd %dh %dm", d, h, m)
	elseif h > 0 then
		return string.format("%dh %dm", h, m)
	end
	return string.format("%dm", m)
end

return Format
