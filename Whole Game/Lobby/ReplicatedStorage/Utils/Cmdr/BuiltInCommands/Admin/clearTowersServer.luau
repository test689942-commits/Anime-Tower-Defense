return function()
	local folder = workspace:FindFirstChild("Towers")
	if folder then
		folder:ClearAllChildren()
	end
	
	return("Command executed.")
end