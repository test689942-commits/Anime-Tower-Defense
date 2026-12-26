--// Setup \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local Notifications = require(script.Parent:WaitForChild("Notifications"))
local LoadingScreen = require(script.Parent:WaitForChild("Teleport"):WaitForChild("LoadingScreen"))
local PartyController = {}

--// Helpers \\--

local function label(object)
	if not object then
		return nil
	end
	if object:IsA("TextLabel") then
		return object
	end
	local nested = object:FindFirstChildWhichIsA("TextLabel", true)
	if nested then
		return nested
	end
	return object:IsA("TextButton") and object or nil
end

local function connect(object, callback)
	if not object:IsA("GuiButton") then
		object = object:FindFirstChildWhichIsA("GuiButton", true) or object
	end
	if object:IsA("GuiButton") then
		object.Activated:Connect(callback)
	elseif object:IsA("GuiObject") then
		object.Active = true
		object.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				callback()
			end
		end)
	end
end

local function copy(selection)
	return { Mode = selection.Mode, Map = selection.Map, Difficulty = selection.Difficulty }
end

--// Controller \\--

function PartyController.Start(frames, navigation)
	local party = frames:FindFirstChild("Party")
	local modes = party and party:FindFirstChild("Modes")
	local chapters = party and party:FindFirstChild("Chapters")
	local details = party and party:FindFirstChild("Details")
	local difficulties = details and details:FindFirstChild("Difficulty")
	local rewards = details and details:FindFirstChild("Rewards")
	local start = party and (party:FindFirstChild("Play") or party:FindFirstChild("Start"))
	local exit = party and party:FindFirstChild("Exit")
	local remote = ReplicatedStorage:WaitForChild("LobbyPartyRequest", 15)
	if
		not (
			party
			and modes
			and chapters
			and difficulties
			and rewards
			and start
			and remote
			and remote:IsA("RemoteFunction")
		)
	then
		warn("Party selection UI or service is unavailable")
		return
	end

	local controls = {
		Mode = {
			Story = modes:FindFirstChild("StoryMode"),
			Infinite = modes:FindFirstChild("InfiniteMode"),
		},
		Map = {
			Chapter1 = chapters:FindFirstChild("Chapter1"),
			Chapter2 = chapters:FindFirstChild("Chapter2"),
			Chapter3 = chapters:FindFirstChild("Chapter3"),
		},
		Difficulty = {
			Normal = difficulties:FindFirstChild("Normal"),
			Hard = difficulties:FindFirstChild("Hard"),
			Expert = difficulties:FindFirstChild("Expert"),
		},
	}
	for category, options in pairs(controls) do
		for _, name in
			ipairs(
				category == "Mode" and { "Story", "Infinite" }
					or category == "Map" and { "Chapter1", "Chapter2", "Chapter3" }
					or { "Normal", "Hard", "Expert" }
			)
		do
			if not options[name] or not options[name]:IsA("GuiObject") then
				warn("Missing Party selection control: " .. category .. "." .. name)
				return
			end
		end
	end

	local rewardCoins = label(rewards:FindFirstChild("Coins"))
	local rewardGems = label(rewards:FindFirstChild("Gems"))
	local rewardTokens = label(rewards:FindFirstChild("TraitTokens"))
	local rewardCombined = label(rewards:FindFirstChild("XP"))
	if not rewardCoins or (not rewardCombined and not (rewardGems and rewardTokens)) then
		warn("Party reward preview labels are missing")
		return
	end

	local originals, current, desired, pending, sending = {}, nil, nil, nil, false
	for _, options in pairs(controls) do
		for _, control in pairs(options) do
			local text = label(control)
			if text then
				originals[control] = text.Text
			end
		end
	end

	local function render(result)
		current = result
		for category, options in pairs(controls) do
			for value, control in pairs(options) do
				local active = result[category] == value
				control:SetAttribute("LobbyPartySelected", active)
				local text = label(control)
				if text and originals[control] then
					text.Text = (active and "> " or "") .. originals[control]
				end
			end
		end
		local preview = result.Preview
		rewardCoins.Text = "Preview Coins: " .. tostring(preview.Coins)
		if rewardGems then
			rewardGems.Text = "Preview Gems: " .. tostring(preview.Gems)
		end
		if rewardTokens then
			rewardTokens.Text = "Preview Trait Tokens: " .. tostring(preview.TraitTokens)
		end
		if rewardCombined then
			local missing = {}
			if not rewardGems then
				table.insert(missing, "Gems: " .. tostring(preview.Gems))
			end
			if not rewardTokens then
				table.insert(missing, "Trait Tokens: " .. tostring(preview.TraitTokens))
			end
			rewardCombined.Visible = #missing > 0
			if #missing > 0 then
				rewardCombined.Text = "Preview " .. table.concat(missing, " | ")
			end
		end
	end

	local function send()
		if sending then
			return
		end
		sending = true
		task.spawn(function()
			while pending and party.Parent do
				local candidate = pending
				pending = nil
				task.wait(0.25)
				local ok, response = pcall(remote.InvokeServer, remote, "Select", candidate)
				if ok and response and response.Ok and response.Selection then
					render(response.Selection)
					if not pending then
						desired = copy(response.Selection)
					end
				else
					if not pending then
						desired = copy(current)
					end
					Notifications.Show(
						"Party",
						ok and response and response.Error or "Could not update selection."
					)
				end
			end
			sending = false
		end)
	end

	local activeLaunch
	for category, options in pairs(controls) do
		for value, control in pairs(options) do
			local field, choice = category, value
			connect(control, function()
				if not current or activeLaunch then
					return
				end
				local candidate = copy(desired or current)
				candidate[field] = choice
				desired = candidate
				pending = candidate
				send()
			end)
		end
	end
	if exit then
		connect(exit, function()
			if navigation and navigation.Hide then
				navigation.Hide("Party")
			end
		end)
	end
	local function finishLaunch(launch, message)
		if activeLaunch ~= launch or launch.Finishing then
			return
		end
		launch.Finishing = true
		if launch.Finish then
			local ok, problem = pcall(launch.Finish)
			if not ok then
				warn("Could not close loading screen: " .. tostring(problem))
			end
		end
		if activeLaunch == launch then
			activeLaunch = nil
		end
		if message then
			Notifications.Show(message)
		end
	end

	TeleportService.TeleportInitFailed:Connect(function(player, _result, _message, placeId, options)
		local launch = activeLaunch
		if player ~= Players.LocalPlayer or placeId ~= 87309381238658 or not launch then
			return
		end
		local failureId
		if options then
			local ok, data = pcall(options.GetTeleportData, options)
			if ok and type(data) == "table" and type(data.LaunchId) == "string" then
				failureId = data.LaunchId
			end
		end
		if failureId and not launch.Id then
			launch.PendingFailure = failureId
			return
		end
		if not failureId or failureId == launch.Id then
			task.spawn(finishLaunch, launch, "Could not start your match. Please try again.")
		end
	end)

	connect(start, function()
		if activeLaunch then
			return
		end
		if sending or pending or not current then
			Notifications.Show("Please wait for your selection to finish updating.")
			return
		end
		if not current.LaunchAvailable then
			Notifications.Show("Only Chapter 1, Story, Normal is available for testing.")
			return
		end
		local launch = {}
		activeLaunch = launch
		task.spawn(function()
			local ok, finish = pcall(LoadingScreen.Show, "Play")
			if not ok or type(finish) ~= "function" then
				warn("Cannot show loading screen: " .. tostring(finish))
				finishLaunch(launch, "Could not open the loading screen.")
				return
			end
			if activeLaunch ~= launch or launch.Finishing then
				pcall(finish)
				return
			end
			launch.Finish = finish
			task.delay(20, function()
				finishLaunch(launch, "Match launch timed out. Please try again.")
			end)
			local sent, response = pcall(remote.InvokeServer, remote, "Start")
			if not sent or type(response) ~= "table" or not response.Ok then
				finishLaunch(
					launch,
					sent and type(response) == "table" and response.Error
						or "Could not start your match."
				)
				return
			end
			launch.Id = response.LaunchId
			if launch.PendingFailure and launch.PendingFailure == launch.Id then
				finishLaunch(launch, "Could not start your match. Please try again.")
			end
		end)
	end)

	for attempt = 1, 3 do
		local ok, response = pcall(remote.InvokeServer, remote, "Get")
		if ok and response and response.Ok and response.Selection then
			render(response.Selection)
			desired = copy(response.Selection)
			return
		end
		if attempt < 3 then
			task.wait(0.35)
		end
	end
	warn("Could not load Party selection")
end

return PartyController
