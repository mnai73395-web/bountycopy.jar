-- DataService: DataStore with a session lock, retries with backoff, autosave and BindToClose.
-- One active session per player (prompt 1, section 7.8): a second server cannot load the same
-- save while the lock is fresh, so offline earnings and items cannot be doubled by joining twice.
-- In Studio without API access it falls back to memory and says so.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local DefaultData = require(game:GetService("ReplicatedStorage").Shared.Config.DefaultData)

local DataService = {}

local STORE_NAME = "GolfChestData_v1"
local LOCK_TIMEOUT = 30 * 60 -- a lock older than this is treated as a crashed server
local RETRIES = 5

local store: DataStore? = nil
local memoryOnly = false
if game.PlaceId == 0 then
	-- an unpublished place file has no DataStores at all: use memory right away
	memoryOnly = true
	warn("[DataService] place is not published: saving to memory only (publish it to save for real)")
end
if not memoryOnly then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		memoryOnly = true
		warn("[DataService] DataStore unavailable, saving to memory only:", result)
	end
end

local jobId = game.JobId ~= "" and game.JobId or ("studio-" .. HttpService:GenerateGUID(false))

local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = deepCopy(v)
	end
	return out
end
DataService.deepCopy = deepCopy

-- fills missing keys from DefaultData (new fields added in later versions)
local function reconcile(data: any, template: any)
	for k, v in template do
		if data[k] == nil then
			data[k] = deepCopy(v)
		elseif type(v) == "table" and type(data[k]) == "table" and next(v) ~= nil and #v == 0 then
			reconcile(data[k], v)
		end
	end
	return data
end

local function withRetries(label: string, fn: () -> any): (boolean, any)
	local lastErr
	local tries = RunService:IsStudio() and 1 or RETRIES -- Studio: fail fast, then fall back to memory
	for attempt = 1, tries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		warn(string.format("[DataService] %s failed (attempt %d): %s", label, attempt, tostring(result)))
		task.wait(math.min(2 ^ attempt, 16))
	end
	return false, lastErr
end

local memory: { [string]: any } = {}

-- Loads and locks a player's save. Returns data, or nil + reason (then kick the player).
function DataService.load(userId: number): (any?, string?)
	local key = "u_" .. userId
	if memoryOnly or not store then
		memory[key] = memory[key] or deepCopy(DefaultData)
		return reconcile(memory[key], DefaultData), nil
	end
	local lockedByOther = false
	local ok, result = withRetries("load " .. key, function()
		local loaded
		local ds = store :: DataStore
		-- lihfolk-ignore: datastore-no-pcall (runs inside withRetries, which pcalls with backoff)
		ds:UpdateAsync(key, function(old)
			old = old or { data = deepCopy(DefaultData) }
			local lock = old.lock
			if lock and lock.jobId ~= jobId and os.time() - (lock.time or 0) < LOCK_TIMEOUT then
				lockedByOther = true
				loaded = nil
				return nil -- do not write
			end
			lockedByOther = false
			old.lock = { jobId = jobId, time = os.time() }
			loaded = old.data
			return old
		end)
		if lockedByOther then
			error("session locked by another server")
		end
		return loaded
	end)
	if not ok then
		if RunService:IsStudio() then
			memoryOnly = true
			warn("[DataService] DataStores failed in Studio (enable Game Settings > Security > API Services). Using memory only:", result)
			return DataService.load(userId)
		end
		return nil, lockedByOther and "Your data is still open on another server. Please rejoin in a minute." or "Could not load your data. Please rejoin."
	end
	return reconcile(result or deepCopy(DefaultData), DefaultData), nil
end

-- Saves; release = true also drops the session lock (on leave).
function DataService.save(userId: number, data: any, release: boolean?): boolean
	local key = "u_" .. userId
	if memoryOnly or not store then
		memory[key] = deepCopy(data)
		return true
	end
	local ok = withRetries("save " .. key, function()
		local ds = store :: DataStore
		-- lihfolk-ignore: datastore-no-pcall (runs inside withRetries, which pcalls with backoff)
		ds:UpdateAsync(key, function(old)
			old = old or {}
			if old.lock and old.lock.jobId ~= jobId and os.time() - (old.lock.time or 0) < LOCK_TIMEOUT then
				return nil -- someone else owns it now; never overwrite their newer data
			end
			old.data = data
			old.lock = (not release) and { jobId = jobId, time = os.time() } or nil
			return old
		end)
	end)
	return ok
end

function DataService.isMemoryOnly(): boolean
	return memoryOnly
end

return DataService
