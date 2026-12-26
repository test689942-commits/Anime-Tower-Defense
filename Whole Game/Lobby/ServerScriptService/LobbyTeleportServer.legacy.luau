--// Setup \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local remote = ReplicatedStorage:FindFirstChild("LobbyTeleportRequest")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "LobbyTeleportRequest"
	remote.Parent = ReplicatedStorage
end

assert(remote:IsA("RemoteEvent"), "LobbyTeleportRequest must be a RemoteEvent")
local allowed = { Play = true, Summon = true, Traits = true }
local lastRequest = {}
Players.PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
end)
remote.OnServerEvent:Connect(function(player, destination, id)
	if
		type(id) ~= "string"
		or #id > 80
		or type(destination) ~= "string"
		or not allowed[destination]
	then
		return
	end

	local function reply(ok, reason)
		remote:FireClient(player, id, ok, reason)
	end

	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 2 then
		reply(false, "Cooldown")
		return
	end
	lastRequest[player] = now
	local points = Workspace:FindFirstChild("LobbyTeleportPoints")
	local point = points and points:FindFirstChild(destination)
	if not point or not point:IsA("BasePart") then
		reply(false, "PointUnavailable")
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or not root then
		reply(false, "CharacterUnavailable")
		return
	end

	local ok = pcall(function()
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		character:PivotTo(
			point.CFrame
				* CFrame.new(0, point.Size.Y / 2 + humanoid.HipHeight + root.Size.Y / 2 + 0.25, 0)
		)
	end)
	if ok then
		reply(true, nil)
	else
		reply(false, "MoveFailed")
	end
end)
