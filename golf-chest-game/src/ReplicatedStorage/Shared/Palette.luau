-- Palette: every color of the map and models in one table (prompt 4, section 0).
-- Tune colors here; builders never hard-code a hex value that lives in this table.

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

local Palette = {
	-- Map
	GrassLight = hex("#63DD5F"),
	GrassDark = hex("#48C952"),
	GrassHighlight = hex("#8FE48D"),
	CliffA = hex("#5A4E61"),
	CliffB = hex("#4A3F4F"),
	PathTan = hex("#E0A860"),
	PathTanDark = hex("#C98B4A"),
	TanBrick = hex("#C9A46B"),
	FenceBlue = hex("#4FA3E8"),
	FenceBrown = hex("#8B5A3C"),
	StallRed = hex("#D83A3A"),
	StallBlue = hex("#3C8DE0"),
	White = hex("#F5F5F5"),
	Gold = hex("#F2C14E"),
	IceCyan = hex("#67E8F9"),
	Navy = hex("#1F3A8A"),
	Black = hex("#14161C"),

	-- Golf practice station only
	NeonMagenta = hex("#FF2BD6"),
	MatPink = hex("#E23DC4"),
	NearBlack = hex("#14101F"),
	BullseyeRed = hex("#E53935"),

	-- Shared extras
	WoodBrown = hex("#8B5A3C"),
	WoodDark = hex("#5E3A24"),
	MetalGrey = hex("#9AA3AD"),
	ShaftBrown = hex("#4A2E1C"),
	TreeGreen = hex("#2F7D32"),
	TreeGreenLight = hex("#3F9A43"),
	Trunk = hex("#6B4226"),
	Rock = hex("#8C8F99"),
	RockDark = hex("#6B6E78"),
	Snow = hex("#FFFFFF"),
	PlacementRed = hex("#FF3B3B"),
	AdventRed = hex("#C62828"),
	BoardOrange = hex("#F5A623"),
	BoardGreen = hex("#4CAF50"),
	BoardPurple = hex("#9C5BD4"),
	NoobYellow = hex("#F5CD30"),
	NoobBlue = hex("#0D69AC"),
	NoobGreen = hex("#4B974B"),
	SellPink = hex("#FF6FAE"),
	ShopTextBlue = hex("#BFE6FF"),
}

-- Stud look (prompt 4, section 0): one tiled stud texture on top faces and brick walls.
-- 3014551673 is the "Stud (Transparent)" image (2 x 2 studs per image).
Palette.StudTexture = "rbxassetid://3014551673"
Palette.StudsPerTile = 2
Palette.StudTransparency = 0.55

-- Optional checker texture. Leave empty to build checker floors from tiles (merged per row).
-- To save parts on huge floors, upload `tools/checker_8x8.png` and paste its image id here.
Palette.CheckerTexture = ""

return Palette
