return function()
	local folder = workspace:FindFirstChild("Units")
	if folder then
		folder:ClearAllChildren()
	end
	
	return("Command executed.")
end