--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")

--// Variables \\--

local gradientFolder = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("UIGradient")

local CurrencyGradients = {}

--// Functions \\--

local function replaceGradient(target, source)
	local gradient = source:Clone()
	local oldGradient = target:FindFirstChildOfClass("UIGradient")

	if oldGradient then
		gradient.Transparency = oldGradient.Transparency
		oldGradient:Destroy()
	end

	gradient.Parent = target

	return gradient
end

local function colorBorder(stroke, mainColor)
	local border = replaceGradient(stroke, Instance.new("UIGradient"))

	border.Color = ColorSequence.new(mainColor)
end

local function tintBackground(card, mainColor)
	local background = replaceGradient(card, Instance.new("UIGradient"))

	background.Color = ColorSequence.new(
		Color3.new():Lerp(mainColor, 0.45),
		Color3.new():Lerp(mainColor, 0.12)
	)
end

function CurrencyGradients.Apply(card, currencyName)
	local source = gradientFolder:FindFirstChild(currencyName)

	if not source then
		warn("Missing UIGradient for " .. currencyName)
		return
	end

	local mainColor = source.Color.Keypoints[#source.Color.Keypoints].Value

	replaceGradient(card:FindFirstChild("ItemName"), source)
	replaceGradient(card:FindFirstChild("Count"), source)
	colorBorder(card:FindFirstChildOfClass("UIStroke"), mainColor)
	tintBackground(card, mainColor)
end

return CurrencyGradients
