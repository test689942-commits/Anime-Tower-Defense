--// Services \\--

local MatchAdmin = require(script.Parent.Parent:WaitForChild("MatchAdmin"))

--// Command \\--

return function(context, name)
	return MatchAdmin.Execute(context.Executor, "SpawnUnit", name)
end
