return function()
	local folder = workspace:FindFirstChild("Mobs")
	if folder then
		folder:ClearAllChildren()
	end
	
	return("Command executed.")
end