-- AmbientAnimator: plays the small idle motions the models ask for with attributes, on the
-- client only, so the server never runs per-frame loops for decoration.
--   Bob   = amplitude in studs (gentle up/down, 2 s cycle)
--   Spin  = degrees per second around Y
--   Pulse = true: transparency breathes (neon pads, rings)
-- Only objects within 150 studs of the camera are animated (prompt 1, performance).

local RunService = game:GetService("RunService")

local RANGE = 150
local tracked: { [Instance]: { base: CFrame, bob: number, spin: number, pulse: boolean, baseT: { [BasePart]: number }, phase: number } } = {}

local function pivotOf(inst: Instance): CFrame?
	if inst:IsA("Model") then
		return inst:GetPivot()
	elseif inst:IsA("BasePart") then
		return inst.CFrame
	end
	return nil
end

local function track(inst: Instance)
	if tracked[inst] then
		return
	end
	local bob = inst:GetAttribute("Bob")
	local spin = inst:GetAttribute("Spin")
	local pulse = inst:GetAttribute("Pulse")
	if not bob and not spin and not pulse then
		return
	end
	local base = pivotOf(inst)
	if not base then
		return
	end
	local baseT = {}
	if pulse then
		if inst:IsA("BasePart") then
			baseT[inst] = inst.Transparency
		end
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then
				baseT[d] = d.Transparency
			end
		end
	end
	tracked[inst] = {
		base = base,
		bob = tonumber(bob) or 0,
		spin = tonumber(spin) or 0,
		pulse = pulse == true,
		baseT = baseT,
		phase = (base.Position.X + base.Position.Z) * 0.05,
	}
end

for _, d in workspace:GetDescendants() do
	track(d)
end
workspace.DescendantAdded:Connect(function(d)
	-- wait one frame so builders can finish setting attributes and children
	task.defer(track, d)
end)
workspace.DescendantRemoving:Connect(function(d)
	tracked[d] = nil
end)

RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local t = os.clock()
	for inst, info in tracked do
		if not inst.Parent then
			tracked[inst] = nil
			continue
		end
		if (info.base.Position - camPos).Magnitude > RANGE then
			continue
		end
		if info.bob ~= 0 or info.spin ~= 0 then
			local cf = info.base * CFrame.new(0, math.sin(t * math.pi + info.phase) * info.bob, 0) * CFrame.Angles(0, math.rad(info.spin * t), 0)
			if inst:IsA("Model") then
				inst:PivotTo(cf)
			elseif inst:IsA("BasePart") then
				inst.CFrame = cf
			end
		end
		if info.pulse then
			local k = (math.sin(t * 2 + info.phase) + 1) / 2
			for part, baseT in info.baseT do
				part.Transparency = math.clamp(baseT + k * 0.25, 0, 1)
			end
		end
	end
end)
