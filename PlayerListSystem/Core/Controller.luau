local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Root = script.Parent.Parent
local Config = require(Root:WaitForChild("Config"))
local Themes = require(Root:WaitForChild("Themes"))
local WaveText = require(script.Parent:WaitForChild("WaveText"))
local SparkleEmitter = require(script.Parent:WaitForChild("SparkleEmitter"))
local Animator = require(script.Parent:WaitForChild("Animator"))

type Theme = Themes.Theme
type AnimStyle = Themes.AnimStyle
type WaveInstance = WaveText.WaveText
type SparkleInstance = SparkleEmitter.SparkleEmitter

type SelectedInfo = {
	Key: string,
	Player: Player?,
	Row: Frame,
	DisplayName: string,
	Username: string,
	Theme: Theme,
	AnimStyle: AnimStyle?,
}

type RowRecord = {
	Key: string,
	Player: Player?,
	Row: Frame,
	Button: ImageButton,
	Wave: WaveInstance,
	Sparkles: SparkleInstance,
	LevelLabel: TextLabel,
	PlaytimeShadow: TextLabel,
	PlaytimeMain: TextLabel,
	Connections: { RBXScriptConnection },
}

local ATTR_THEME = Config.Attributes.Theme
local ATTR_ANIM = Config.Attributes.Anim
local ATTR_PLAYTIME = Config.Attributes.Playtime
local LEVEL_STAT = Config.LevelStatName

local Controller = {}

local localPlayer = Players.LocalPlayer
local started = false
local isOpen = Config.DefaultOpen
local selected: SelectedInfo? = nil
local initialIndex = 0

local mainPanel: Frame
local headerCanvas: CanvasGroup
local scrollFrame: ScrollingFrame
local toggleButton: ImageButton
local actionPopup: CanvasGroup
local popupAvatar: ImageLabel
local popupNameHolder: Frame
local popupUsername: TextLabel
local addFriendBtn: ImageButton
local addFriendLabel: TextLabel
local tradeBtn: ImageButton
local examineBtn: ImageButton
local blockBtn: ImageButton
local rowTemplate: Frame
local sparkleAssets: Folder
local tradeRemote: RemoteEvent?

local popupWave: WaveInstance? = nil
local popupSparkles: SparkleInstance? = nil
local rows: { [string]: RowRecord } = {}
local globalConns: { RBXScriptConnection } = {}

