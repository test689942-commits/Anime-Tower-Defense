--// Services \\--

local TweenService = game:GetService("TweenService")
local CardEffects = require(script.Parent:WaitForChild("CardEffects"))

--// Variables \\--

local MAX_VISIBLE = 4
local LIFETIME = 4
local STEP_GAP = 0.16
local ROLL_TIME = 0.25
local EXIT_TIME = 0.3
local EXIT_WAIT = 0.3
local ROW_HEIGHT = 0.16

local RewardFeed = {}
local rows = {}
local pending = {}
local processing = false
local leavingCount = 0

--// Gui State \\--

local function openGui(gui)
	if not gui:GetAttribute("LobbyCodePopupActive") then
		local summonActive = gui:GetAttribute("LobbySummonRewardsActive")
		local holder = gui:FindFirstChild("Holder")

		gui:SetAttribute("LobbyPopupGuiEnabled", gui.Enabled and not summonActive)

		if holder then
			gui:SetAttribute("LobbyPopupHolderVisible", holder.Visible)

			if not summonActive then
				holder.Visible = false
			end
		end

		gui:SetAttribute("LobbyCodePopupActive", true)
	end

	gui.Enabled = true
end

local function closeGui(gui)
	gui:SetAttribute("LobbyCodePopupActive", false)

	if gui:GetAttribute("LobbySummonRewardsActive") then
		return
	end

	local holder = gui:FindFirstChild("Holder")
	local holderVisible = gui:GetAttribute("LobbyPopupHolderVisible")

	if holder and holderVisible ~= nil then
		holder.Visible = holderVisible
	end

	gui.Enabled = gui:GetAttribute("LobbyPopupGuiEnabled") == true
end

--// Animation \\--

local function slotPosition(slot)
	return UDim2.fromScale(0.5, (slot + 0.5) * ROW_HEIGHT)
end

local function sidePosition(slot, popup)
	local camera = workspace.CurrentCamera
	local screenWidth = camera and camera.ViewportSize.X or 2000
	local popupLeft = popup and popup.AbsolutePosition.X or 0
	local distance = screenWidth - popupLeft

	return slotPosition(slot) + UDim2.fromOffset(distance, 0)
end

local function roll(group, position, duration, style, direction)
	local animation = TweenService:Create(
		group,
		TweenInfo.new(
			duration or ROLL_TIME,
			style or Enum.EasingStyle.Quad,
			direction or Enum.EasingDirection.Out
		),
		{ Position = position }
	)

	animation:Play()
end

local function arrangeRows()
	for index, row in ipairs(rows) do
		row.Slot = MAX_VISIBLE - 1 - (#rows - index)
		roll(row.Group, slotPosition(row.Slot))
	end
end

--// Rows \\--

local function rollOut(row)
	local index = table.find(rows, row)

	if not index then
		return
	end

	table.remove(rows, index)
	leavingCount += 1
	roll(
		row.Group,
		sidePosition(row.Slot, row.Group.Parent),
		EXIT_TIME,
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut
	)

	task.delay(EXIT_TIME, function()
		row.Group:Destroy()
		leavingCount -= 1

		if #rows == 0 and #pending == 0 and leavingCount == 0 then
			closeGui(row.Gui)
		end
	end)
end

local function removeDestroyedRows()
	for index = #rows, 1, -1 do
		if not rows[index].Group.Parent then
			table.remove(rows, index)
		end
	end
end

local function createGroup(popup, card)
	local group = Instance.new("Frame")
	group.Name = "RewardRow"
	group.AnchorPoint = Vector2.new(0.5, 0.5)
	group.BackgroundTransparency = 1
	group.Size = UDim2.fromScale(1, ROW_HEIGHT * 1.5)
	group.Position = sidePosition(MAX_VISIBLE - 1, popup)
	group.Parent = popup

	card.Position = UDim2.fromScale(0.98, 0.5)
	card.Size = UDim2.fromScale(0.92, 0.48)
	card.Visible = true
	card.Parent = group

	CardEffects.Play(card)

	return group
end

local function scheduleExit(row, delayTime)
	row.Version = (row.Version or 0) + 1

	local version = row.Version

	task.delay(delayTime, function()
		if row.Version == version then
			rollOut(row)
		end
	end)
end

local function addRow(entry)
	if not entry.Popup.Parent then
		entry.Card:Destroy()
		return
	end

	removeDestroyedRows()
	openGui(entry.Gui)
	entry.Popup.Visible = true

	local row = {
		Group = createGroup(entry.Popup, entry.Card),
		Gui = entry.Gui,
		Card = entry.Card,
	}

	table.insert(rows, row)

	arrangeRows()

	scheduleExit(row, LIFETIME)
end

--// Queue \\--

local function process()
	processing = true

	while #pending > 0 do
		if #rows >= MAX_VISIBLE then
			rollOut(rows[1])
			task.wait(EXIT_WAIT)
		end

		if #pending > 0 then
			addRow(table.remove(pending, 1))
		end

		task.wait(STEP_GAP)
	end

	processing = false
end

local function findByName(list, cardName)
	for index, entry in ipairs(list) do
		if entry.Card.Name == cardName then
			return entry, index
		end
	end

	return nil
end

local function addAmount(card, extra)
	card:SetAttribute("RewardAmount", card:GetAttribute("RewardAmount") + extra)
end

function RewardFeed.Push(gui, popup, cards)
	removeDestroyedRows()

	for _, card in ipairs(cards) do
		local amount = card:GetAttribute("RewardAmount")
		local shown, index = findByName(rows, card.Name)
		local waiting = findByName(pending, card.Name)

		if shown then
			addAmount(shown.Card, amount)
			CardEffects.Scramble(shown.Card)
			scheduleExit(shown, LIFETIME + index * STEP_GAP)
			card:Destroy()
		elseif waiting then
			addAmount(waiting.Card, amount)
			card:Destroy()
		else
			table.insert(pending, { Gui = gui, Popup = popup, Card = card })
		end
	end

	if not processing then
		task.spawn(process)
	end
end

return RewardFeed
