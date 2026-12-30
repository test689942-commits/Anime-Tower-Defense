--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local EndScreen = {}
local TWEEN = TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local FADE = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

--// Animation \\--

local function scaleFor(object)
	local existing = object:FindFirstChild("ResultAnimationScale")
	if existing and existing:IsA("UIScale") then
		return existing
	end
	local scale = Instance.new("UIScale")
	scale.Name = "ResultAnimationScale"
	scale.Parent = object
	return scale
end

local function pop(object, delayTime, valid)
	local scale = scaleFor(object)
	scale.Scale = 0.01
	task.delay(delayTime, function()
		if valid() then
			TweenService:Create(scale, TWEEN, { Scale = 1 }):Play()
		end
	end)
end

local function buttonEffects(button)
	local scale = scaleFor(button)
	local function animate(value)
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = value }):Play()
	end
	button.MouseEnter:Connect(function() animate(1.07) end)
	button.MouseLeave:Connect(function() animate(1) end)
	button.MouseButton1Down:Connect(function() animate(0.94) end)
	button.MouseButton1Up:Connect(function() animate(1.07) end)
end

local function commas(value)
	local number = tostring(math.max(0, math.floor(value + 0.5)))
	local result = number
	while true do
		local updated, count = string.gsub(result, "^(%d+)(%d%d%d)", "%1,%2")
		result = updated
		if count == 0 then
			return result
		end
	end
end

local function countUp(label, value, delayTime, valid)
	local amount = Instance.new("NumberValue")
	amount.Value = 0
	label.Text = "0"
	amount.Changed:Connect(function()
		if valid() then
			label.Text = commas(amount.Value)
		end
	end)
	task.delay(delayTime, function()
		if not valid() then
			amount:Destroy()
			return
		end
		local tween = TweenService:Create(amount, TweenInfo.new(1.1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Value = value })
		tween.Completed:Connect(function() amount:Destroy() end)
		tween:Play()
	end)
end

local function textRow(holder, title)
	for _, child in ipairs(holder:GetChildren()) do
		local label = child:FindFirstChild("Title")
		if child:IsA("Frame") and label and label:IsA("TextLabel") and label.Text == title then
			return child
		end
	end
	return nil
end

local function durationText(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
end

--// Result Visibility \\--

local function isolateUi(playerGui, endScreen)
	local hidden = {}
	local coreStates = {}
	local connections = {}
	local closed = false

	local function hide(object)
		if not object:IsA("LayerCollector") or object == endScreen or object:IsDescendantOf(endScreen) or hidden[object] then
			return
		end
		local state = { enabled = object.Enabled }
		hidden[object] = state
		state.connection = object:GetPropertyChangedSignal("Enabled"):Connect(function()
			if not closed and object.Enabled then
				state.enabled = true
				object.Enabled = false
			end
		end)
		object.Enabled = false
	end

	local function restore()
		if closed then
			return
		end
		closed = true
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		for object, state in pairs(hidden) do
			state.connection:Disconnect()
			if object:IsDescendantOf(playerGui) and not object:IsDescendantOf(endScreen) then
				object.Enabled = state.enabled
			end
		end
		for kind, enabled in pairs(coreStates) do
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, enabled)
		end
	end

	table.insert(connections, playerGui.DescendantAdded:Connect(hide))
	table.insert(connections, endScreen:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not endScreen.Enabled then
			restore()
		end
	end))
	table.insert(connections, endScreen.Destroying:Connect(restore))
	for _, object in ipairs(playerGui:GetDescendants()) do
		hide(object)
	end
	for _, kind in ipairs(Enum.CoreGuiType:GetEnumItems()) do
		if kind ~= Enum.CoreGuiType.All then
			local ok, enabled = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, kind)
			if ok then
				local changed = pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, false)
				if changed then
					coreStates[kind] = enabled
				end
			end
		end
	end
	task.spawn(function()
		while not closed do
			task.wait(0.5)
			if closed then
				return
			end
			for kind in pairs(coreStates) do
				local ok, enabled = pcall(StarterGui.GetCoreGuiEnabled, StarterGui, kind)
				if ok and enabled then
					coreStates[kind] = true
					pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, false)
				end
			end
		end
	end)