local function formatPlaytime(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return string.format("%dh %dm", math.floor(s / 3600), math.floor((s % 3600) / 60))
end

local function readLevel(player: Player): number
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local stat = ls:FindFirstChild(LEVEL_STAT)
		if stat and (stat:IsA("IntValue") or stat:IsA("NumberValue")) then
			return math.floor(stat.Value)
		end
	end
	local attr = player:GetAttribute(LEVEL_STAT)
	return if typeof(attr) == "number" then math.floor(attr) else Config.DefaultLevel
end

local function readPlaytime(player: Player): number
	local attr = player:GetAttribute(ATTR_PLAYTIME)
	return if typeof(attr) == "number" then attr else 0
end

local function readTheme(player: Player): Theme
	local attr = player:GetAttribute(ATTR_THEME)
	if typeof(attr) == "string" then
		return Themes.Get(attr)
	end
	return Themes.ByIndex(math.abs(player.UserId) + 1)
end

local function readAnim(player: Player): AnimStyle?
	local attr = player:GetAttribute(ATTR_ANIM)
	return if typeof(attr) == "string" then (attr :: AnimStyle) else nil
end

local function containsPoint(gui: GuiObject, pos: Vector2): boolean
	if not gui.Visible then
		return false
	end
	local p = gui.AbsolutePosition
	local s = gui.AbsoluteSize
	return pos.X >= p.X and pos.X <= p.X + s.X and pos.Y >= p.Y and pos.Y <= p.Y + s.Y
end

local function clearPopupVFX()
	if popupWave then
		popupWave:Destroy()
		popupWave = nil
	end
	if popupSparkles then
		popupSparkles:Destroy()
		popupSparkles = nil
	end
end

local function closePopup(instant: boolean?)
	selected = nil
	if instant then
		actionPopup.Visible = false
		actionPopup.GroupTransparency = 0
		clearPopupVFX()
		return
	end
	Animator.ClosePopup(actionPopup, function()
		if not selected then
			clearPopupVFX()
		end
	end)
end

local function openPopup(info: SelectedInfo)
	if selected and selected.Key == info.Key and actionPopup.Visible then
		closePopup(false)
		return
	end

	local alreadyOpen = actionPopup.Visible and selected ~= nil
	clearPopupVFX()
	selected = info

	for _, childName in ipairs({ "ShadowLabel", "MainLabel" }) do
		local placeholder = popupNameHolder:FindFirstChild(childName)
		if placeholder and placeholder:IsA("GuiObject") then
			placeholder.Visible = false
		end
	end

	local targetY = Animator.ComputePopupY(mainPanel, actionPopup, info.Row)
	if alreadyOpen then
		Animator.MovePopup(actionPopup, targetY)
	else
		Animator.OpenPopup(actionPopup, targetY)
	end

	local wave = WaveText.new(popupNameHolder, info.DisplayName, info.Theme, {
		BaseTextSize = 16,
		MinTextSize = 10,
		MaxWidthRatio = 0.96,
		ShadowOffsetY = 1.6,
		StrokeThickness = 1.6,
		LayoutOrder = 1,
		AnimStyle = info.AnimStyle,
	})
	popupWave = wave
	popupSparkles = SparkleEmitter.new(wave.Container, sparkleAssets, info.Theme, Config.Animation.SparklesInPopup)

	local animLabel = info.AnimStyle or info.Theme.AnimStyle
	popupUsername.Text = if info.Player
		then "@" .. info.Username
		else string.format("@%s · %s", info.Username, animLabel)

	local targetPlayer = info.Player
	if not targetPlayer then
		addFriendLabel.Text = "Preview"
		popupAvatar.Image = ""
		return
	end

	if targetPlayer == localPlayer then
		addFriendLabel.Text = "You"
	else
		addFriendLabel.Text = "Add Friend"
		task.spawn(function()
			local ok, isFriend = pcall(localPlayer.IsFriendsWith, localPlayer, targetPlayer.UserId)
			if ok and isFriend and selected and selected.Key == info.Key then
				addFriendLabel.Text = "Friends"
			end
		end)
	end

	popupAvatar.Image = ""
	task.spawn(function()
		local ok, url = pcall(
			Players.GetUserThumbnailAsync,
			Players,
			targetPlayer.UserId,
			Enum.ThumbnailType.HeadShot,
			Enum.ThumbnailSize.Size150x150
		)
		if ok and typeof(url) == "string" and selected and selected.Key == info.Key then
			popupAvatar.Image = url
		end
	end)
end

local function buildRow(
	key: string,
	order: number,
	displayName: string,
	theme: Theme,
	animStyle: AnimStyle?,
	isPremium: boolean,
	level: number,
	playtime: number,
	player: Player?
): RowRecord
	local slot = rowTemplate:Clone()
	slot.Name = "Row_" .. key
	slot.Visible = true
	slot.LayoutOrder = order

	local rowCanvas = slot:WaitForChild("RowCanvas") :: CanvasGroup
	local rowBtn = rowCanvas:WaitForChild("RowButton") :: ImageButton
	rowBtn.ClipsDescendants = true

	local content = rowBtn:WaitForChild("Content") :: Frame
	local nameSection = content:WaitForChild("NameSection") :: Frame
	nameSection.ClipsDescendants = false

	local staticGroup = nameSection:FindFirstChild("NameGroup")
	if staticGroup and staticGroup:IsA("GuiObject") then
		staticGroup.Visible = false
	end

	local badge = nameSection:WaitForChild("BadgeIcon") :: ImageLabel
	local showBadge = Config.ShowPremiumBadge and isPremium
	badge.Visible = showBadge
	badge.Image = if showBadge then Config.PremiumIcon else ""

	local levelLabel = content:WaitForChild("LevelLabel") :: TextLabel
	local ptGroup = content:WaitForChild("PlaytimeGroup") :: Frame
	local ptShadow = ptGroup:WaitForChild("ShadowLabel") :: TextLabel
	local ptMain = ptGroup:WaitForChild("MainLabel") :: TextLabel

	levelLabel.Text = tostring(level)
	local formatted = formatPlaytime(playtime)
	ptShadow.Text = formatted
	ptMain.Text = formatted

	local wave = WaveText.new(nameSection, displayName, theme, {
		BaseTextSize = 15,
		MinTextSize = 9,
		MaxWidthRatio = if showBadge then 0.80 else 0.94,
		ShadowOffsetY = 1.6,
		StrokeThickness = 1.7,
		LayoutOrder = 1,
		AnimStyle = animStyle,
	})
	local sparkles = SparkleEmitter.new(wave.Container, sparkleAssets, theme, Config.Animation.SparklesPerRow)

	slot.Parent = scrollFrame
	if isOpen then
		Animator.RowEnter(slot, initialIndex)
		initialIndex += 1
	end

	local record: RowRecord = {
		Key = key,
		Player = player,
		Row = slot,
		Button = rowBtn,
		Wave = wave,
		Sparkles = sparkles,
		LevelLabel = levelLabel,
		PlaytimeShadow = ptShadow,
		PlaytimeMain = ptMain,
		Connections = {},
	}
	rows[key] = record
	return record
end

local function refreshStats(record: RowRecord)
	local player = record.Player
	if not player then
		return
	end
	record.LevelLabel.Text = tostring(readLevel(player))
	local text = formatPlaytime(readPlaytime(player))
	record.PlaytimeShadow.Text = text
	record.PlaytimeMain.Text = text
end

local function addPlayer(player: Player)
	local key = tostring(player.UserId)
	if rows[key] then
		return
	end

	local record = buildRow(
		key,
		if player == localPlayer then 0 else player.UserId,
		player.DisplayName,
		readTheme(player),
		readAnim(player),
		player.MembershipType == Enum.MembershipType.Premium,
		readLevel(player),
		readPlaytime(player),
		player
	)
	local conns = record.Connections

	table.insert(conns, record.Button.Activated:Connect(function()
		openPopup({
			Key = key,
			Player = player,
			Row = record.Row,
			DisplayName = player.DisplayName,
			Username = player.Name,
			Theme = readTheme(player),
			AnimStyle = readAnim(player),
		})
	end))

	table.insert(conns, player:GetAttributeChangedSignal(ATTR_THEME):Connect(function()
		local updated = readTheme(player)
		record.Wave:SetTheme(updated)
		record.Sparkles:SetTheme(updated)
		if selected and selected.Key == key and popupWave and popupSparkles then
			selected.Theme = updated
			popupWave:SetTheme(updated)
			popupSparkles:SetTheme(updated)
		end
	end))

	table.insert(conns, player:GetAttributeChangedSignal(ATTR_ANIM):Connect(function()
		local updated = readAnim(player)
		record.Wave:SetAnimStyle(updated)
		if selected and selected.Key == key and popupWave then
			selected.AnimStyle = updated
			popupWave:SetAnimStyle(updated)
		end
	end))

	table.insert(conns, player:GetAttributeChangedSignal(LEVEL_STAT):Connect(function()
		refreshStats(record)
	end))

	table.insert(conns, player:GetAttributeChangedSignal(ATTR_PLAYTIME):Connect(function()
		refreshStats(record)
	end))

	local function watchLeaderstats(ls: Instance)
		local function hookStat(stat: Instance)
			if stat.Name == LEVEL_STAT and (stat:IsA("IntValue") or stat:IsA("NumberValue")) then
				table.insert(conns, stat.Changed:Connect(function()
					refreshStats(record)
				end))
				refreshStats(record)
			end
		end
		local existing = ls:FindFirstChild(LEVEL_STAT)
		if existing then
			hookStat(existing)
		end
		table.insert(conns, ls.ChildAdded:Connect(hookStat))
	end

	local existingLs = player:FindFirstChild("leaderstats")
	if existingLs then
		watchLeaderstats(existingLs)
	end
	table.insert(conns, player.ChildAdded:Connect(function(child)
		if child.Name == "leaderstats" then
			watchLeaderstats(child)
		end
	end))
end

local function removeRow(key: string)
	local record = rows[key]
	if not record then
		return
	end
	rows[key] = nil

	if selected and selected.Key == key then
		closePopup(true)
	end
	for _, conn in ipairs(record.Connections) do
		conn:Disconnect()
	end
	record.Sparkles:Destroy()
	record.Wave:Destroy()
	record.Row:Destroy()
end

function Controller.IsOpen(): boolean
	return isOpen
end

function Controller.SetOpen(open: boolean)
	if not started or isOpen == open then
		return
	end
	isOpen = open
	Animator.ToggleButton(toggleButton, isOpen)
	if isOpen then
		Animator.OpenList(mainPanel, headerCanvas, scrollFrame)
	else
		closePopup(false)
		Animator.CloseList(mainPanel, headerCanvas, scrollFrame)
	end
end

function Controller.Toggle()
	Controller.SetOpen(not isOpen)
end

function Controller.Start()
	if started then
		return
	end
	started = true

	if Config.DisableCorePlayerList then
		task.spawn(function()
			for _ = 1, 10 do
				if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false) then
					break
				end
				task.wait(0.5)
			end
		end)
	end

	local gui = localPlayer:WaitForChild("PlayerGui"):WaitForChild("PlayerList") :: ScreenGui
	local topRight = gui:WaitForChild("TopRightContainer") :: Frame
	toggleButton = topRight:WaitForChild("ToggleButton") :: ImageButton
	mainPanel = topRight:WaitForChild("MainPanel") :: Frame
	headerCanvas = mainPanel:WaitForChild("HeaderCanvas") :: CanvasGroup
	scrollFrame = mainPanel:WaitForChild("PlayerListScroll") :: ScrollingFrame
	actionPopup = mainPanel:WaitForChild("PlayerActionPopup") :: CanvasGroup

	local popupContent = actionPopup:WaitForChild("PopupContent") :: Frame
	local popupHeader = popupContent:WaitForChild("HeaderSection") :: Frame
	popupAvatar = popupHeader:WaitForChild("AvatarFrame"):WaitForChild("AvatarImage") :: ImageLabel
	local info = popupHeader:WaitForChild("PlayerInfo") :: Frame
	popupNameHolder = info:WaitForChild("DisplayNameGroup") :: Frame
	popupUsername = info:WaitForChild("UsernameLabel") :: TextLabel

	local actions = popupContent:WaitForChild("ActionButtons") :: Frame
	addFriendBtn = actions:WaitForChild("AddFriendButton") :: ImageButton
	addFriendLabel = addFriendBtn:WaitForChild("Label") :: TextLabel
	tradeBtn = actions:WaitForChild("TradeButton") :: ImageButton
	examineBtn = actions:WaitForChild("ExamineAvatarButton") :: ImageButton
	blockBtn = actions:WaitForChild("BlockButton") :: ImageButton

	addFriendBtn.Visible = Config.PopupButtons.AddFriend
	tradeBtn.Visible = Config.PopupButtons.Trade
	examineBtn.Visible = Config.PopupButtons.ExamineAvatar
	blockBtn.Visible = Config.PopupButtons.Block

	Animator.BindPressFeedback(addFriendBtn, globalConns)
	Animator.BindPressFeedback(tradeBtn, globalConns)
	Animator.BindPressFeedback(examineBtn, globalConns)
	Animator.BindPressFeedback(blockBtn, globalConns)

	local templates = gui:WaitForChild("Templates") :: Folder
	rowTemplate = templates:WaitForChild("PlayerRowTemplate") :: Frame
	sparkleAssets = templates:WaitForChild("SparkleAssets") :: Folder

	local remotesFolder = Root:FindFirstChild("Remotes")
	tradeRemote = if remotesFolder then (remotesFolder:FindFirstChild("TradeRequest") :: RemoteEvent?) else nil

	for _, child in ipairs(scrollFrame:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	actionPopup.Visible = false
	mainPanel.Visible = isOpen

	table.insert(globalConns, scrollFrame:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		local cur = selected
		if not cur or not actionPopup.Visible or not cur.Row.Parent then
			return
		end
		local top = scrollFrame.AbsolutePosition.Y
		local bottom = top + scrollFrame.AbsoluteWindowSize.Y
		local midY = cur.Row.AbsolutePosition.Y + cur.Row.AbsoluteSize.Y * 0.5
		if midY < top or midY > bottom then
			closePopup(false)
			return
		end
		Animator.TrackPopupY(actionPopup, Animator.ComputePopupY(mainPanel, actionPopup, cur.Row))
	end))

	table.insert(globalConns, UserInputService.InputBegan:Connect(function(input: InputObject)
		if not actionPopup.Visible then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local pos = Vector2.new(input.Position.X, input.Position.Y)
		if not containsPoint(mainPanel, pos) and not containsPoint(actionPopup, pos) and not containsPoint(toggleButton, pos) then
			closePopup(false)
		end
	end))

	table.insert(globalConns, toggleButton.Activated:Connect(Controller.Toggle))

	table.insert(globalConns, addFriendBtn.Activated:Connect(function()
		local target = selected and selected.Player
		if target and target ~= localPlayer then
			pcall(StarterGui.SetCore, StarterGui, "PromptSendFriendRequest", target)
		end
	end))

	table.insert(globalConns, tradeBtn.Activated:Connect(function()
		local target = selected and selected.Player
		if target and target ~= localPlayer and tradeRemote then
			tradeRemote:FireServer(target)
		end
	end))

	table.insert(globalConns, examineBtn.Activated:Connect(function()
		local target = selected and selected.Player
		if target then
			pcall(GuiService.InspectPlayerFromUserId, GuiService, target.UserId)
		end
	end))

	table.insert(globalConns, blockBtn.Activated:Connect(function()
		local target = selected and selected.Player
		if target and target ~= localPlayer then
			pcall(StarterGui.SetCore, StarterGui, "PromptBlockPlayer", target)
		end
	end))

	table.insert(globalConns, Players.PlayerAdded:Connect(addPlayer))
	table.insert(globalConns, Players.PlayerRemoving:Connect(function(player)
		removeRow(tostring(player.UserId))
	end))

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(addPlayer, player)
	end

	local dummies = Config.PreviewDummies
	if dummies.Enabled and (not dummies.StudioOnly or RunService:IsStudio()) then
		for i, item in ipairs(dummies.List) do
			local theme = Themes.Get(item.Theme)
			local anim = item.Anim :: AnimStyle
			local record = buildRow(item.Id, 10000 + i, item.DisplayName, theme, anim, false, item.Level, item.Playtime, nil)
			table.insert(record.Connections, record.Button.Activated:Connect(function()
				openPopup({
					Key = item.Id,
					Player = nil,
					Row = record.Row,
					DisplayName = item.DisplayName,
					Username = item.Username,
					Theme = theme,
					AnimStyle = anim,
				})
			end))
		end
	end
end

return Controller
