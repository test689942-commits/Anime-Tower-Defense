--// Setup \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local LoadingScreen = require(script.Parent:WaitForChild("LoadingScreen"))
local TeleportController = {}

function TeleportController.Start(frames, navigation)
	local container = frames:WaitForChild("Teleport"):WaitForChild("Frame")
	local remote = ReplicatedStorage:WaitForChild("LobbyTeleportRequest", 15)
	if not remote or not remote:IsA("RemoteEvent") then
		warn("Lobby teleport remote unavailable")
		return
	end

	local busy = false
	local pending = {}
	remote.OnClientEvent:Connect(function(id, success, reason)
		if type(id) == "string" and pending[id] then
			pending[id].done = true
			pending[id].success = success == true
			pending[id].reason = reason
		end
	end)
	for _, name in ipairs({ "Play", "Summon", "Traits" }) do
		local button = container:FindFirstChild(name)
		if button and button:IsA("GuiButton") then
			button.Activated:Connect(function()
				if busy then
					return
				end
				busy = true
				local id = HttpService:GenerateGUID(false)
				local request = { done = false }
				pending[id] = request
				local ok, finish = pcall(LoadingScreen.Show, name)
				if not ok then
					pending[id] = nil
					busy = false
					warn("Cannot show loading screen: " .. tostring(finish))
					return
				end

				local started = os.clock()
				task.wait(0.2)
				remote:FireServer(name, id)
				while not request.done and os.clock() - started < 10 do
					task.wait(0.05)
				end

				local remaining = 2.5 - (os.clock() - started)
				if remaining > 0 then
					task.wait(remaining)
				end

				finish()
				pending[id] = nil
				if request.done and request.success and (name == "Summon" or name == "Traits") then
					navigation.Show(name)
				elseif not request.done or not request.success then
					warn("Lobby teleport failed: " .. tostring(request.reason or "Timed out"))
				end
				busy = false
			end)
		else
			warn("Missing teleport button: " .. name)
		end
	end
end

return TeleportController
