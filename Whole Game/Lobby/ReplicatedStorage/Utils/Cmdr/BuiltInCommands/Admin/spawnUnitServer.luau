return function(_, name, amount)
	local unit = require(game.ServerScriptService.Main.Unit)
	local map = workspace.Map:FindFirstChildOfClass("Folder")
	
	local function getUnitFromName(Name)
		local Units = game.ServerStorage.Units:GetChildren()
		for i, PossibleUnit in ipairs(Units) do
			if PossibleUnit.Name == Name then
				return PossibleUnit.Name
			end
		end
		
		return nil
	end
	
	unit.Spawn(getUnitFromName(name), amount, map)
	
	return("Command executed.")
end