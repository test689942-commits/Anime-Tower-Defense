-- Public catalog: add each unit definition here under its unique ID.
-- Ownership, summoning and combat are not implemented.
local definitions = script.Parent:WaitForChild("Units"):WaitForChild("Definitions")
local trainingFighter = require(definitions:WaitForChild("TrainingFighter"))

return {
    [trainingFighter.Id] = trainingFighter,
}
