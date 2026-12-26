--// Services \\--

local TweenService = game:GetService("TweenService")

--// Functions \\--

local Effects = {}

function Effects.animate(instance, duration, goal, style)
	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	TweenService:Create(instance, info, goal):Play()
end

function Effects.screenFlash(effect, strength, duration, holdDuration)
	effect.Brightness = strength

	local function fadeOut()
		if effect.Parent then
			Effects.animate(effect, duration, { Brightness = 0 })
		end
	end

	if holdDuration and holdDuration > 0 then
		task.delay(holdDuration, fadeOut)
	else
		fadeOut()
	end
end

function Effects.transition(gui, duration, color, onCovered)
	local half = (duration or 0.6) / 2
	local holdDuration = 0.1

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = color or Color3.new(0, 0, 0)
	panel.BackgroundTransparency = 1
	panel.BorderSizePixel = 0
	panel.ZIndex = 100
	panel.Parent = gui

	local info = TweenInfo.new(half, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	TweenService:Create(panel, info, { BackgroundTransparency = 0 }):Play()
	task.wait(half)

	if onCovered then
		onCovered()
	end

	task.wait(holdDuration)

	TweenService:Create(panel, info, { BackgroundTransparency = 1 }):Play()
	task.wait(half)
	panel:Destroy()
end

function Effects.skyRipple(position, color)
	local tint = Instance.new("ColorCorrectionEffect")
	tint.TintColor = Color3.new(1, 1, 1):Lerp(color, 0.6)
	tint.Brightness = 0.25
	tint.Parent = game:GetService("Lighting")

	Effects.animate(tint, 1.2, { TintColor = Color3.new(1, 1, 1), Brightness = 0 }, Enum.EasingStyle.Sine)
	game:GetService("Debris"):AddItem(tint, 1.3)
end

return Effects
