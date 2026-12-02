-- Tutorial (prompt 1, section 7.9): the server checks every step and saves tutorialStep /
-- tutorialDone. A step finishes only when the player does the action. Runs once per player and
-- resumes after a rejoin. Skipping takes nothing away and gives nothing extra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Remotes = require(Shared.Remotes)
local State = require(script.Parent.State)

local Tutorial = {}

local hits: { [Player]: number } = {}

local function send(player: Player)
	local data = State.get(player)
	if data then
		Remotes.event("TutorialState"):FireClient(player, data.tutorialStep, data.tutorialDone)
	end
end
Tutorial.send = send

local function advance(player: Player, fromStep: number)
	local data = State.get(player)
	if not data or data.tutorialDone or data.tutorialStep ~= fromStep then
		return
	end
	data.tutorialStep += 1
	if data.tutorialStep > #TutorialConfig.steps then
		data.tutorialDone = true
	end
	State.dirty(player)
	send(player)
end

function Tutorial.bind(Practice, Swing)
	Practice.onHit.Event:Connect(function(player)
		local data = State.get(player)
		if data and not data.tutorialDone then
			if data.tutorialStep == 1 then
				hits[player] = (hits[player] or 0) + 1
				if hits[player] >= TutorialConfig.steps[1].hits then
					advance(player, 1)
				end
			end
		end
	end)
	Practice.onBoostClicked.Event:Connect(function(player)
		advance(player, 2)
	end)
	Swing.onSwing.Event:Connect(function(player)
		-- a swing while still on step 2 also counts as having seen POWER
		advance(player, 2)
		advance(player, 3)
	end)
end

-- placing a pet (step 4) and seeing the first money (step 5) are reported by Economy events
function Tutorial.onPlaced(player: Player)
	advance(player, 4)
end
function Tutorial.onIncome(player: Player)
	advance(player, 5)
end

Remotes.event("TutorialAction").OnServerEvent:Connect(function(player, action)
	if type(action) ~= "string" or not State.rateLimit(player, "TutorialAction", 0.5) then
		return
	end
	local data = State.get(player)
	if not data then
		return
	end
	-- the only client-reported step is acknowledging the finish screen
	if action == "finish" and data.tutorialStep == #TutorialConfig.steps then
		advance(player, #TutorialConfig.steps)
	elseif action == "powerSeen" and data.tutorialStep == 2 then
		-- POWER also completes when the player has looked at it for a while without a boost
		advance(player, 2)
	end
end)

Remotes.event("SkipTutorial").OnServerEvent:Connect(function(player)
	local data = State.get(player)
	if data and not data.tutorialDone then
		data.tutorialDone = true
		State.dirty(player)
		send(player)
	end
end)

game:GetService("Players").PlayerRemoving:Connect(function(p)
	hits[p] = nil
end)

return Tutorial
