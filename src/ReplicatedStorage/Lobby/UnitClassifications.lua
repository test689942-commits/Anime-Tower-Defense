--// Setup \\--

local units = script.Parent:WaitForChild("Units")
return {
	Rarities = require(units:WaitForChild("Rarities")),
	StatTiers = require(units:WaitForChild("StatTiers")),
}
