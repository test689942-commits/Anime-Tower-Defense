--// Migration \\--

local RemoveTempUnits = {}

local function isTempUnit(unit)
	if type(unit) ~= "table" or type(unit.UnitId) ~= "string" then
		return false
	end
	return unit.UnitId == "TempUnit" or string.sub(unit.UnitId, 1, 9) == "TempUnit_"
end

function RemoveTempUnits.Apply(data)
	assert(type(data) == "table" and type(data.Inventory) == "table" and type(data.Equipped) == "table", "Validated inventory and equipped arrays are required")
	local removedIds = {}
	local removedCount = 0
	for index = #data.Inventory, 1, -1 do
		local unit = data.Inventory[index]
		if isTempUnit(unit) then
			removedIds[unit.Id] = true
			table.remove(data.Inventory, index)
			removedCount += 1
		end
	end
	for index = #data.Equipped, 1, -1 do
		if removedIds[data.Equipped[index]] then
			table.remove(data.Equipped, index)
		end
	end
	return removedCount
end

return RemoveTempUnits
