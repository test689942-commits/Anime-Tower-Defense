--// Setup \\--

local definitions = script.Parent:WaitForChild("Units"):WaitForChild("Definitions")
local trainingFighter = require(definitions:WaitForChild("TrainingFighter"))

return {
	[trainingFighter.Id] = trainingFighter,
}
