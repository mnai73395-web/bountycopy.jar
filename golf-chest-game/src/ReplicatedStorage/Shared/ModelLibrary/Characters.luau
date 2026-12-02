-- Characters (prompt 4, section 5): blocky NPCs, no new avatar system.
-- NoobNpc stands on the SELL counter; QuestNpc sits behind the quest desk.
-- Idle motions (head tilt, wave) are flagged with attributes and played by the client
-- ambient animator, so the server never runs per-frame loops for decoration.

local Build = require(script.Parent.Build)
local Palette = require(script.Parent.Parent.Palette)

local Characters = {}

local FACE = "rbxasset://textures/face.png"

local function face(head: BasePart)
	local d = Instance.new("Decal")
	d.Name = "face"
	d.Texture = FACE
	d.Face = Enum.NormalId.Front
	d.Parent = head
end

-- Classic R6 proportions: legs 1x2x1, torso 2x2x1, arms 1x2x1, head 2x1x1 (scale s).
local function blockBody(name: string, colors: any, s: number)
	local m, root = Build.model(name, Vector3.new(2, 2, 1) * s)
	root.CFrame = CFrame.new(0, 3 * s, 0)
	local function at(x, y, z)
		return CFrame.new(x * s, y * s, z * s)
	end
	Build.part(Vector3.new(1, 2, 1) * s, colors.legs, at(-0.5, 1, 0), m, { name = "Left Leg" })
	Build.part(Vector3.new(1, 2, 1) * s, colors.legs, at(0.5, 1, 0), m, { name = "Right Leg" })
	Build.part(Vector3.new(2, 2, 1) * s, colors.torso, at(0, 3, 0), m, { name = "Torso" })
	Build.part(Vector3.new(1, 2, 1) * s, colors.arms, at(-1.5, 3, 0), m, { name = "Left Arm" })
	Build.part(Vector3.new(1, 2, 1) * s, colors.arms, at(1.5, 3, 0), m, { name = "Right Arm" })
	local head = Build.part(Vector3.new(2, 1, 1) * s, colors.head, at(0, 4.5, 0), m, { name = "Head" })
	-- rounded look like the classic head
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head
	face(head)
	return m, root, head
end

function Characters.NoobNpc(cf: CFrame, options: any?)
	options = options or {}
	local s = options.scale or 1
	local m, _, head = blockBody("NoobNpc", {
		legs = Palette.NoobGreen,
		torso = Palette.NoobBlue,
		arms = Palette.NoobYellow,
		head = Palette.NoobYellow,
	}, s)
	head:SetAttribute("IdleHeadTilt", true)
	m:SetAttribute("Ambient", "HeadTilt")
	m:PivotTo(cf * CFrame.new(0, 3 * s, 0))
	return m
end

-- QuestNpc: blue-and-white winter outfit, goggles on the forehead, brown hair, a scarf.
-- options.seated (default true) bends the legs forward to sit behind the desk.
function Characters.QuestNpc(cf: CFrame, options: any?)
	options = options or {}
	local s = options.scale or 1
	local seated = options.seated ~= false
	local m, root, head = blockBody("QuestNpc", {
		legs = Palette.Navy,
		torso = Color3.fromHex("#3C8DE0"),
		arms = Color3.fromHex("#3C8DE0"),
		head = Color3.fromHex("#F2C9A0"),
	}, s)
	local function at(x, y, z)
		return CFrame.new(x * s, y * s, z * s)
	end
	-- white jacket stripe and fur collar
	Build.part(Vector3.new(2.05, 0.35, 1.05) * s, Palette.White, at(0, 2.3, 0), m, { name = "JacketHem", decor = true })
	Build.part(Vector3.new(2.1, 0.4, 1.1) * s, Palette.White, at(0, 3.95, 0), m, { name = "Collar", decor = true })
	-- scarf (red), with a tail hanging at the front
	Build.part(Vector3.new(1.6, 0.35, 1.15) * s, Palette.StallRed, at(0, 4.1, 0), m, { name = "Scarf", decor = true })
	Build.part(Vector3.new(0.45, 1.0, 0.15) * s, Palette.StallRed, at(0.45, 3.5, -0.6), m, { name = "ScarfTail", decor = true })
	-- brown hair block and goggles on the forehead
	Build.brick(Vector3.new(2.1, 0.5, 1.15) * s, Color3.fromHex("#6B4226"), at(0, 5.05, 0.02), m, { name = "Hair", decor = true })
	Build.part(Vector3.new(2.15, 0.22, 1.2) * s, Palette.Black, at(0, 4.9, 0), m, { name = "GoggleStrap", decor = true })
	for _, x in { -0.42, 0.42 } do
		Build.part(Vector3.new(0.6, 0.4, 0.15) * s, Palette.IceCyan, at(x, 4.92, -0.6), m, { name = "GoggleLens", decor = true, material = Enum.Material.Glass, transparency = 0.2 })
	end
	-- white mittens
	for _, x in { -1.5, 1.5 } do
		Build.part(Vector3.new(1.05, 0.5, 1.05) * s, Palette.White, at(x, 2.1, 0), m, { name = "Mitten", decor = true })
	end
	if seated then
		for _, name in { "Left Leg", "Right Leg" } do
			-- lihfolk-ignore: findfirstchild-chain (checked with `if leg` right below)
			local leg = m:FindFirstChild(name) :: BasePart?
			if leg then
				-- hip pivot at y = 2: rotate the leg 90 degrees forward
				local hip = CFrame.new(leg.Position.X, 2 * s, 0)
				leg.CFrame = hip * CFrame.Angles(math.rad(90), 0, 0) * CFrame.new(0, -1 * s, 0)
			end
		end
	end
	m:SetAttribute("Ambient", "Wave")
	head:SetAttribute("IdleHeadTilt", true)
	m:PivotTo(cf * CFrame.new(0, 3 * s, 0))
	local _ = root
	return m
end

return Characters
