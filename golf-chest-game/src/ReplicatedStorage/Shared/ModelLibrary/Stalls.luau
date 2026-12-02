-- Shops and stalls (prompt 4, section 2). Both stalls come from one builder, stall(config).
-- Size 12 wide x 10 deep x 14 high, four tan studded posts, a slanted studded awning with
-- 2-stud stripes and a scalloped front edge, a tan brick counter, a back wall and low side rails.
-- The stall faces -Z (the counter and the floor marker are on the -Z side).

local Build = require(script.Parent.Build)
local Golf = require(script.Parent.Golf)
local Characters = require(script.Parent.Characters)
local Palette = require(script.Parent.Parent.Palette)

local Stalls = {}

function Stalls.stall(config: any): (Model, BasePart)
	local m, root = Build.model(config.name, Vector3.new(12, 1, 10))
	root.CFrame = CFrame.new(0, 0.5, 0)
	local tan = Palette.TanBrick
	local tanDark = tan:Lerp(Color3.new(0, 0, 0), 0.12)

	-- floor slab
	Build.brick(Vector3.new(12, 0.6, 10), tanDark, CFrame.new(0, 0.3, 0), m, { name = "Floor" })
	-- four posts 1.5 x 11 x 1.5
	for _, x in { -5.25, 5.25 } do
		for _, z in { -4.25, 4.25 } do
			Build.brick(Vector3.new(1.5, 10.4, 1.5), tan, CFrame.new(x, 0.6 + 5.2, z), m, { name = "Post", studs = "all" })
		end
	end
	-- back wall and low side rails
	Build.brick(Vector3.new(9, 7, 1), tan, CFrame.new(0, 0.6 + 3.5, 4.25), m, { name = "BackWall", studs = "all" })
	for _, x in { -5.25, 5.25 } do
		Build.brick(Vector3.new(1, 3, 7), tanDark, CFrame.new(x, 0.6 + 1.5, 0), m, { name = "SideRail", studs = "all" })
	end
	-- front counter 10 x 3.5 x 2.5 with a darker top board
	Build.brick(Vector3.new(10, 3.5, 2.5), tan, CFrame.new(0, 0.6 + 1.75, -3.6), m, { name = "Counter", studs = "all" })
	Build.brick(Vector3.new(10.6, 0.4, 3), tanDark, CFrame.new(0, 0.6 + 3.7, -3.6), m, { name = "CounterTop" })

	-- slanted awning 14 x 12, front lower, 2-stud stripes
	local awning = Instance.new("Model")
	awning.Name = "Awning"
	local slope = math.rad(14)
	local acf = CFrame.new(0, 12.2, -0.4) * CFrame.Angles(-slope, 0, 0)
	for i = 0, 6 do
		local x = -7 + 1 + i * 2
		local color = (i % 2 == 0) and config.stripe or Palette.White
		Build.brick(Vector3.new(2, 0.6, 12), color, acf * CFrame.new(x, 0, 0), awning, { name = "Stripe", studs = "top" })
		-- scalloped valance hanging from the front edge
		Build.brick(Vector3.new(2, 1.1, 0.5), color, acf * CFrame.new(x, -0.7, -5.9), awning, { name = "Valance", studs = "front" })
		Build.part(Vector3.new(1.4, 0.5, 0.5), color, acf * CFrame.new(x, -1.45, -5.9), awning, { name = "Scallop" })
	end
	awning.Parent = m

	-- prompt pad in front of the counter
	local pad = Build.invisible("PromptPart", Vector3.new(6, 4, 4), CFrame.new(0, 2, -7.5), m)
	pad.CanTouch = true
	Build.prompt(pad, config.action, config.actionText, m)
	return m, root
end

local function floatingText(m: Model, text: string, color: Color3, y: number, width: number, height: number, stroke: Color3?)
	local anchor = Build.invisible("TextAnchor", Vector3.new(1, 1, 1), CFrame.new(0, y, 0), m)
	local gui = Build.billboard(anchor, { { name = "Title", text = text, color = color, stroke = stroke or Color3.fromRGB(60, 20, 40), strokeThickness = 4 } }, { name = "Title", width = width, height = height })
	anchor:SetAttribute("Bob", 0.4) -- gentle bob, played by the client ambient animator
	return gui
end

-- SellStall: red/white stripes, a noob on the counter, a red dashed circle, a big pink SELL.
function Stalls.SellStall(cf: CFrame, options: any?)
	local m = Stalls.stall({ name = "SellStall", stripe = Palette.StallRed, action = "Sell", actionText = "Sell" })
	local noob = Characters.NoobNpc(CFrame.new(0, 0.6 + 3.9, -3.6) * CFrame.Angles(0, math.rad(180), 0), { scale = 0.55 })
	noob.Parent = m
	-- red dashed circle on the ground in front (radius 4)
	Build.ring(4, 0.45, 0.08, Palette.StallRed, CFrame.new(0, 0.06, -9), m, { name = "DashedCircle", segments = 20, gap = 0.45 })
	floatingText(m, "SELL", Palette.SellPink, 17, 12, 6)
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

-- TreasureChestShop: blue/white stripes, a glowing cyan pad, three display chests.
function Stalls.TreasureChestShop(cf: CFrame, options: any?)
	local m = Stalls.stall({ name = "TreasureChestShop", stripe = Palette.StallBlue, action = "OpenChestShop", actionText = "Shop" })
	-- cyan pad (radius 4, Neon, transparency 0.3, slow pulse played by the client)
	local pad = Build.cylinder(8, 0.3, Palette.IceCyan, CFrame.new(0, 0.15, -9), m, { name = "ShopPad", material = Enum.Material.Neon, transparency = 0.3, decor = true, castShadow = false })
	pad:SetAttribute("Pulse", true)
	Build.ring(4.1, 0.35, 0.35, Palette.White, CFrame.new(0, 0.2, -9), m, { name = "PadRim", neon = true, segments = 20, transparency = 0.2 })
	-- three small pedestals with display chests (skins 1 to 3), slowly rotating
	for i, x in { -3.2, 0, 3.2 } do
		Build.brick(Vector3.new(1.6, 0.5, 1.6), Palette.TanBrick:Lerp(Color3.new(1, 1, 1), 0.2), CFrame.new(x, 0.6 + 4.15, -3.6), m, { name = "Pedestal" })
		local chest = Golf.GolfTreasureChest(CFrame.new(x, 0.6 + 4.4, -3.6), { tier = i, scale = 0.32, lite = true })
		chest.Name = "DisplayChest" .. i
		chest:SetAttribute("Spin", 30) -- degrees per second, client ambient animator
		chest.Parent = m
	end
	floatingText(m, "TREASURE CHEST SHOP", Palette.ShopTextBlue, 17, 18, 5, Palette.Navy)
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

return Stalls
