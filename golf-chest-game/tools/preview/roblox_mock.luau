-- A small stand-in for the Roblox engine API, so model code can run outside Studio.
-- It is only good enough to build models and dump their parts for a Blender preview;
-- it does not simulate physics, rendering, tweens or networking.

local M = {}

----------------------------------------------------------------------------------------
-- Vector3 / Vector2
----------------------------------------------------------------------------------------
local V3 = {}
V3.__index = function(v, k)
	if k == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	elseif k == "Unit" then
		local m = math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
		if m == 0 then
			return v
		end
		return V3.new(v.X / m, v.Y / m, v.Z / m)
	end
	return V3[k]
end
function V3.new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0, __type = "Vector3" }, V3)
end
V3.__add = function(a, b)
	return V3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
V3.__sub = function(a, b)
	return V3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
V3.__mul = function(a, b)
	if type(a) == "number" then
		return V3.new(a * b.X, a * b.Y, a * b.Z)
	elseif type(b) == "number" then
		return V3.new(a.X * b, a.Y * b, a.Z * b)
	end
	return V3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b)
	if type(b) == "number" then
		return V3.new(a.X / b, a.Y / b, a.Z / b)
	end
	return V3.new(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
V3.__unm = function(a)
	return V3.new(-a.X, -a.Y, -a.Z)
end
V3.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y and a.Z == b.Z
end
V3.__tostring = function(a)
	return string.format("%g, %g, %g", a.X, a.Y, a.Z)
end
function V3.Dot(a, b)
	return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end
function V3.Cross(a, b)
	return V3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end
function V3.Lerp(a, b, t)
	return a + (b - a) * t
end
function V3.Abs(a)
	return V3.new(math.abs(a.X), math.abs(a.Y), math.abs(a.Z))
end
function V3.Max(a, b)
	return V3.new(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z))
end
function V3.Min(a, b)
	return V3.new(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z))
end
function V3.FuzzyEq(a, b, eps)
	return (a - b).Magnitude <= (eps or 1e-5)
end
local Vector3 = {
	new = V3.new,
	zero = V3.new(0, 0, 0),
	one = V3.new(1, 1, 1),
	xAxis = V3.new(1, 0, 0),
	yAxis = V3.new(0, 1, 0),
	zAxis = V3.new(0, 0, 1),
}

local V2 = {}
V2.__index = function(v, k)
	if k == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y)
	end
	return V2[k]
end
function V2.new(x, y)
	return setmetatable({ X = x or 0, Y = y or 0, __type = "Vector2" }, V2)
end
V2.__add = function(a, b)
	return V2.new(a.X + b.X, a.Y + b.Y)
end
V2.__sub = function(a, b)
	return V2.new(a.X - b.X, a.Y - b.Y)
end
V2.__mul = function(a, b)
	if type(b) == "number" then
		return V2.new(a.X * b, a.Y * b)
	end
	return V2.new(a.X * b.X, a.Y * b.Y)
end
local Vector2 = { new = V2.new, zero = V2.new(0, 0), one = V2.new(1, 1) }

----------------------------------------------------------------------------------------
-- CFrame (rotation matrix rows r00..r22 plus position)
----------------------------------------------------------------------------------------
local CF = {}
local function cfraw(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22)
	return setmetatable({
		x = x, y = y, z = z,
		r00 = r00, r01 = r01, r02 = r02,
		r10 = r10, r11 = r11, r12 = r12,
		r20 = r20, r21 = r21, r22 = r22,
		__type = "CFrame",
	}, CF)
end
CF.__index = function(c, k)
	if k == "Position" or k == "p" then
		return V3.new(c.x, c.y, c.z)
	elseif k == "X" then
		return c.x
	elseif k == "Y" then
		return c.y
	elseif k == "Z" then
		return c.z
	elseif k == "LookVector" then
		return V3.new(-c.r02, -c.r12, -c.r22)
	elseif k == "RightVector" or k == "XVector" then
		return V3.new(c.r00, c.r10, c.r20)
	elseif k == "UpVector" or k == "YVector" then
		return V3.new(c.r01, c.r11, c.r21)
	elseif k == "ZVector" then
		return V3.new(c.r02, c.r12, c.r22)
	elseif k == "Rotation" then
		return cfraw(0, 0, 0, c.r00, c.r01, c.r02, c.r10, c.r11, c.r12, c.r20, c.r21, c.r22)
	end
	return CF[k]
