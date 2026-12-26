--// Services \\--

local TweenService = game:GetService("TweenService")

--// Variables \\--

local SCRAMBLE_HOLD = 0.3
local LOCK_GAP = 0.15
local SCRAMBLE_SPEED = 0.04
local SPARKLE_GAP = 0.45
local SPARKLE_TIME = 0.55
local SHINE_TIME = 1.3
local SHINE_PAUSE = 0.8
local SPARKLE_SYMBOL = "★"

local CardEffects = {}
local random = Random.new()

--// Scramble \\--

function CardEffects.Scramble(card)
	local label = card:FindFirstChild("Count")
	local digits = tostring(card:GetAttribute("RewardAmount"))
	local scrambleId = (label:GetAttribute("ScrambleId") or 0) + 1

	label:SetAttribute("ScrambleId", scrambleId)

	task.spawn(function()
		local startTime = os.clock()
		local locked = 0

		while locked < #digits and label:GetAttribute("ScrambleId") == scrambleId do
			local elapsed = os.clock() - startTime - SCRAMBLE_HOLD
			locked = math.clamp(math.floor(elapsed / LOCK_GAP), 0, #digits)

			local text = "+" .. string.sub(digits, 1, locked)

			for i = locked + 1, #digits do
				text ..= tostring(random:NextInteger(0, 9))
			end

			label.Text = text
			task.wait(SCRAMBLE_SPEED)
		end
	end)
end

--// Sparkles \\--

local function popSparkle(icon)
	local angle = random:NextNumber(0, math.pi * 2)
	local radius = random:NextNumber(0.35, 0.5)
	local size = random:NextNumber(0.35, 0.55)

	local sparkle = Instance.new("TextLabel")
	sparkle.Name = "Sparkle"
	sparkle.AnchorPoint = Vector2.new(0.5, 0.5)
	sparkle.BackgroundTransparency = 1
	sparkle.Text = SPARKLE_SYMBOL
	sparkle.TextColor3 = Color3.new(1, 1, 1)
	sparkle.TextScaled = true
	sparkle.Position = UDim2.fromScale(0.5 + math.cos(angle) * radius, 0.5 + math.sin(angle) * radius)
	sparkle.Size = UDim2.fromScale(0, 0)
	sparkle.ZIndex = icon.ZIndex + 1

	sparkle.Parent = icon

	local pop = TweenService:Create(
		sparkle,
		TweenInfo.new(SPARKLE_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, true),
		{ Size = UDim2.fromScale(size, size), Rotation = 72 }
	)

	pop:Play()

	task.delay(SPARKLE_TIME * 2, function()
		sparkle:Destroy()
	end)
end

local function startSparkles(card, icon)
	task.spawn(function()
		while card:IsDescendantOf(game) do
			popSparkle(icon)
			task.wait(SPARKLE_GAP)
		end
	end)
end

--// Shine \\--

local function startShine(card)
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BorderSizePixel = 0
	shine.Size = UDim2.fromScale(1, 1)
	shine.ZIndex = 20

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = shine

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 20
	gradient.Offset = Vector2.new(-1, 0)
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.38, 1),
		NumberSequenceKeypoint.new(0.5, 0.15),
		NumberSequenceKeypoint.new(0.62, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = shine

	shine.Parent = card

	local sweep = TweenService:Create(
		gradient,
		TweenInfo.new(SHINE_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, SHINE_PAUSE),
		{ Offset = Vector2.new(1, 0) }
	)

	sweep:Play()

	card.Destroying:Once(function()
		sweep:Cancel()
	end)
end

--// Setup \\--

function CardEffects.Play(card)
	CardEffects.Scramble(card)
	startSparkles(card, card:FindFirstChild("Icon"))
	startShine(card)
end

return CardEffects
