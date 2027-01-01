--// Unit Catalog \\--

local catalog = require(script.Parent:WaitForChild("UnitSystem"):WaitForChild("UnitCatalog"))
local entries = {}
for _, definition in ipairs(catalog.List()) do
	table.insert(entries, { Name = definition.Name, Id = definition.Id })
end
return entries
