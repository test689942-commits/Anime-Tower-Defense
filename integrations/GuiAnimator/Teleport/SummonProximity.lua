--// Setup \\--

local Players = game:GetService("Players")
local SummonProximity = {}

function SummonProximity.Start(frames, navigation, pointName)
	pointName = pointName or "Summon"

	local player = Players.LocalPlayer
	local inside = false
	local previousCharacter
	task.spawn(function()
		while frames.Parent do
			local character = player.Character
			if character ~= previousCharacter then
				previousCharacter = character
				inside = false
			end

			local folder = workspace:FindFirstChild("LobbyTeleportPoints")
			local point = folder and folder:FindFirstChild(pointName)
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if
				point
				and point:IsA("BasePart")
				and root
				and root:IsA("BasePart")
				and humanoid
				and humanoid.Health > 0
			then
				local position = point.CFrame:PointToObjectSpace(root.Position)
				local distance = Vector2.new(position.X, position.Z).Magnitude
				local radius = math.max(8, math.max(point.Size.X, point.Size.Z) / 2 + 3)
				local height = math.max(10, point.Size.Y / 2 + 6)
				if not inside and distance <= radius and math.abs(position.Y) <= height then
					inside = true
					navigation.Show(pointName)
				elseif inside and (distance > radius + 3 or math.abs(position.Y) > height + 3) then
					inside = false
				end
			else
				inside = false
			end

			task.wait(0.2)
		end
	end)
end

return SummonProximity
