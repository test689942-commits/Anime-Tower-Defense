--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RangeVisuals = {}

--// Range Effect \\--

local function setSize(attachment, range)
	local circle = attachment:FindFirstChild("Circle")
	local outline = attachment:FindFirstChild("Thin Dotted Outline")
	if not circle or not circle:IsA("ParticleEmitter") or not outline or not outline:IsA("ParticleEmitter") then
		warn("Range VFX is missing its circle or outline emitter")
		return false
	end
	circle.Size = NumberSequence.new(range + 1)
	outline.Size = NumberSequence.new(range + 0.1)
	circle.Enabled = true
	outline.Enabled = true
	return true
end

function RangeVisuals.new()
	local assets = ReplicatedStorage:WaitForChild("Assets")
	local template = assets:WaitForChild("VFX"):WaitForChild("AoeAssets"):WaitForChild("Range")
	local visual
	local controller = {}

	function controller.Hide()
		if visual then
			visual:Destroy()
			visual = nil
		end
	end

	function controller.Show(current, maximum)
		controller.Hide()
		if type(current) ~= "number" or current ~= current or current <= 0 then
			return
		end
		local part = template:Clone()
		if not part or not part:IsA("BasePart") then
			if part then part:Destroy() end
			warn("Range VFX must be an archivable BasePart")
			return
		end
		local currentAttachment = part:FindFirstChild("Range")
		local maxAttachment = part:FindFirstChild("Max Range")
		if not currentAttachment or not currentAttachment:IsA("Attachment")
			or not maxAttachment or not maxAttachment:IsA("Attachment")
		then
			part:Destroy()
			warn("Range VFX is missing its Range or Max Range attachment")
			return
		end
		local maxRange = type(maximum) == "number" and maximum == maximum and maximum > 0 and maximum or current
		if not setSize(currentAttachment, current) or not setSize(maxAttachment, maxRange) then
			part:Destroy()
			return
		end
		if maxRange - current <= 0.5 then
			maxAttachment:Destroy()
		end

		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		visual = part
	end

	function controller.Update(position)
		if not visual then
			return
		end
		if typeof(position) ~= "Vector3" or not Workspace.CurrentCamera then
			visual.Parent = nil
			return
		end
		visual.CFrame = CFrame.new(position + Vector3.yAxis * 0.05)
		if visual.Parent ~= Workspace.CurrentCamera then
			visual.Parent = Workspace.CurrentCamera
		end
	end

	return controller
end

return RangeVisuals
