-- Public entry point for unit classification submodules.
local units = script.Parent:WaitForChild("Units")
return {
    Rarities = require(units:WaitForChild("Rarities")),
    StatTiers = require(units:WaitForChild("StatTiers")),
}