end
local function mulcf(a, b)
	return cfraw(
		a.r00 * b.x + a.r01 * b.y + a.r02 * b.z + a.x,
		a.r10 * b.x + a.r11 * b.y + a.r12 * b.z + a.y,
		a.r20 * b.x + a.r21 * b.y + a.r22 * b.z + a.z,
		a.r00 * b.r00 + a.r01 * b.r10 + a.r02 * b.r20,
		a.r00 * b.r01 + a.r01 * b.r11 + a.r02 * b.r21,
		a.r00 * b.r02 + a.r01 * b.r12 + a.r02 * b.r22,
		a.r10 * b.r00 + a.r11 * b.r10 + a.r12 * b.r20,
		a.r10 * b.r01 + a.r11 * b.r11 + a.r12 * b.r21,
		a.r10 * b.r02 + a.r11 * b.r12 + a.r12 * b.r22,
		a.r20 * b.r00 + a.r21 * b.r10 + a.r22 * b.r20,
		a.r20 * b.r01 + a.r21 * b.r11 + a.r22 * b.r21,
		a.r20 * b.r02 + a.r21 * b.r12 + a.r22 * b.r22
	)
end
CF.__mul = function(a, b)
	if b.__type == "Vector3" then
		return V3.new(
			a.r00 * b.X + a.r01 * b.Y + a.r02 * b.Z + a.x,
			a.r10 * b.X + a.r11 * b.Y + a.r12 * b.Z + a.y,
			a.r20 * b.X + a.r21 * b.Y + a.r22 * b.Z + a.z
		)
	end
	return mulcf(a, b)
end
CF.__add = function(a, v)
	return cfraw(a.x + v.X, a.y + v.Y, a.z + v.Z, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22)
end
CF.__sub = function(a, v)
	return cfraw(a.x - v.X, a.y - v.Y, a.z - v.Z, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22)
end
function CF.Inverse(c)
	-- transpose rotation, -R^T p
	local x = -(c.r00 * c.x + c.r10 * c.y + c.r20 * c.z)
	local y = -(c.r01 * c.x + c.r11 * c.y + c.r21 * c.z)
	local z = -(c.r02 * c.x + c.r12 * c.y + c.r22 * c.z)
	return cfraw(x, y, z, c.r00, c.r10, c.r20, c.r01, c.r11, c.r21, c.r02, c.r12, c.r22)
end
function CF.ToWorldSpace(c, o)
	return c * o
end
function CF.ToObjectSpace(c, o)
	return c:Inverse() * o
end
function CF.PointToWorldSpace(c, v)
	return c * v
end
function CF.PointToObjectSpace(c, v)
	return c:Inverse() * v
end
function CF.VectorToWorldSpace(c, v)
	return c.Rotation * v
end
function CF.VectorToObjectSpace(c, v)
	return c.Rotation:Inverse() * v
end
function CF.Lerp(a, b, t)
	-- positions lerp; rotation snaps at the midpoint (good enough for previews)
	local r = t < 0.5 and a or b
	return cfraw(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t, r.r00, r.r01, r.r02, r.r10, r.r11, r.r12, r.r20, r.r21, r.r22)
end
function CF.GetComponents(c)
	return c.x, c.y, c.z, c.r00, c.r01, c.r02, c.r10, c.r11, c.r12, c.r20, c.r21, c.r22
end
CF.components = CF.GetComponents
function CF.ToEulerAnglesXYZ(c)
	local ry = math.asin(math.clamp(c.r02, -1, 1))
	local rx = math.atan2(-c.r12, c.r22)
	local rz = math.atan2(-c.r01, c.r00)
	return rx, ry, rz
end
function CF.ToOrientation(c)
	local rx = math.asin(math.clamp(-c.r12, -1, 1))
	local ry = math.atan2(c.r02, c.r22)
	local rz = math.atan2(c.r10, c.r11)
	return rx, ry, rz
end
local function rotX(a)
	local c, s = math.cos(a), math.sin(a)
	return cfraw(0, 0, 0, 1, 0, 0, 0, c, -s, 0, s, c)
end
local function rotY(a)
	local c, s = math.cos(a), math.sin(a)
	return cfraw(0, 0, 0, c, 0, s, 0, 1, 0, -s, 0, c)
