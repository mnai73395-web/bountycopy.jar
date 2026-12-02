-- Store: the client's copy of the server view. Read-only; only the server changes data.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Store = {}
Store.view = nil :: any
Store.changed = Instance.new("BindableEvent") -- (view, previous)

local function set(v)
	if v == nil then
		return
	end
	local prev = Store.view
	Store.view = v
	Store.changed:Fire(v, prev)
end

Remotes.event("StateChanged").OnClientEvent:Connect(set)
task.spawn(function()
	local ok, v = pcall(function()
		return Remotes.func("GetState"):InvokeServer()
	end)
	if ok and Store.view == nil then
		set(v)
	end
end)

-- calls fn now (if loaded) and on every change
function Store.watch(fn: (any, any?) -> ())
	if Store.view then
		task.spawn(fn, Store.view, nil)
	end
	return Store.changed.Event:Connect(fn)
end

function Store.pet(uid: string): any?
	local v = Store.view
	if not v then
		return nil
	end
	for _, p in v.inventory do
		if p.uid == uid then
			return p
		end
	end
	return nil
end

return Store
