--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchClock = require(ReplicatedStorage:WaitForChild("GameTowers"):WaitForChild("MatchClock"))
local OWNER_USER_ID = 346434781

--// Command \\--

return function(context, speed)
	if not context.Executor or context.Executor.UserId ~= OWNER_USER_ID then
		return "You do not have permission to change match speed."
	end
	if type(speed) ~= "number" or speed ~= speed or speed <= 0 or speed > 1e6 then
		return "Speed must be positive and no greater than 1e6."
	end
	MatchClock.SetRate(speed)
	local message = "Match speed set to " .. tostring(speed) .. "x."
	if speed > 20 then
		message ..= " Very high speeds may exceed Roblox's animation or frame-rate limits."
	end
	return message
end
