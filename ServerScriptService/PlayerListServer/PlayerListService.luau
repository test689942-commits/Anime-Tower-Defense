local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local System = ReplicatedStorage:WaitForChild("PlayerListSystem")
local Config = require(System:WaitForChild("Config"))
local Themes = require(System:WaitForChild("Themes"))

type TradeCallback = (sender: Player, target: Player) -> ()

local ATTR_THEME = Config.Attributes.Theme
local ATTR_ANIM = Config.Attributes.Anim
local ATTR_PLAYTIME = Config.Attributes.Playtime
local LEVEL_STAT = Config.LevelStatName

local PlayerListService = {}

local started = false
local joinIndex = 0
local playtimeTasks: { [Player]: thread } = {}
local lastTradeAt: { [Player]: number } = {}
local tradeHandlers: { TradeCallback } = {}

function PlayerListService.SetTheme(player: Player, themeName: string)
	player:SetAttribute(ATTR_THEME, Themes.Get(themeName).Name)
end

function PlayerListService.SetAnim(player: Player, animStyle: Themes.AnimStyle)
	player:SetAttribute(ATTR_ANIM, animStyle)
end

function PlayerListService.OnTradeRequest(callback: TradeCallback): () -> ()
	table.insert(tradeHandlers, callback)
	return function()
		local idx = table.find(tradeHandlers, callback)
		if idx then
			table.remove(tradeHandlers, idx)
		end
	end
end

local function onPlayerAdded(player: Player)
	joinIndex += 1

	local themeOverride = Config.UserThemes[player.UserId]
	if themeOverride then
		PlayerListService.SetTheme(player, themeOverride)
	elseif Config.RotateThemesOnJoin then
		player:SetAttribute(ATTR_THEME, Themes.ByIndex(joinIndex).Name)
	else
		PlayerListService.SetTheme(player, Config.DefaultTheme)
	end

	local animOverride = Config.UserAnimations[player.UserId]
	if animOverride then
		player:SetAttribute(ATTR_ANIM, animOverride)
	end

	if player:GetAttribute(LEVEL_STAT) == nil then
		player:SetAttribute(LEVEL_STAT, Config.DefaultLevel)
	end
	if player:GetAttribute(ATTR_PLAYTIME) == nil then
		player:SetAttribute(ATTR_PLAYTIME, 0)
	end

	local interval = Config.PlaytimeSyncInterval
	playtimeTasks[player] = task.spawn(function()
		while player.Parent == Players do
			task.wait(interval)
			if player.Parent ~= Players then
				break
			end
			local cur = player:GetAttribute(ATTR_PLAYTIME)
			player:SetAttribute(ATTR_PLAYTIME, (if typeof(cur) == "number" then cur else 0) + interval)
		end
	end)
end

local function onPlayerRemoving(player: Player)
	local thread = playtimeTasks[player]
	if thread then
		task.cancel(thread)
		playtimeTasks[player] = nil
	end
	lastTradeAt[player] = nil
end

function PlayerListService.Start()
	if started then
		return
	end
	started = true

	local remotes = System:FindFirstChild("Remotes")
	local tradeRemote = if remotes then remotes:FindFirstChild("TradeRequest") else nil
	if tradeRemote and tradeRemote:IsA("RemoteEvent") then
		tradeRemote.OnServerEvent:Connect(function(sender: Player, target: unknown)
			if typeof(target) ~= "Instance" or not target:IsA("Player") then
				return
			end
			if target == sender or target.Parent ~= Players then
				return
			end

			local now = os.clock()
			if lastTradeAt[sender] and (now - lastTradeAt[sender]) < Config.TradeCooldown then
				return
			end
			lastTradeAt[sender] = now

			for _, handler in ipairs(tradeHandlers) do
				task.spawn(handler, sender, target)
			end
		end)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end
end

return PlayerListService
