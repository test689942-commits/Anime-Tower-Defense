--// Services \\--

local Players = game:GetService("Players")
local MatchAdmin = {}
local handlers = {}
local OWNER_USER_ID = 346434781

--// Registration \\--

function MatchAdmin.Register(name, callback)
	assert(type(name) == "string" and type(callback) == "function" and not handlers[name], "Invalid match admin handler")
	handlers[name] = callback
end

--// Execution \\--

function MatchAdmin.Execute(executor, name, ...)
	if not executor or executor.Parent ~= Players or executor.UserId ~= OWNER_USER_ID then
		return "You do not have permission to use match commands."
	end
	local handler = handlers[name]
	if not handler then
		return "The match system is not ready yet. Try again."
	end
	local ok, result = pcall(handler, executor, ...)
	if not ok then
		warn("Match admin command failed: " .. tostring(result))
		return "The match command failed; check the server output."
	end
	return result
end

return MatchAdmin
