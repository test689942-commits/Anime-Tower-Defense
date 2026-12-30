--// Storage \\--

local entries = {}
local MatchLoadouts = {}

function MatchLoadouts.Set(player, loadout)
	entries[player] = loadout
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in pairs(value) do
		result[key] = copy(item)
	end
	return result
end

function MatchLoadouts.Get(player)
	local loadout = entries[player]
	return loadout and copy(loadout)
end

function MatchLoadouts.Remove(player)
	entries[player] = nil
end

return MatchLoadouts
