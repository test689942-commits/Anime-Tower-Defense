return function(_, player, amount)
	player.Bucks.Value += amount
	
	return("Command executed.")
end