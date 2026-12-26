return function(_, amount, Base)
	local mapFolder = game.Workspace:WaitForChild("Map")
	local mapName = mapFolder:GetChildren()[1].Name
	if mapFolder:FindFirstChild(mapName) then
		local map = mapFolder:FindFirstChild(mapName)
		if map:FindFirstChild("Base") then
			local base = map:FindFirstChild("Base")
			if base:FindFirstChild("Humanoid") then
				local humanoid = base.Humanoid
				humanoid.MaxHealth = amount
				humanoid.Health = amount
			else
				return("Error: the base model does not contain a humanoid.")
			end
		else
			return("Error: the map folder does not contain a model named 'Base'.")
		end
	else
		return("Error: the map folder does not contain a folder with the map name.")
	end
	
	return("Command executed.")
end