end

--// Result Screen \\--

function EndScreen.Start(player, playerGui)
	local gui = playerGui:WaitForChild("EndScreen")
	local holder = gui:WaitForChild("Holder")
	local layout = holder:WaitForChild("ConstraintedHolder")
	local buttons = layout:WaitForChild("ButtonsHolder")
	local leave = buttons:WaitForChild("LeaveButton")
	local retry = buttons:WaitForChild("RetryButton")
	local retryLabel = retry:WaitForChild("Label")
	local nextButton = buttons:WaitForChild("NextButton")
	local returnFrame = layout:WaitForChild("ReturnFrame")
	local result = layout:WaitForChild("ResultText")
	local stats = layout:WaitForChild("StatsFrame"):WaitForChild("Holder")
	local rewards = layout:WaitForChild("RewardsFrame"):WaitForChild("Holder")
	local details = layout:WaitForChild("Details")
	local mvpDamage = layout:WaitForChild("MVPDamageResult")
	local returnMain = returnFrame:WaitForChild("MainText")
	local returnShadow = returnFrame:WaitForChild("TextShadow")
	local remote = ReplicatedStorage:WaitForChild("MatchResultRequest")
	local shown = false
	local retryRequested = false
	local background = holder.BackgroundTransparency
	local coinsRow
	local gemsRow
	local tokenRow
	local rewardCounted = false
	local shownRound
	local animationVersion = 0
	local pressed = {}
	local lastLeave = -math.huge
	local shimmer
	local resultShadow = result:FindFirstChildOfClass("UIShadow")
	local shadowColor = resultShadow and resultShadow.Color

	local function animationGuard()
		local version = animationVersion
		return function()
			return shown and animationVersion == version
		end
	end

	local function close()
		if not shown then
			return
		end
		shown = false
		table.clear(pressed)
		animationVersion += 1
		rewardCounted = false
		if shimmer then
			shimmer:Cancel()
			shimmer = nil
		end
		gui.Enabled = false
	end

	local function updateRewards()
		if not shown or not gemsRow or not coinsRow or not tokenRow or rewardCounted then
			return
		end
		local outcome = ReplicatedStorage:GetAttribute("MatchState")
		local status = player:GetAttribute("MatchReturnStatus")
		local queued = player:GetAttribute("MatchRewardQueued") == true
		if queued or outcome == "Defeat" or RunService:IsStudio() or status == "Unverified" then
			rewardCounted = true
			local multiplier = queued and 1 or 0
			local valid = animationGuard()
			countUp(gemsRow.Value, (ReplicatedStorage:GetAttribute("MatchRewardGems") or 0) * multiplier, 0.2, valid)
			countUp(coinsRow.Value, (ReplicatedStorage:GetAttribute("MatchRewardCoins") or 0) * multiplier, 0.3, valid)
			countUp(tokenRow.Value, (ReplicatedStorage:GetAttribute("MatchRewardTraitTokens") or 0) * multiplier, 0.4, valid)
		else
			gemsRow.Value.Text = "..."
			coinsRow.Value.Text = "..."
			tokenRow.Value.Text = "..."
		end
	end

	local function statusText()
		local status = player:GetAttribute("MatchReturnStatus")
		local deadline = player:GetAttribute("MatchReturnAt")
		local message = "Preparing results..."
		if (status == "SavingReward" or status == "RewardRetry") and type(deadline) == "number" then
			local remaining = math.max(0, math.ceil(deadline - Workspace:GetServerTimeNow()))
			message = remaining > 0 and "Return to lobby in " .. remaining .. " seconds" or "Saving rewards..."
		elseif status == "Unverified" then
			message = "Unable to verify rewards"
		elseif status == "ReturnUnavailable" then
			message = "Unable to return to lobby."
		elseif status == "Returning" then
			message = "Returning to lobby..."
		elseif status == "Retrying" then
			message = "Starting retry..."
		elseif status == "RetryUnavailable" then
			message = "Retry unavailable. Try again."
		elseif (status == "Countdown" or status == "TeleportRetry") and type(deadline) == "number" then
			local remaining = math.max(0, math.ceil(deadline - Workspace:GetServerTimeNow()))
			message = status == "TeleportRetry" and "Teleport failed. Retrying in " .. remaining .. "s"
				or "Return to lobby in " .. remaining .. " seconds"
		end
		returnMain.Text = message
		returnShadow.Text = message
		updateRewards()
	end

	local function show()
		if shown or ReplicatedStorage:GetAttribute("MatchResultReady") ~= true then
			return
		end
		local outcome = ReplicatedStorage:GetAttribute("MatchState")
		local round = ReplicatedStorage:GetAttribute("MatchRound") or 1
		local resultRound = ReplicatedStorage:GetAttribute("MatchResultRound") or 1
		if (outcome ~= "Victory" and outcome ~= "Defeat") or round ~= resultRound then
			return
		end
		shown = true
		lastLeave = -math.huge
		retryRequested = false
		retryLabel.Text = "Retry: 0/1"
		returnFrame.Visible = true
		shownRound = round
		animationVersion += 1
		local valid = animationGuard()
		result.Text = outcome == "Victory" and "VICTORY!" or "DEFEAT!"
		local victoryGradient = result:WaitForChild("VictoryGradient")
		local defeatGradient = result:WaitForChild("DefeatGradient")
		victoryGradient.Enabled = outcome == "Victory"
		defeatGradient.Enabled = outcome == "Defeat"
		local resultGradient = outcome == "Victory" and victoryGradient or defeatGradient
		resultGradient.Offset = Vector2.new(-0.5, 0)
		shimmer = TweenService:Create(resultGradient, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, true),
			{ Offset = Vector2.new(0.5, 0) })
		shimmer:Play()
		if resultShadow then
			resultShadow.Color = outcome == "Defeat" and Color3.fromRGB(150, 12, 40) or shadowColor
		end
		details:WaitForChild("Map"):WaitForChild("Value").Text = "Chapter 1"
		details:WaitForChild("Difficulty"):WaitForChild("Value").Text = tostring(ReplicatedStorage:GetAttribute("MatchDifficulty") or "Normal")
		details:WaitForChild("Wave reached"):WaitForChild("Value").Text = tostring(ReplicatedStorage:GetAttribute("Wave") or 0)
			.. " / " .. tostring(ReplicatedStorage:GetAttribute("MaxWave") or 0)
		local damage = math.max(0, ReplicatedStorage:GetAttribute("MatchResultDamage") or 0)
		local kills = math.max(0, ReplicatedStorage:GetAttribute("MatchResultKills") or 0)
		local killRow = assert(textRow(stats, "Enemies Killed:"), "EndScreen missing enemies killed row")
		local damageRow = assert(textRow(stats, "Damage Dealt:"), "EndScreen missing damage dealt row")
		local timeRow = assert(textRow(stats, "Play Time:"), "EndScreen missing play time row")
		gemsRow = assert(textRow(rewards, "Gems Earned:"), "EndScreen missing gems row")
		local otherRow = textRow(rewards, "Coins Earned:") or textRow(rewards, "EXP Earned:")
		assert(otherRow, "EndScreen missing second rewards row")
		otherRow.Title.Text = "Coins Earned:"
		coinsRow = otherRow
		if not tokenRow then
			tokenRow = coinsRow:Clone()
			tokenRow.Name = "TraitTokenResult"
			tokenRow.Title.Text = "Trait Tokens:"
			tokenRow.LayoutOrder = 3
			tokenRow.Parent = rewards
		end
		timeRow.Value.Text = durationText(ReplicatedStorage:GetAttribute("MatchDuration") or 0)
		layout:WaitForChild("MVPResult").Text = player.DisplayName
		layout:WaitForChild("MVPAvatar").Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=420&h=420"
		local damageText = "Most Damage: " .. commas(damage)
		mvpDamage:WaitForChild("MainText").Text = damageText
		mvpDamage:WaitForChild("TextShadow").Text = damageText
		countUp(killRow.Value, kills, 0.8, valid)
		countUp(damageRow.Value, damage, 0.95, valid)
		for index, object in ipairs({ result, layout.MVPTitle, layout.MVPAvatar, layout.MVPResult, mvpDamage, layout.StatsFrame, layout.RewardsFrame, details, returnFrame, buttons }) do
			pop(object, (index - 1) * 0.11, valid)
		end
		for index, row in ipairs({ killRow, damageRow, timeRow, gemsRow, coinsRow, tokenRow }) do
			pop(row, 0.65 + index * 0.1, valid)
		end
		holder.BackgroundTransparency = 1
		gui.Enabled = true
		TweenService:Create(holder, FADE, { BackgroundTransparency = background }):Play()
		statusText()
	end

	local function requestLeave()
		if not shown or not gui.Enabled or retryRequested or os.clock() - lastLeave < 0.5 then
			return
		end
		lastLeave = os.clock()
		remote:FireServer("Leave")
	end

	local function requestRetry()
		if not shown or not gui.Enabled or retryRequested then
			return
		end
		retryRequested = true
		retryLabel.Text = "Retry: 1/1"
		returnFrame.Visible = false
		remote:FireServer("Retry")
	end

	local function buttonAt(position)
		for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(position.X, position.Y)) do
			if object == retry or object:IsDescendantOf(retry) then
				return retry
			elseif object == leave or object:IsDescendantOf(leave) then
				return leave
			end
		end
		return nil
	end

	leave.Activated:Connect(requestLeave)
	retry.Activated:Connect(requestRetry)
	UserInputService.InputBegan:Connect(function(input)
		if not shown or not gui.Enabled then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressed[input] = buttonAt(input.Position)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local button = pressed[input]
		pressed[input] = nil
		if not shown or not gui.Enabled or not button or buttonAt(input.Position) ~= button then
			return
		end
		if button == retry then
			requestRetry()
		else
			requestLeave()
		end
	end)
	nextButton.Interactable = false
	nextButton:WaitForChild("Label").Text = "Coming Soon"
	buttonEffects(leave)
	buttonEffects(retry)
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if shown and gui.Enabled then
			isolateUi(playerGui, gui)
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal("MatchRound"):Connect(function()
		if shown and (ReplicatedStorage:GetAttribute("MatchRound") or 1) ~= shownRound then
			close()
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal("MatchResultReady"):Connect(show)
	ReplicatedStorage:GetAttributeChangedSignal("MatchState"):Connect(function()
		if shown and ReplicatedStorage:GetAttribute("MatchState") == "Playing" then
			close()
		end
		show()
	end)
	player:GetAttributeChangedSignal("MatchReturnStatus"):Connect(function()
		if player:GetAttribute("MatchReturnStatus") == "RetryUnavailable" then
			retryRequested = false
			retryLabel.Text = "Retry: 0/1"
			returnFrame.Visible = true
		end
		statusText()
	end)
	player:GetAttributeChangedSignal("MatchReturnAt"):Connect(statusText)
	player:GetAttributeChangedSignal("MatchRewardQueued"):Connect(statusText)
	task.spawn(function()
		while gui.Parent do
			if shown then statusText() end
			task.wait(0.2)
		end
	end)
	show()
end

return EndScreen
