local function signal()
	return { Connect = function() end }
end
local clock = 0
local os = { clock = function() clock += 1; return clock end }
local workspace = { GetServerTimeNow = function() return 100 end }
local guid = 0
local HttpService = { GenerateGUID = function() guid += 1; return "guid" .. guid end }
local random = { NextNumber = function(_, lower) return lower or 0 end }
local Random = { new = function() return random end }
local task = { spawn = function(f, ...) f(...) end }
local objectMethods = {}
function objectMethods:IsA(kind) return self.ClassName == kind end
function objectMethods:FindFirstChild(name) return self.children[name] end
function objectMethods:SetAttribute(key, value) self.attributes[key] = value end
function objectMethods:GetAttribute(key) return self.attributes[key] end
function objectMethods:ClearAllChildren() table.clear(self.children) end
local objectMeta = {
	__index = objectMethods,
	__newindex = function(self, key, value)
		rawset(self, key, value)
		if key == "Parent" and value and self.Name then value.children[self.Name] = self end
	end,
}
local Instance = { new = function(kind)
	return setmetatable({ ClassName = kind, children = {}, attributes = {} }, objectMeta)
end }
local player = Instance.new("Player")
player.Name = "Test"
local Players = { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return { player } end }
local remote = {}
local adminHandler
local LobbyAdmin = { Configure = function(callback) adminHandler = callback end }
local testSession = true
local lobbyProfile = nil