end
local function rotZ(a)
	local c, s = math.cos(a), math.sin(a)
	return cfraw(0, 0, 0, c, -s, 0, s, c, 0, 0, 0, 1)
end
local function lookAt(pos, target, up)
	up = up or V3.new(0, 1, 0)
	local f = (target - pos).Unit
	local r = f:Cross(up)
	if r.Magnitude < 1e-6 then
		r = f:Cross(V3.new(0, 0, 1))
	end
	r = r.Unit
	local u = r:Cross(f).Unit
	return cfraw(pos.X, pos.Y, pos.Z, r.X, u.X, -f.X, r.Y, u.Y, -f.Y, r.Z, u.Z, -f.Z)
end
local CFrame = {}
function CFrame.new(...)
	local n = select("#", ...)
	local a, b, c = ...
	if n == 0 then
		return cfraw(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	elseif n == 1 then
		return cfraw(a.X, a.Y, a.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	elseif n == 2 then
		return lookAt(a, b)
	elseif n == 3 then
		return cfraw(a, b, c, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	elseif n == 7 then
		local x, y, z, qx, qy, qz, qw = ...
		return cfraw(
			x, y, z,
			1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy - qz * qw), 2 * (qx * qz + qy * qw),
			2 * (qx * qy + qz * qw), 1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz - qx * qw),
			2 * (qx * qz - qy * qw), 2 * (qy * qz + qx * qw), 1 - 2 * (qx * qx + qy * qy)
		)
	else
		return cfraw(...)
	end
end
function CFrame.Angles(rx, ry, rz)
	return rotX(rx) * rotY(ry) * rotZ(rz)
end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.fromEulerAnglesYXZ(rx, ry, rz)
	return rotY(ry) * rotX(rx) * rotZ(rz)
end
CFrame.fromOrientation = CFrame.fromEulerAnglesYXZ
function CFrame.lookAt(pos, target, up)
	return lookAt(pos, target, up)
end
function CFrame.fromAxisAngle(axis, a)
	local u = axis.Unit
	local c, s, t = math.cos(a), math.sin(a), 1 - math.cos(a)
	return cfraw(
		0, 0, 0,
		t * u.X * u.X + c, t * u.X * u.Y - s * u.Z, t * u.X * u.Z + s * u.Y,
		t * u.X * u.Y + s * u.Z, t * u.Y * u.Y + c, t * u.Y * u.Z - s * u.X,
		t * u.X * u.Z - s * u.Y, t * u.Y * u.Z + s * u.X, t * u.Z * u.Z + c
	)
end
function CFrame.fromMatrix(pos, vx, vy, vz)
	vz = vz or vx:Cross(vy).Unit
	return cfraw(pos.X, pos.Y, pos.Z, vx.X, vy.X, vz.X, vx.Y, vy.Y, vz.Y, vx.Z, vy.Z, vz.Z)
end
CFrame.identity = CFrame.new()

----------------------------------------------------------------------------------------
-- Color3 and other datatypes
----------------------------------------------------------------------------------------
local C3 = {}
C3.__index = C3
local function c3(r, g, b)
	return setmetatable({ R = r or 0, G = g or 0, B = b or 0, __type = "Color3" }, C3)
end
function C3.Lerp(a, b, t)
	return c3(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end
function C3.ToHSV(c)
	local r, g, b = c.R, c.G, c.B
	local mx, mn = math.max(r, g, b), math.min(r, g, b)
	local d = mx - mn
	local h = 0
	if d > 0 then
		if mx == r then
			h = ((g - b) / d) % 6
		elseif mx == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
		h /= 6
	end
	return h, mx == 0 and 0 or d / mx, mx
end
function C3.ToHex(c)
	return string.format("%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
C3.__eq = function(a, b)
	return a.R == b.R and a.G == b.G and a.B == b.B
end
local Color3 = {}
Color3.new = c3
function Color3.fromRGB(r, g, b)
	return c3((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end
function Color3.fromHex(s)
	s = s:gsub("#", "")
	return c3(tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255)
end
function Color3.fromHSV(h, s, v)
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	i %= 6
	if i == 0 then
		return c3(v, t, p)
	elseif i == 1 then
		return c3(q, v, p)
	elseif i == 2 then
		return c3(p, v, t)
	elseif i == 3 then
		return c3(p, q, v)
	elseif i == 4 then
		return c3(t, p, v)
	end
	return c3(v, p, q)
end

local function simpleType(name, fields)
	local T = {}
	T.new = function(...)
		local args = { ... }
		local o = { __type = name }
		for i, f in fields do
			o[f] = args[i]
		end
		return o
	end
	return T
end
local UDim = simpleType("UDim", { "Scale", "Offset" })
local UDim2 = {}
function UDim2.new(xs, xo, ys, yo)
	return { __type = "UDim2", X = UDim.new(xs or 0, xo or 0), Y = UDim.new(ys or 0, yo or 0) }
end
function UDim2.fromScale(x, y)
	return UDim2.new(x, 0, y, 0)
end
function UDim2.fromOffset(x, y)
	return UDim2.new(0, x, 0, y)
end
local NumberRange = simpleType("NumberRange", { "Min", "Max" })
local NumberSequenceKeypoint = simpleType("NumberSequenceKeypoint", { "Time", "Value", "Envelope" })
local NumberSequence = {
	new = function(a, b)
		if type(a) == "table" then
			return { __type = "NumberSequence", Keypoints = a }
		end
		return { __type = "NumberSequence", Keypoints = { NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b or a) } }
	end,
}
local ColorSequenceKeypoint = simpleType("ColorSequenceKeypoint", { "Time", "Value" })
local ColorSequence = {
	new = function(a, b)
		if type(a) == "table" and a.__type ~= "Color3" then
			return { __type = "ColorSequence", Keypoints = a }
		end
		return { __type = "ColorSequence", Keypoints = { ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, b or a) } }
	end,
}
local TweenInfo = simpleType("TweenInfo", { "Time", "EasingStyle", "EasingDirection", "RepeatCount", "Reverses", "DelayTime" })
local Rect = simpleType("Rect", { "Min", "Max" })
local PhysicalProperties = simpleType("PhysicalProperties", { "Density", "Friction", "Elasticity" })
local Font = simpleType("Font", { "Family", "Weight", "Style" })
Font.fromEnum = function(e)
	return Font.new(tostring(e))
end
local BrickColor = {
	new = function(n)
		return { __type = "BrickColor", Name = tostring(n), Color = c3(0.6, 0.6, 0.6) }
	end,
}

----------------------------------------------------------------------------------------
-- Enum
----------------------------------------------------------------------------------------
local enumItemMeta = {
	__tostring = function(e)
		return "Enum." .. e.EnumType .. "." .. e.Name
	end,
}
local enumCache = {}
local Enum = setmetatable({}, {
	__index = function(_, typeName)
		if not enumCache[typeName] then
			local items = {}
			enumCache[typeName] = setmetatable({}, {
				__index = function(_, itemName)
					if not items[itemName] then
						items[itemName] = setmetatable({ __type = "EnumItem", EnumType = typeName, Name = itemName, Value = 0 }, enumItemMeta)
					end
					return items[itemName]
				end,
			})
		end
		return enumCache[typeName]
	end,
})

----------------------------------------------------------------------------------------
-- Signals
----------------------------------------------------------------------------------------
local Signal = {}
Signal.__index = Signal
function Signal.new()
	return setmetatable({ handlers = {} }, Signal)
end
function Signal:Connect(fn)
	table.insert(self.handlers, fn)
	return { Connected = true, Disconnect = function(c)
		c.Connected = false
	end }
end
Signal.Once = Signal.Connect
function Signal:Wait()
	return nil
end
function Signal:Fire(...)
	for _, h in self.handlers do
		h(...)
	end
end

local EVENT_NAMES = {
	Changed = true, Touched = true, TouchEnded = true, MouseEnter = true, MouseLeave = true,
	Activated = true, MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true,
	Triggered = true, TriggerEnded = true, PromptShown = true, PromptHidden = true, ChildAdded = true, ChildRemoved = true,
	AncestryChanged = true, Destroying = true, DescendantAdded = true, DescendantRemoving = true,
	Heartbeat = true, RenderStepped = true, Stepped = true, PreRender = true, PreSimulation = true, PostSimulation = true,
	Completed = true, PlayerAdded = true, PlayerRemoving = true, CharacterAdded = true, CharacterRemoving = true,
	InputBegan = true, InputEnded = true, InputChanged = true, Died = true, OnServerEvent = true, OnClientEvent = true,
	AttributeChanged = true, Event = true, MoveToFinished = true, HoldBegan = true, HoldEnded = true,
	FocusLost = true, Running = true, StateChanged = true, Ended = true, Played = true, KeyframeReached = true,
	PromptProductPurchaseFinished = true, PromptGamePassPurchaseFinished = true, PromptPurchaseFinished = true, PlayerRemoving = true, MouseMoved = true, MouseWheelForward = true, MouseWheelBackward = true,
	Button1Down = true, Button1Up = true, Move = true, TouchStarted = true, TouchMoved = true,
}

----------------------------------------------------------------------------------------
-- Instances
----------------------------------------------------------------------------------------
local PARENTS = {
	Part = "BasePart", WedgePart = "BasePart", CornerWedgePart = "BasePart", MeshPart = "BasePart", TrussPart = "BasePart",
	SpawnLocation = "BasePart", UnionOperation = "BasePart",
	BasePart = "PVInstance", Model = "PVInstance", PVInstance = "Instance", Workspace = "Model",
	Frame = "GuiObject", TextLabel = "GuiObject", TextButton = "GuiButton", ImageLabel = "GuiObject",
	ImageButton = "GuiButton", ScrollingFrame = "GuiObject", ViewportFrame = "GuiObject", TextBox = "GuiObject",
	CanvasGroup = "GuiObject", GuiButton = "GuiObject", GuiObject = "GuiBase2d", GuiBase2d = "Instance",
	ScreenGui = "LayerCollector", BillboardGui = "LayerCollector", SurfaceGui = "LayerCollector",
	LayerCollector = "GuiBase2d",
	Texture = "Decal", Decal = "FaceInstance", FaceInstance = "Instance",
	PointLight = "Light", SpotLight = "Light", SurfaceLight = "Light", Light = "Instance",
	Script = "BaseScript", LocalScript = "Script", BaseScript = "LuaSourceContainer", ModuleScript = "LuaSourceContainer",
	LuaSourceContainer = "Instance",
	Motor6D = "JointInstance", Weld = "JointInstance", JointInstance = "Instance",
	WeldConstraint = "Constraint", Constraint = "Instance",
	BlurEffect = "PostEffect", ColorCorrectionEffect = "PostEffect", BloomEffect = "PostEffect", PostEffect = "Instance",
	Folder = "Instance", Attachment = "Instance", Beam = "Instance", Trail = "Instance", ParticleEmitter = "Instance",
	Highlight = "Instance", ProximityPrompt = "Instance", Sound = "Instance",
}
local DEFAULTS = {
	BasePart = function(o)
		o.Size = V3.new(4, 1, 2)
		o.CFrame = CFrame.new()
		o.Color = c3(0.64, 0.64, 0.64)
		o.Material = Enum.Material.Plastic
		o.Transparency = 0
		o.Reflectance = 0
		o.Anchored = false
		o.CanCollide = true
		o.CanQuery = true
		o.CanTouch = true
		o.CastShadow = true
		o.Massless = false
		o.Locked = false
	end,
	Model = function(o)
		o.PrimaryPart = nil
		o.__scale = 1
	end,
}
local function isA(className, target)
	local c = className
	while c do
		if c == target then
			return true
		end
		c = PARENTS[c]
	end
	return target == "Instance"
end

local Inst = {}
local allInstances = {}

local function newInstance(className)
	local o = { __props = {}, __children = {}, __attrs = {}, __tags = {}, __signals = {}, ClassName = className, __type = "Instance" }
	o.__props.Name = className
	o.__props.Archivable = true
	setmetatable(o, Inst)
	local c = className
	while c do
		if DEFAULTS[c] then
			DEFAULTS[c](o.__props)
		end
		c = PARENTS[c]
	end
	table.insert(allInstances, o)
	return o
end

Inst.__index = function(o, k)
	local props = rawget(o, "__props")
	local v = props[k]
	if v ~= nil then
		return v
	end
	if k == "Position" and props.CFrame then
		return props.CFrame.Position
	elseif k == "Orientation" and props.CFrame then
		local rx, ry, rz = props.CFrame:ToOrientation()
		return V3.new(math.deg(rx), math.deg(ry), math.deg(rz))
	elseif k == "Parent" then
		return nil
	end
	if Inst[k] then
		return Inst[k]
	end
	if EVENT_NAMES[k] then
		local sigs = rawget(o, "__signals")
		sigs[k] = sigs[k] or Signal.new()
		return sigs[k]
	end
	-- children by name
	for _, ch in rawget(o, "__children") do
		if ch.__props.Name == k then
			return ch
		end
	end
	return nil
end

Inst.__newindex = function(o, k, v)
	local props = rawget(o, "__props")
	if k == "Parent" then
		local old = props.Parent
		if old then
			local list = rawget(old, "__children")
			for i, ch in list do
				if ch == o then
					table.remove(list, i)
					break
				end
			end
		end
		props.Parent = v
		if v then
			table.insert(rawget(v, "__children"), o)
		end
		return
	elseif k == "Position" and props.CFrame then
		local cf = props.CFrame
		props.CFrame = cf.Rotation + v
		return
	elseif k == "Orientation" and props.CFrame then
		props.CFrame = CFrame.new(props.CFrame.Position) * CFrame.fromOrientation(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
		return
	end
	props[k] = v
end
Inst.__tostring = function(o)
	return o.__props.Name
end

function Inst:GetChildren()
	local t = {}
	for _, c in rawget(self, "__children") do
		table.insert(t, c)
	end
	return t
end
function Inst:GetDescendants()
	local t = {}
	local function walk(x)
		for _, c in rawget(x, "__children") do
			table.insert(t, c)
			walk(c)
		end
	end
	walk(self)
	return t
end
function Inst:FindFirstChild(name, recursive)
	for _, c in rawget(self, "__children") do
		if c.__props.Name == name then
			return c
		end
	end
	if recursive then
		for _, c in self:GetDescendants() do
			if c.__props.Name == name then
				return c
			end
		end
	end
	return nil
end
Inst.WaitForChild = Inst.FindFirstChild
function Inst:FindFirstChildOfClass(cls)
	for _, c in rawget(self, "__children") do
		if c.ClassName == cls then
			return c
		end
	end
	return nil
end
function Inst:FindFirstChildWhichIsA(cls, recursive)
	local list = recursive and self:GetDescendants() or self:GetChildren()
	for _, c in list do
		if isA(c.ClassName, cls) then
			return c
		end
	end
	return nil
end
function Inst:FindFirstAncestor(name)
	local p = self.__props.Parent
	while p do
		if p.__props.Name == name then
			return p
		end
		p = p.__props.Parent
	end
	return nil
end
function Inst:FindFirstAncestorWhichIsA(cls)
	local p = self.__props.Parent
	while p do
		if isA(p.ClassName, cls) then
			return p
		end
		p = p.__props.Parent
	end
	return nil
end
function Inst:IsA(cls)
	return isA(self.ClassName, cls)
end
function Inst:IsDescendantOf(x)
	local p = self.__props.Parent
	while p do
		if p == x then
			return true
		end
		p = p.__props.Parent
	end
	return false
end
function Inst:Destroy()
	self.Parent = nil
	rawset(self, "__destroyed", true)
end
function Inst:ClearAllChildren()
	for _, c in self:GetChildren() do
		c:Destroy()
	end
end
function Inst:SetAttribute(k, v)
	rawget(self, "__attrs")[k] = v
end
function Inst:GetAttribute(k)
	return rawget(self, "__attrs")[k]
end
function Inst:GetAttributes()
	return table.clone(rawget(self, "__attrs"))
end
function Inst:GetPropertyChangedSignal()
	return Signal.new()
end
function Inst:GetAttributeChangedSignal()
	return Signal.new()
end
function Inst:Clone()
	local c = newInstance(self.ClassName)
	for k, v in self.__props do
		if k ~= "Parent" then
			c.__props[k] = v
		end
	end
	for k, v in rawget(self, "__attrs") do
		rawget(c, "__attrs")[k] = v
	end
	for k, v in rawget(self, "__tags") do
		rawget(c, "__tags")[k] = v
	end
	-- remap PrimaryPart / Adornee / Part0 / Part1 references inside the clone
	local map = { [self] = c }
	for _, ch in self:GetChildren() do
		local cc = ch:Clone()
		map[ch] = cc
		cc.Parent = c
	end
	local origDesc = self:GetDescendants()
	local cloneDesc = c:GetDescendants()
	for i, d in origDesc do
		map[d] = cloneDesc[i]
	end
	for _, inst in { c, table.unpack(cloneDesc) } do
		for k, v in inst.__props do
			if k ~= "Parent" and type(v) == "table" and getmetatable(v) == Inst and map[v] then
				inst.__props[k] = map[v]
			end
		end
	end
	return c
end

local function modelParts(m)
	local parts = {}
	if m.ClassName ~= "Model" and m.ClassName ~= "Workspace" and m.ClassName ~= "Folder" and isA(m.ClassName, "BasePart") then
		table.insert(parts, m)
	end
	for _, d in m:GetDescendants() do
		if isA(d.ClassName, "BasePart") then
			table.insert(parts, d)
		end
	end
	return parts
end
function Inst:GetBoundingBox()
	local parts = modelParts(self)
	local mn, mx = V3.new(math.huge, math.huge, math.huge), V3.new(-math.huge, -math.huge, -math.huge)
	for _, p in parts do
		local cf, s = p.CFrame, p.Size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local w = cf * V3.new(s.X * sx, s.Y * sy, s.Z * sz)
					mn = mn:Min(w)
					mx = mx:Max(w)
				end
			end
		end
	end
	if #parts == 0 then
		return CFrame.new(), V3.new(0, 0, 0)
	end
	return CFrame.new((mn + mx) / 2), mx - mn
end
function Inst:GetExtentsSize()
	local _, s = self:GetBoundingBox()
	return s
end
function Inst:GetPivot()
	if isA(self.ClassName, "BasePart") then
		return self.CFrame
	end
	local pp = self.__props.PrimaryPart
	if pp then
		return pp.CFrame
	end
	local wp = self.__props.WorldPivot
	if wp then
		return wp
	end
	local cf = self:GetBoundingBox()
	return cf
end
function Inst:PivotTo(target)
	if isA(self.ClassName, "BasePart") then
		local delta = target * self.CFrame:Inverse()
		self.CFrame = target
		for _, d in self:GetDescendants() do
			if isA(d.ClassName, "BasePart") then
				d.CFrame = delta * d.CFrame
			end
		end
		return
	end
	local pivot = self:GetPivot()
	local delta = target * pivot:Inverse()
	for _, p in modelParts(self) do
		p.CFrame = delta * p.CFrame
	end
	if self.__props.WorldPivot then
		self.__props.WorldPivot = target
	end
end
function Inst:SetPrimaryPartCFrame(cf)
	self:PivotTo(cf)
end
function Inst:GetScale()
	return self.__props.__scale or 1
end
function Inst:ScaleTo(s)
	local old = self.__props.__scale or 1
	local f = s / old
	local pivot = self:GetPivot()
	for _, p in modelParts(self) do
		local rel = pivot:Inverse() * p.CFrame
		p.Size = p.Size * f
		p.CFrame = pivot * (CFrame.new(rel.Position * f) * rel.Rotation)
	end
	self.__props.__scale = s
end
function Inst:Fire(...)
	self.Event:Fire(...)
end
function Inst:Play() end
function Inst:Stop() end
function Inst:Cancel() end
function Inst:Pause() end
function Inst:Emit() end
function Inst:Clear() end
function Inst:BreakJoints() end
function Inst:FireServer() end
function Inst:FireClient() end
function Inst:FireAllClients() end
function Inst:InvokeServer() end
function Inst:LoadAnimation()
	return newInstance("AnimationTrack")
end
function Inst:GetPlayers()
	return {}
end
function Inst:IsStudio()
	return true
end
function Inst:IsServer()
	return true
end
function Inst:IsClient()
	return false
end
function Inst:IsRunning()
	return false
end
function Inst:BindToRenderStep() end
function Inst:UnbindFromRenderStep() end

local Instance = {}
-- lihfolk-ignore: instance-new-parent (this is the mock's own implementation of Instance.new)
function Instance.new(className, parent)
	local o = newInstance(className)
	if parent then
		o.Parent = parent
	end
	return o
end
Instance.fromExisting = function(o)
	return o:Clone()
end

----------------------------------------------------------------------------------------
-- Services and globals
----------------------------------------------------------------------------------------
local game = newInstance("DataModel")
game.Name = "Game"
local services = {}
local workspace = newInstance("Workspace")
workspace.Name = "Workspace"
workspace.Parent = game
services.Workspace = workspace

local CollectionService = newInstance("CollectionService")
function CollectionService:AddTag(inst, tag)
	rawget(inst, "__tags")[tag] = true
end
function CollectionService:RemoveTag(inst, tag)
	rawget(inst, "__tags")[tag] = nil
end
function CollectionService:HasTag(inst, tag)
	return rawget(inst, "__tags")[tag] == true
end
function CollectionService:GetTagged(tag)
	local t = {}
	for _, o in allInstances do
		if rawget(o, "__tags")[tag] and not rawget(o, "__destroyed") then
			table.insert(t, o)
		end
	end
	return t
end
function CollectionService:GetTags(inst)
	local t = {}
	for k in rawget(inst, "__tags") do
		table.insert(t, k)
	end
	return t
end
function CollectionService:GetInstanceAddedSignal()
	return Signal.new()
end
CollectionService.GetInstanceRemovedSignal = CollectionService.GetInstanceAddedSignal
services.CollectionService = CollectionService

local TweenService = newInstance("TweenService")
function TweenService:Create(inst, info, goals)
	local tw = newInstance("Tween")
	function tw:Play()
		for k, v in goals do
			inst[k] = v
		end
		tw.Completed:Fire(Enum.PlaybackState.Completed)
	end
	return tw
end
function TweenService:GetValue(t)
	return t
end
services.TweenService = TweenService

local HttpService = newInstance("HttpService")
local guidN = 0
function HttpService:GenerateGUID()
	guidN += 1
	return string.format("guid-%06d", guidN)
end
services.HttpService = HttpService

function game:GetService(name)
	if not services[name] then
		local s = newInstance(name)
		s.Name = name
		s.Parent = game
		services[name] = s
	end
	return services[name]
end
game.FindService = game.GetService
game.Workspace = workspace

local task = {
	spawn = function() end, -- background loops never run in the preview
	defer = function() end,
	delay = function() end,
	wait = function()
		return 0
	end,
	cancel = function() end,
}

local function typeofMock(v)
	if type(v) == "table" then
		local t = rawget(v, "__type")
		if t then
			return t
		end
	end
	return type(v)
end

M.env = {
	Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame, Color3 = Color3, UDim = UDim, UDim2 = UDim2,
	NumberRange = NumberRange, NumberSequence = NumberSequence, NumberSequenceKeypoint = NumberSequenceKeypoint,
	ColorSequence = ColorSequence, ColorSequenceKeypoint = ColorSequenceKeypoint, TweenInfo = TweenInfo,
	Rect = Rect, PhysicalProperties = PhysicalProperties, Font = Font, BrickColor = BrickColor,
	Enum = Enum, Instance = Instance, game = game, workspace = workspace, task = task, typeof = typeofMock,
	tick = os.clock, time = os.clock, wait = task.wait, delay = task.delay, spawn = task.spawn,
	Random = nil, -- filled below
}

-- Random (deterministic xorshift, seeded like Random.new(seed))
local Rnd = {}
Rnd.__index = Rnd
local function rnext(r)
	-- 32-bit xorshift
	local x = r.s
	x = bit32.bxor(x, bit32.lshift(x, 13))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.lshift(x, 5))
	r.s = x
	return x / 4294967296
end
function Rnd:NextNumber(a, b)
	local u = rnext(self)
	if a == nil then
		return u
	end
	return a + (b - a) * u
end
function Rnd:NextInteger(a, b)
	return a + math.floor(rnext(self) * (b - a + 1))
end
function Rnd:NextUnitVector()
	local z = self:NextNumber(-1, 1)
	local t = self:NextNumber(0, math.pi * 2)
	local r = math.sqrt(1 - z * z)
	return V3.new(r * math.cos(t), r * math.sin(t), z)
end
function Rnd:Clone()
	return setmetatable({ s = self.s }, Rnd)
end
M.env.Random = {
	new = function(seed)
		local s = math.floor(math.abs(seed or 12345)) % 4294967295
		if s == 0 then
			s = 2463534242
		end
		local r = setmetatable({ s = s }, Rnd)
		for _ = 1, 4 do
			rnext(r)
		end
		return r
	end,
}

M.allInstances = allInstances
M.isA = isA
M.newInstance = newInstance
return M
