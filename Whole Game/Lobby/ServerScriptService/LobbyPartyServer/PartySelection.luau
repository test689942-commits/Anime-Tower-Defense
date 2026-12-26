--// Setup \\--

local PartySelection = {}

--// Functions \\--

function PartySelection.Validate(config, selection)
	if type(selection) ~= "table" then
		return nil, "Choose a mode, map and difficulty."
	end

	local mode, mapId, difficulty = selection.Mode, selection.Map, selection.Difficulty
	if type(mode) ~= "string" or not table.find(config.Modes, mode) then
		return nil, "Invalid mode."
	end
	if type(difficulty) ~= "string" or not table.find(config.Difficulties, difficulty) then
		return nil, "Invalid difficulty."
	end
	local selectedMap
	for _, map in ipairs(config.Maps) do
		if map.Id == mapId and map.Modes[mode] then
			selectedMap = map
			break
		end
	end
	if not selectedMap then
		return nil, "Invalid map for this mode."
	end
	local reward = config.Rewards[mode] and config.Rewards[mode][difficulty]
	if not reward then
		return nil, "Reward preview is unavailable."
	end

	return {
		Mode = mode,
		Map = selectedMap.Id,
		Difficulty = difficulty,
		Preview = {
			Coins = reward.Coins,
			Gems = reward.Gems,
			TraitTokens = reward.TraitTokens,
		},
		PreviewOnly = true,
		LaunchAvailable = mode == "Story"
			and selectedMap.Id == "Chapter1"
			and difficulty == "Normal",
	}
end

return PartySelection
