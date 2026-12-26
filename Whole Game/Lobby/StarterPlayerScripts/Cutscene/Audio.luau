--// Services \\--

local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")

--// Variables \\--

local fxFolder = game:GetService("ReplicatedStorage"):WaitForChild("StarFX")
local sounds = fxFolder:WaitForChild("Sounds")

--// Functions \\--

local Audio = {}

function Audio.play(name, speed)
	local sound = sounds:FindFirstChild(name)

	if sound and sound.SoundId ~= "" then
		local originalSpeed = sound.PlaybackSpeed
		sound.PlaybackSpeed = speed or originalSpeed
		SoundService:PlayLocalSound(sound)
		sound.PlaybackSpeed = originalSpeed
	end
end

--// Setup \\--

task.spawn(function()
	ContentProvider:PreloadAsync(sounds:GetChildren())
end)

return Audio
