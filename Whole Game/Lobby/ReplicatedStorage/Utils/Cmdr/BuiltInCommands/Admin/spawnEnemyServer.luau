return function(_, name, amount)
	local mob = require(game.ServerScriptService.Main.Mob)
	local map = workspace.Map:FindFirstChildOfClass("Folder")
	
	local function getEnemyFromName(Name)
		local enemies = game.ServerStorage.Mobs:GetChildren()
		for i, PossibleEnemy in ipairs(enemies) do
			if PossibleEnemy.Name == Name then
				return PossibleEnemy.Name
			end
		end
		
		return nil
	end
	
	mob.Spawn(getEnemyFromName(name), amount, map)
	
	return("Command executed.")
end