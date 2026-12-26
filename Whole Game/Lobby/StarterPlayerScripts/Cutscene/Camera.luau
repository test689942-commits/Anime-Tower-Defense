--// Services \\--

local TweenService = game:GetService("TweenService")

--// Variables \\--

local cameraShot = nil
local cameraShotTime = 0

--// Functions \\--

local Camera = {}

function Camera.smooth(alpha)
	return TweenService:GetValue(
		math.clamp(alpha, 0, 1),
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut
	)
end

function Camera.update(deltaTime)
	cameraShotTime += deltaTime
	workspace.CurrentCamera.CFrame = cameraShot(cameraShotTime, deltaTime)
end

function Camera.setShot(newShot)
	cameraShot = newShot
	cameraShotTime = 0
end

return Camera
