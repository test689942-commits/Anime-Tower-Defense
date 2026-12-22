--// Services \\--

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

--// Modules \\--

local Notifications = require(script.Parent.Parent:WaitForChild("Notifications"))
local TraitsRarityPreview = require(script.Parent:WaitForChild("TraitsRarityPreview"))
local TraitIcons = require(script.Parent:WaitForChild("TraitIcons"))

--// Functions \\--

local TraitsController = {}

function TraitsController.new(frames, request, callbacks)
	local frame = frames:WaitForChild("Traits", 15)
	if not frame then
		warn("Missing authored Traits interface")
		return { Update = function() end, SelectUnit = function() end }
	end

	local chanceFrame = frame:WaitForChild("TraitChangeFrame")
	local chanceButton = frame:WaitForChild("TraitsChangeButton")
	local unitButton = frame:WaitForChild("UnitFrame")
	local unitCard = unitButton:WaitForChild("Frameunit")
	local unitName = unitCard:WaitForChild("Name")
	local viewport = unitCard:WaitForChild("ViewportFrame")
	local rarityPreview = TraitsRarityPreview.new(frame, unitCard)
	local rerollButton = frame:WaitForChild("RerollShardButton")
	local traitText = frame:WaitForChild("TraitsText")
	local remnantFrame = frame:WaitForChild("Remnant"):WaitForChild("Frame")
	local shard = remnantFrame:WaitForChild("Shard")
	local glow = remnantFrame:WaitForChild("Glow")
	local frameStroke = remnantFrame:FindFirstChildOfClass("UIStroke")
	local tokenLabel = frame:FindFirstChild("RerollShardAmount")
	local testButton = frame:WaitForChild("StudioXP")
	local rollScale = traitText:WaitForChild("TraitRollScale")
	local rollGradient = traitText:WaitForChild("TraitRollGradient")
	local originalTextColor = traitText.TextColor3
	local originalTextStrokeColor = traitText.TextStrokeColor3
	local originalTextStrokeTransparency = traitText.TextStrokeTransparency
	local originalGradientStates = {}
	for _, child in ipairs(traitText:GetChildren()) do
		if child:IsA("UIGradient") and child ~= rollGradient then
			originalGradientStates[child] = child.Enabled
		end
	end
	local shardScale = shard:WaitForChild("TraitRollScale")
	local function findGradient(target)
		local common = target and target:FindFirstChild("Common")
		if common and common:IsA("UIGradient") then
			return common
		end
		return target and target:FindFirstChildOfClass("UIGradient")
	end

	local glowGradient = findGradient(glow)
	local strokeGradient = findGradient(frameStroke)
	if not glowGradient or not strokeGradient then
		warn("Remnant.Frame needs existing gradients under Glow and UIStroke")
	end
	local function captureGradient(target)
		if not target then
			return nil
		end
		return {
			Color = target.Color,
			Transparency = target.Transparency,
			Offset = target.Offset,
			Rotation = target.Rotation,
			Enabled = target.Enabled,
		}
	end

	local originalGlowGradient = captureGradient(glowGradient)
	local originalStrokeGradient = captureGradient(strokeGradient)
	local originalGlowColor = glow.ImageColor3
	local originalStrokeColor = frameStroke and frameStroke.Color
	local originalStrokeEnabled = frameStroke and frameStroke.Enabled
	local otherFrameGradients = {}
	for _, parent in ipairs({ glow, frameStroke }) do
		for _, child in ipairs(parent:GetChildren()) do
			if child:IsA("UIGradient") and child ~= glowGradient and child ~= strokeGradient then
				otherFrameGradients[child] = child.Enabled
			end
		end
	end
	local imageProperties = { "Image", "ImageRectOffset", "ImageRectSize", "ImageColor3" }
	local defaultShard = {}
	for _, property in ipairs(imageProperties) do
		defaultShard[property] = shard[property]
	end
	local data = { Inventory = {}, Equipped = {} }
	local selectedId
	local lastPreviewId
	local lastPreviewRarity
	local rolling = false
	local shownTrait
	local hasShownTrait = false

	chanceFrame.Visible = false
	testButton.Visible = false

	local function selectedUnit()
		for _, unit in ipairs(data.Inventory or {}) do
			if unit.Id == selectedId then
				return unit
			end
		end
	end

	local function applyGradient(target, source)
		if not source or not source.Enabled then
			target.Enabled = false
			return
		end
		target.Color = source.Color
		target.Transparency = source.Transparency
		target.Offset = source.Offset
		target.Rotation = source.Rotation
		target.Enabled = true
	end

	local function restoreStates(states, active)
		for instance, enabled in pairs(states) do
			if active then
				instance.Enabled = false
			else
				instance.Enabled = enabled
			end
		end
	end

	local function showTrait(traitName)
		if hasShownTrait and shownTrait == traitName then
			return
		end
		hasShownTrait = true
		shownTrait = traitName
		local definition = traitName and data.TraitDefinitions and data.TraitDefinitions[traitName]
		traitText.Text = definition and definition.DisplayName or traitName or "No trait"
		local description = frame:FindFirstChild("TraitDescription")
		if description and (description:IsA("TextLabel") or description:IsA("TextButton")) then
			description.Text = definition and definition.Description or ""
		end
		local entry = traitName and chanceFrame:FindFirstChild(traitName)
		local nameLabel = entry and entry:FindFirstChild("TraitName")
		local validName = nameLabel and (nameLabel:IsA("TextLabel") or nameLabel:IsA("TextButton"))
		local source = entry and entry:FindFirstChild("TraitIcon")
		local validIcon = source and (source:IsA("ImageLabel") or source:IsA("ImageButton"))
		local iconGradient = validIcon and source:FindFirstChildOfClass("UIGradient")
		local entryStroke = entry and entry:FindFirstChildOfClass("UIStroke")
		local validStroke = entryStroke and entryStroke.Enabled

		traitText.TextColor3 = validName and nameLabel.TextColor3 or originalTextColor
		restoreStates(originalGradientStates, validName)
		applyGradient(rollGradient, validName and iconGradient)
		traitText.TextStrokeColor3 = validStroke and entryStroke.Color or originalTextStrokeColor
		traitText.TextStrokeTransparency = validStroke and entryStroke.Transparency
			or originalTextStrokeTransparency

		TraitIcons.ApplyGradient(shard, iconGradient, validIcon)
		if validIcon then
			for _, property in ipairs(imageProperties) do
				shard[property] = source[property]
			end
		elseif traitName then
			shard.Image = ""
		else
			for _, property in ipairs(imageProperties) do
				shard[property] = defaultShard[property]
			end
		end

		if not frameStroke or not glowGradient or not strokeGradient then
			return
		end

		if validStroke then
			restoreStates(otherFrameGradients, true)
			glow.ImageColor3 = iconGradient and iconGradient.Enabled and Color3.new(1, 1, 1)
				or entryStroke.Color
			frameStroke.Color = entryStroke.Color
			frameStroke.Enabled = true
			applyGradient(glowGradient, iconGradient)
			local sourceStrokeGradient = entryStroke:FindFirstChildOfClass("UIGradient")
			applyGradient(strokeGradient, sourceStrokeGradient or iconGradient)
		else
			restoreStates(otherFrameGradients, false)
			glow.ImageColor3 = originalGlowColor
			frameStroke.Color = originalStrokeColor
			frameStroke.Enabled = originalStrokeEnabled
			for property, value in pairs(originalGlowGradient) do
				glowGradient[property] = value
			end
			for property, value in pairs(originalStrokeGradient) do
				strokeGradient[property] = value
			end
		end
	end

	local function renderChances()
		local definitions = data.TraitDefinitions or {}
		local order = data.TraitOrder or {}
		local total = 0
		for _, name in ipairs(order) do
			local definition = definitions[name]
			if definition then
				total += definition.Weight
			end
		end

		for _, name in ipairs(order) do
			local definition = definitions[name]
			local entry = chanceFrame:FindFirstChild(name)
			local chance = entry and entry:FindFirstChild("TraitChange")
			local nameLabel = entry and entry:FindFirstChild("TraitName")
			local description = entry and entry:FindFirstChild("TraitDescription")
			if
				definition
				and description
				and (description:IsA("TextLabel") or description:IsA("TextButton"))
			then
				description.Text = definition.Description or ""
			end
			if
				definition
				and nameLabel
				and (nameLabel:IsA("TextLabel") or nameLabel:IsA("TextButton"))
			then
				nameLabel.Text = definition.DisplayName or name
			end
			if
				definition
				and chance
				and (chance:IsA("TextLabel") or chance:IsA("TextButton"))
				and total > 0
			then
				chance.Text = string.format("%.2f%%", definition.Weight / total * 100)
			end
		end
	end

	local function renderUnit(unit)
		TraitIcons.Update(unitCard:FindFirstChild("TraitIcon"), unit and unit.Trait, chanceFrame)
		if not unit then
			unitName.Text = "Select a unit"
			rarityPreview.Clear()
			lastPreviewId = nil
			lastPreviewRarity = nil
			viewport.Visible = false
			return
		end

		unitName.Text = unit.Name
		viewport.Visible = true
		if lastPreviewId ~= unit.Id then
			callbacks.Preview(viewport)
		end
		if lastPreviewId ~= unit.Id or lastPreviewRarity ~= unit.Rarity then
			rarityPreview.Apply(unit.Rarity)
			lastPreviewId = unit.Id
			lastPreviewRarity = unit.Rarity
		end
	end

	local function render()
		local unit = selectedUnit()
		if selectedId and not unit then
			selectedId = nil
		end

		renderUnit(unit)
		if not rolling then
			showTrait(unit and unit.Trait)
		end

		local progress = data.Progress or {}
		if tokenLabel and tokenLabel:IsA("TextLabel") then
			tokenLabel.Text = tostring(progress.TraitTokens or 0)
		end
		testButton.Visible = RunService:IsStudio() and unit ~= nil
		renderChances()
	end

	local function perform(action, extra)
		local unit = selectedUnit()
		if not unit then
			Notifications.Show("Traits", "Select a unit first.")
			return false
		end

		local argument = extra or {}
		argument.UnitId = unit.Id
		local success, response = request(action, argument)
		if not success then
			Notifications.Show("Traits", response.Error or "Please try again")
		end
		return success, response
	end

	local function animateRoll(result)
		local order = data.TraitOrder or {}
		if #order > 0 then
			for index = 1, 20 do
				showTrait(order[(index - 1) % #order + 1])
				task.wait(0.04 + index * 0.006)
			end
		end

		showTrait(result)
		for _, scale in ipairs({ rollScale, shardScale }) do
			scale.Scale = 0.65
			local animation = TweenService:Create(
				scale,
				TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			)
			animation:Play()
		end
	end

	unitButton.Activated:Connect(function()
		if not rolling then
			callbacks.OpenUnitSelection()
		end
	end)
	chanceButton.Activated:Connect(function()
		chanceFrame.Visible = not chanceFrame.Visible
	end)
	rerollButton.Activated:Connect(function()
		if rolling then
			return
		end

		rolling = true
		local success, response = perform("RerollTrait")
		if success and response and response.RolledTrait then
			animateRoll(response.RolledTrait)
		end
		rolling = false
		render()
	end)
	testButton.Activated:Connect(function()
		if not rolling then
			perform("StudioAwardXP")
		end
	end)

	return {
		Update = function(snapshot)
			data = snapshot
			render()
		end,
		SelectUnit = function(unitId)
			selectedId = unitId
			render()
		end,
	}
end

return TraitsController
