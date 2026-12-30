--// Services \\--

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

--// Variables \\--

local LOOP = { id = "rbxassetid://9114343925", volume = 0.27, speed = 1 }

local CUES = {
	{ frame = 2, id = "rbxassetid://9125647922", volume = 0.54, speed = 1 },
	{ frame = 122, id = "rbxassetid://9119707271", volume = 0.54, speed = 0.9, endsLoop = true },
	{ frame = 132, id = "rbxassetid://9120769331", volume = 0.42, speed = 1.3 },
}

local LOOP_FRAME = 17

--// Functions \\--

local function createSound(parent, info)
	local sound = Instance.new("Sound")
	sound.SoundId = info.id
	sound.Volume = info.volume
	sound.PlaybackSpeed = info.speed
	sound.RollOffMinDistance = 20
	sound.RollOffMaxDistance = 300
	sound.TimePosition = info.start or 0
	sound.Parent = parent

	return sound
end

local Sounds = {}

function Sounds.new(position)
	local anchor = Instance.new("Part")
	anchor.Name = "PortalSounds"
	anchor.Size = Vector3.one * 0.2
	anchor.Position = position
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Parent = workspace

	local loop = createSound(anchor, LOOP)
	loop.Looped = true
	loop.Volume = 0

	local nextCue = 1
	local loopStarted = false
	local controller = {}

	function controller.update(frame)
		if not loopStarted and frame >= LOOP_FRAME then
			loopStarted = true
			loop:Play()
			TweenService:Create(loop, TweenInfo.new(1), { Volume = LOOP.volume }):Play()
		end

		while CUES[nextCue] and frame >= CUES[nextCue].frame do
			local cue = CUES[nextCue]
			createSound(anchor, cue):Play()

			if cue.endsLoop then
				TweenService:Create(loop, TweenInfo.new(0.4), { Volume = 0 }):Play()
			end

			nextCue += 1
		end
	end

	function controller.stop()
		loop:Stop()
		Debris:AddItem(anchor, 7)
	end

	return controller
end

--// Setup \\--

task.spawn(function()
	local ids = { LOOP.id }
	for _, cue in CUES do
		table.insert(ids, cue.id)
	end
	ContentProvider:PreloadAsync(ids)
end)

return Sounds
