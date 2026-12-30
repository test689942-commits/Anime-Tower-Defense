--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local MatchClock = {}

--// Shared Time \\--

local function state()
	local encoded = ReplicatedStorage:GetAttribute("MatchClock")
	if type(encoded) == "string" then
		local epochText, baseText, speedText = encoded:match("^([^|]+)|([^|]+)|([^|]+)$")
		local epoch, base, speed = tonumber(epochText), tonumber(baseText), tonumber(speedText)
		if epoch and base and speed and epoch == epoch and base == base and speed == speed
			and math.abs(epoch) < math.huge and math.abs(base) < math.huge and speed > 0 and speed <= 1e6
		then
			return epoch, base, speed
		end
	end
	return 0, 0, 1
end

function MatchClock.Now()
	local epoch, base, speed = state()
	return base + (Workspace:GetServerTimeNow() - epoch) * speed
end

function MatchClock.Rate()
	local _, _, speed = state()
	return speed
end

function MatchClock.SetRate(speed)
	assert(RunService:IsServer(), "Only the match server can change speed")
	assert(type(speed) == "number" and speed == speed and speed > 0 and speed <= 1e6, "Invalid match speed")
	local now = Workspace:GetServerTimeNow()
	local current = MatchClock.Now()
	ReplicatedStorage:SetAttribute("MatchClock", string.format("%.17g|%.17g|%.17g", now, current, speed))
end

function MatchClock.Wait(duration)
	local deadline = MatchClock.Now() + math.max(0, duration)
	repeat
		RunService.Heartbeat:Wait()
	until MatchClock.Now() >= deadline
end

function MatchClock.Delay(duration, callback)
	task.spawn(function()
		MatchClock.Wait(duration)
		callback()
	end)
end

return MatchClock
