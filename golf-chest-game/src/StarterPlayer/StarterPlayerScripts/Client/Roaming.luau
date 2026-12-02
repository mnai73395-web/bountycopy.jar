-- Roaming: pets in pens walk around freely (prompt 1, section 7.12). Cosmetic and client-only:
-- the server publishes which pets stand in each pen (pen attribute "Pets"); each client builds
-- them and moves them with simple wander + separation. Only pens within 150 studs are simulated
-- (20 Hz with interpolation); farther pets are hidden.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ML = require(Shared.ModelLibrary)
local Remotes = require(Shared.Remotes)
local GameSounds = require(script.Parent.GameSounds)

local Roaming = {}

local RANGE = 150
local STEP = 1 / 20

type PetState = {
	model: Model,
	radius: number,
	pos: Vector3,
	prev: Vector3,
	target: Vector3,
	yaw: number,
	idleUntil: number,
	speed: number,
	rng: Random,
	hopPhase: number,
	sparkle: boolean,
}

local pens: { [Model]: { [string]: PetState } } = {}
local dropAt: { [string]: Vector3 } = {} -- placement point for the drop-in

local function hash(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = (h * 16777619) % 4294967296
	end
	return h
end

local function boundsOf(pen: Model): BasePart?
	local b = pen:FindFirstChild("PenBounds", true)
	return b and b:IsA("BasePart") and b or nil
end

local function randomPoint(bounds: BasePart, rng: Random, radius: number): Vector3
	local hx = math.max(1, bounds.Size.X / 2 - radius - 1)
	local hz = math.max(1, bounds.Size.Z / 2 - radius - 1)
	return (bounds.CFrame * CFrame.new(rng:NextNumber(-hx, hx), -bounds.Size.Y / 2, rng:NextNumber(-hz, hz))).Position
end

local function spawnPet(pen: Model, entry: any): PetState?
	local bounds = boundsOf(pen)
	if not bounds then
		return nil
	end
	local variant = { giant = entry.g == true, gold = entry.o == true, diamond = entry.d == true }
	local model = ML.makePet(entry.p, variant)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	local _, size = model:GetBoundingBox()
	local radius = math.max(size.X, size.Z) / 2
	local rng = Random.new(hash(entry.u))
	local start = dropAt[entry.u] or randomPoint(bounds, rng, radius)
	dropAt[entry.u] = nil
	local folder = pen:FindFirstChild("Pets") or pen
	model.Name = entry.u
	model.Parent = folder
	local st: PetState = {
		model = model,
		radius = radius,
		pos = start,
		prev = start,
		target = start,
		yaw = rng:NextNumber(0, math.pi * 2),
		idleUntil = os.clock() + 0.5, -- lands, then starts roaming
		speed = rng:NextNumber(2, 4),
		rng = rng,
		hopPhase = rng:NextNumber(0, 6),
		sparkle = variant.gold or variant.diamond,
	}
	-- drop in from 6 studs above with a small squash
	local h = size.Y / 2
	model:PivotTo(CFrame.new(start + Vector3.new(0, h + 6, 0)) * CFrame.Angles(0, st.yaw, 0))
	local v = Instance.new("NumberValue")
	v.Value = 6
	v.Changed:Connect(function(y)
		if model.Parent then
			model:PivotTo(CFrame.new(start + Vector3.new(0, h + y, 0)) * CFrame.Angles(0, st.yaw, 0))
		end
	end)
	local tw = TweenService:Create(v, TweenInfo.new(0.45, Enum.EasingStyle.Bounce), { Value = 0 })
	tw:Play()
	tw.Completed:Once(function()
		v:Destroy()
	end)
	model:SetAttribute("HalfHeight", h)
	if st.sparkle then
		local root = model.PrimaryPart
		if root then
			ML.Build.particles(root, { name = "Trail", color = variant.diamond and Color3.fromHex("BFF4FF") or Color3.fromHex("FFE27A"), rate = 4, size = 0.3, speedMin = 0, speedMax = 0.5 })
		end
	end
	return st
end

local function sync(pen: Model)
	local raw = pen:GetAttribute("Pets")
	local list = {}
	if type(raw) == "string" and raw ~= "" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and type(decoded) == "table" then
			list = decoded
		end
	end
	local current = pens[pen] or {}
	pens[pen] = current
	local keep = {}
	for _, entry in list do
		if type(entry) == "table" and type(entry.u) == "string" and type(entry.p) == "number" then
			keep[entry.u] = true
			if not current[entry.u] then
				local st = spawnPet(pen, entry)
				if st then
					current[entry.u] = st
				end
			end
		end
	end
	for uid, st in current do
		if not keep[uid] then
			-- picked up or sold: shrink away
			local m = st.model
			current[uid] = nil
			task.spawn(function()
				for i = 1, 6 do
					if m.Parent then
						m:ScaleTo(math.max(0.05, 1 - i / 6))
					end
					task.wait(0.03)
				end
				m:Destroy()
			end)
		end
	end
end

local function watchPen(pen: Instance)
	if not pen:IsA("Model") or pen.Name:sub(1, 3) ~= "Pen" then
		return
	end
	pen:GetAttributeChangedSignal("Pets"):Connect(function()
		sync(pen)
	end)
	sync(pen)
end

task.spawn(function()
	local map = workspace:WaitForChild("Map", 60)
	local hub = map and map:WaitForChild("Hub", 30)
	local folder = hub and hub:WaitForChild("Pens", 30)
	if not folder then
		return
	end
	for _, pen in folder:GetChildren() do
		watchPen(pen)
	end
	folder.ChildAdded:Connect(watchPen)
end)

Remotes.event("PetPlaced").OnClientEvent:Connect(function(_userId, uid, _petId, _variant, point)
	if type(uid) == "string" and typeof(point) == "Vector3" then
		dropAt[uid] = point
		if _userId == game:GetService("Players").LocalPlayer.UserId then
			task.delay(0.4, GameSounds.play, "PetPlace")
		end
	end
end)

-- simulation at 20 Hz, rendered with interpolation
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or Vector3.zero
	local now = os.clock()
	local stepNow = acc >= STEP
	if stepNow then
		acc -= STEP
	end
	local alpha = math.clamp(acc / STEP, 0, 1)
	for pen, pets in pens do
		local bounds = boundsOf(pen)
		if not bounds then
			continue
		end
		local near = (bounds.Position - camPos).Magnitude < RANGE
		for _, st in pets do
			local m = st.model
			if not m.Parent then
				continue
			end
			if not near then
				continue
			end
			if stepNow then
				st.prev = st.pos
				if now >= st.idleUntil then
					local to = st.target - st.pos
					local flat = Vector3.new(to.X, 0, to.Z)
					if flat.Magnitude < 0.5 then
						-- arrived: idle 1 to 6 s, then pick the next point
						st.idleUntil = now + st.rng:NextNumber(1, 6)
						st.target = randomPoint(bounds, st.rng, st.radius)
					else
						local dir = flat.Unit
						-- separation from the other pets in this pen
						for _, other in pets do
							if other ~= st then
								local away = st.pos - other.pos
								local d = Vector3.new(away.X, 0, away.Z).Magnitude
								local minD = st.radius + other.radius
								if d > 0.01 and d < minD then
									dir += Vector3.new(away.X, 0, away.Z).Unit * (minD - d) / minD * 1.5
								end
							end
						end
						if dir.Magnitude > 0 then
							dir = dir.Unit
							local goalYaw = math.atan2(-dir.X, -dir.Z)
							local diff = (goalYaw - st.yaw + math.pi) % (2 * math.pi) - math.pi
							st.yaw += diff * 0.25
							local nextPos = st.pos + dir * st.speed * STEP
							-- never leave the fence
							local rel = bounds.CFrame:PointToObjectSpace(nextPos)
							local hx = bounds.Size.X / 2 - st.radius
							local hz = bounds.Size.Z / 2 - st.radius
							rel = Vector3.new(math.clamp(rel.X, -hx, hx), rel.Y, math.clamp(rel.Z, -hz, hz))
							st.pos = bounds.CFrame:PointToWorldSpace(rel)
						end
					end
				end
			end
			local p = st.prev:Lerp(st.pos, alpha)
			local moving = (st.pos - st.prev).Magnitude > 0.001
			local hop = moving and math.abs(math.sin(now * 8 + st.hopPhase)) * 0.35 or 0
			local h = m:GetAttribute("HalfHeight") or 1
			m:PivotTo(CFrame.new(p + Vector3.new(0, h + hop, 0)) * CFrame.Angles(0, st.yaw, 0))
		end
	end
end)

return Roaming
