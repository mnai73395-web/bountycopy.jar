-- Serialises parts and labels of built models to JSON for the Blender preview.
local function __num(n)
	if n ~= n or n == math.huge or n == -math.huge then
		return "0"
	end
	return string.format("%.4f", n)
end
local function __str(s)
	s = tostring(s)
	s = s:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub("\n", "\\n")
	return '"' .. s .. '"'
end
local function __col(c)
	return "[" .. __num(c.R) .. "," .. __num(c.G) .. "," .. __num(c.B) .. "]"
end

local __chunks = {}
local function __out(s)
	table.insert(__chunks, s)
end

-- dumpModels({ {model=Model, label="Name"}, ... })
function __dumpModels(list)
	local partsJson = {}
	local guisJson = {}
	local labelsJson = {}
	for _, entry in list do
		local model = entry.model
		local roots = { model }
		for _, d in model:GetDescendants() do
			table.insert(roots, d)
		end
		for _, p in roots do
			if __mock.isA(p.ClassName, "BasePart") and p.Name ~= "Root" then
				if p.Transparency < 0.99 then
					local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = p.CFrame:GetComponents()
					local studs = {}
					for _, c in p:GetChildren() do
						if c.ClassName == "Texture" and c.Name == "Studs" then
							table.insert(studs, __str(c.Face.Name))
						end
					end
					local shape = "Block"
					if p.ClassName == "WedgePart" then
						shape = "Wedge"
					elseif p.ClassName == "CornerWedgePart" then
						shape = "CornerWedge"
					elseif p.Shape then
						shape = p.Shape.Name
					end
					table.insert(partsJson, table.concat({
						'{"n":', __str(p.Name),
						',"sh":', __str(shape),
						',"s":[', __num(p.Size.X), ",", __num(p.Size.Y), ",", __num(p.Size.Z), "]",
						',"cf":[', table.concat({ __num(x), __num(y), __num(z), __num(r00), __num(r01), __num(r02), __num(r10), __num(r11), __num(r12), __num(r20), __num(r21), __num(r22) }, ","), "]",
						',"c":', __col(p.Color),
						',"m":', __str(p.Material.Name),
						',"t":', __num(p.Transparency),
						',"st":[', table.concat(studs, ","), "]",
						"}",
					}))
				end
			end
			if p.ClassName == "BillboardGui" or p.ClassName == "SurfaceGui" then
				local adornee = p.Adornee or p.Parent
				if adornee and __mock.isA(adornee.ClassName, "BasePart") and p.Enabled ~= false then
					local lines = {}
					for _, l in p:GetDescendants() do
						if (l.ClassName == "TextLabel" or l.ClassName == "TextButton") and l.Text and l.Text ~= "" and l.Visible ~= false then
							local h = 1
							if l.Size and l.Size.Y then
								h = l.Size.Y.Scale
							end
							table.insert(lines, '{"text":' .. __str(l.Text) .. ',"c":' .. __col(l.TextColor3 or Color3.new(1, 1, 1)) .. ',"h":' .. __num(h) .. "}")
						end
					end
					local pos = adornee.CFrame
					local off = p.StudsOffsetWorldSpace or Vector3.new(0, 0, 0)
					local so = p.StudsOffset or Vector3.new(0, 0, 0)
					local w, h = 4, 2
					if p.ClassName == "BillboardGui" and p.Size then
						w, h = p.Size.X.Scale, p.Size.Y.Scale
					end
					local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = pos:GetComponents()
					table.insert(guisJson, table.concat({
						'{"k":', __str(p.ClassName),
						',"face":', __str(p.Face and p.Face.Name or "Front"),
						',"cf":[', table.concat({ __num(x), __num(y), __num(z), __num(r00), __num(r01), __num(r02), __num(r10), __num(r11), __num(r12), __num(r20), __num(r21), __num(r22) }, ","), "]",
						',"ps":[', __num(adornee.Size.X), ",", __num(adornee.Size.Y), ",", __num(adornee.Size.Z), "]",
						',"off":[', __num(off.X + so.X), ",", __num(off.Y + so.Y), ",", __num(off.Z + so.Z), "]",
						',"wh":[', __num(w), ",", __num(h), "]",
						',"lines":[', table.concat(lines, ","), "]}",
					}))
				end
			end
		end
		if entry.label then
			local cf, size = model:GetBoundingBox()
			table.insert(labelsJson, '{"text":' .. __str(entry.label) .. ',"p":[' .. __num(cf.X) .. "," .. __num(cf.Y + size.Y / 2 + 2) .. "," .. __num(cf.Z) .. "]}")
		end
	end
	__out('{"parts":[' .. table.concat(partsJson, ",") .. '],"guis":[' .. table.concat(guisJson, ",") .. '],"labels":[' .. table.concat(labelsJson, ",") .. "]}")
end

function __flush()
	__emit(table.concat(__chunks))
	table.clear(__chunks)
end
