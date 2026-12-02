-- SwingConfig (prompt 2, section 0): every duration, colour, FOV, text and size of the cutscenes.

local function c(h: string): Color3
	return Color3.fromHex(h)
end

return {
	-- phase A: aim
	fadeIn = 0.2,
	meterTravel = 1.0, -- seconds per full travel of the marker (ping-pong)
	perfectFrom = 19,
	showOddsPreview = true,
	letterbox = 0.06, -- of screen height, each bar
	letterboxTime = 0.15,
	aimFov = 70,
	-- phase B: swing
	backswing = 0.35,
	downswing = 0.12,
	hitStop = 0.07,
	squash = Vector3.new(0.6, 1.0, 1.4),
	launchFov = 80,
	shake = 0.15,
	-- phase C: flight
	flightFov = 85,
	flightRoll = 1, -- degrees
	secondsPerWorld = 1.0, -- 0.7 to 1.5
	minFlight = 1.0,
	maxFlight = 12,
	letterboxRetract = 1.5,
	tierColors = { c("FFFFFF"), c("FFE600"), c("FF9A00"), c("FF5FA2"), c("B15CFF"), c("4FE3FF") }, -- then rainbow
	-- phase D: landing
	landing = 1.0,
	skipAfter = 2.0,
	-- phase E: black chest
	silhouette = 0.25,
	dimBrightness = -0.4,
	dimSaturation = -0.6,
	tremble = 0.6,
	growTime = 1.8,
	growHeight = 40,
	growHeightGiant = 70,
	growWidth = 1.4,
	hold = 0.5,
	-- phase F: opening
	rattleBeats = 3,
	rattleTime = 0.8,
	flash = 0.15,
	splinters = 24,
	goldFlash = c("FFD54A"),
	diamondFlash = c("BFF4FF"),
	-- phase G: reveal
	revealCamera = "front", -- "front" or "topdown"
	revealTime = 2.5,
	-- phase H: return
	returnFlash = 0.4,
	-- practice (section 9)
	practice = {
		cameraOffset = Vector3.new(-3.5, 3, 3.5), -- behind-left of the address spot
		fov = 70,
		flight = 0.45,
		maxChests = 6,
		netRipple = 0.3,
		rippleRadius = 4,
		fadeAfter = 0.8,
	},
	-- free pet gift (section 10.4)
	giftOpen = 1.5,
	freePetBlackChestFrom = 10000,
}
