--// Setup \\--

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Tips = require(script.Parent:WaitForChild("Tips"))
local LoadingScreen = {}
local tipIndex = 0

function LoadingScreen.Show(_destination)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen = playerGui:WaitForChild("loading screen", 8)
	assert(screen and screen:IsA("ScreenGui"), 'Missing ScreenGui "loading screen"')
	local frame = screen:FindFirstChild("Frame")
	assert(frame and frame:IsA("Frame"), "Loading screen Frame not found")
	local bar = frame:FindFirstChild("loadingbar")
	local tips = frame:FindFirstChild("Tips")
	local mouse = frame:FindFirstChild("MouseIcon")
	local backgrounds = frame:FindFirstChild("BackGrounds")
	local imagesFolder = frame:FindFirstChild("ImageBackgrounds")
	assert(
		bar
			and bar:IsA("GuiObject")
			and tips
			and tips:IsA("TextLabel")
			and mouse
			and mouse:IsA("GuiObject")
			and backgrounds
			and imagesFolder,
		"Loading screen is missing required children"
	)
	local track = bar:FindFirstChild("BackBar")
	local front = bar:FindFirstChild("FrontBar")
	local fill = bar:FindFirstChild("loadingBar")
	assert(
		track
			and track:IsA("GuiObject")
			and front
			and front:IsA("GuiObject")
			and fill
			and fill:IsA("GuiObject"),
		"Loading bar is missing BackBar, FrontBar or loadingBar"
	)

	local saved, opacity = {}, {}

	local function remember(object, property)
		local properties = saved[object]
		if not properties then
			properties = {}
			saved[object] = properties
		end

		if properties[property] == nil then
			properties[property] = object[property]
		end
	end

	local function change(object, property, value)
		remember(object, property)
		object[property] = value
	end

	local function fadeProperty(object, property, target)
		remember(object, property)
		table.insert(opacity, { object = object, property = property, target = target })
	end

	remember(screen, "DisplayOrder")
	remember(screen, "IgnoreGuiInset")
	remember(screen, "ZIndexBehavior")
	change(screen, "DisplayOrder", 1000000)
	change(screen, "IgnoreGuiInset", true)
	change(screen, "ZIndexBehavior", Enum.ZIndexBehavior.Sibling)
	change(frame, "Visible", true)
	change(frame, "AnchorPoint", Vector2.new(0, 0))
	change(frame, "Position", UDim2.fromScale(0, 0))
	change(frame, "Size", UDim2.fromScale(1, 1))
	change(frame, "BackgroundColor3", Color3.fromRGB(10, 10, 18))

	remember(frame, "BackgroundTransparency")
	frame.BackgroundTransparency = 0
	change(bar, "Visible", true)
	change(tips, "Visible", true)
	change(mouse, "Visible", true)
	remember(tips, "Text")
	remember(tips, "RichText")
	remember(tips, "MaxVisibleGraphemes")
	remember(fill, "AnchorPoint")
	remember(fill, "Position")
	remember(fill, "Size")
	remember(front, "Position")
	local images = {}
	for _, image in ipairs(imagesFolder:GetChildren()) do
		if image:IsA("ImageLabel") or image:IsA("ImageButton") then
			remember(image, "Visible")
			remember(image, "ImageTransparency")
			table.insert(images, image)
		end
	end

	table.sort(images, function(first, second)
		return first.Name < second.Name
	end)
	for index, image in ipairs(images) do
		image.Visible = true
		image.ImageTransparency = index == 1 and 0 or 1
	end

	local objects = { frame }
	for _, descendant in ipairs(frame:GetDescendants()) do
		table.insert(objects, descendant)
	end

	for _, object in ipairs(objects) do
		if object:IsA("GuiObject") then
			fadeProperty(object, "BackgroundTransparency", object.BackgroundTransparency)
			if object:IsA("ImageLabel") or object:IsA("ImageButton") then
				fadeProperty(object, "ImageTransparency", object.ImageTransparency)
			end

			if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
				fadeProperty(object, "TextTransparency", object.TextTransparency)
				fadeProperty(object, "TextStrokeTransparency", object.TextStrokeTransparency)
			end
		elseif object:IsA("UIStroke") then
			fadeProperty(object, "Transparency", object.Transparency)
		elseif object:IsA("CanvasGroup") then
			fadeProperty(object, "GroupTransparency", object.GroupTransparency)
		end
	end

	for _, object in ipairs(objects) do
		if object:IsA("CanvasGroup") then
			fadeProperty(object, "GroupTransparency", object.GroupTransparency)
		end
	end
	tipIndex = tipIndex % #Tips + 1
	local tip = Tips[tipIndex]
	tips.RichText = false
	tips.Text = tip.Title .. "\n\n" .. tip.Body .. "\n\n" .. tip.Details
	tips.MaxVisibleGraphemes = 0
	local textLength = utf8.len(tips.Text) or #tips.Text
	for _, item in ipairs(opacity) do
		item.object[item.property] = 1
	end

	screen.Enabled = true
	local fadeIn = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, item in ipairs(opacity) do
		TweenService:Create(item.object, fadeIn, { [item.property] = item.target }):Play()
	end

	task.wait(0.35)
	local started, visualAlpha, trackWidth = os.clock(), 0, 0
	local finished = false
	local connection = RunService.RenderStepped:Connect(function(dt)
		if finished then
			return
		end

		local elapsed = os.clock() - started
		tips.MaxVisibleGraphemes = math.min(math.floor(elapsed / 0.025), textLength)
		visualAlpha = math.min(0.9, visualAlpha + dt * 0.4)
		local trackLeft = track.AbsolutePosition.X - bar.AbsolutePosition.X
		trackWidth = track.AbsoluteSize.X
		fill.AnchorPoint = Vector2.new(0, 0.5)
		fill.Position = UDim2.new(0, trackLeft, fill.Position.Y.Scale, fill.Position.Y.Offset)
		fill.Size = UDim2.new(0, trackWidth * visualAlpha, fill.Size.Y.Scale, fill.Size.Y.Offset)
		front.Position = UDim2.new(
			0,
			trackLeft + trackWidth * visualAlpha,
			front.Position.Y.Scale,
			front.Position.Y.Offset
		)
		if #images > 1 then
			local cycle = elapsed % (#images * 5)
			local current = math.floor(cycle / 5) + 1
			local fade = math.clamp(cycle % 5 - 4, 0, 1)
			local nextImage = current % #images + 1
			for index, image in ipairs(images) do
				image.ImageTransparency = index == current and fade
					or (index == nextImage and 1 - fade or 1)
			end
		end
	end)
	return function()
		if finished then
			return
		end
		finished = true
		connection:Disconnect()
		local complete = TweenService:Create(
			fill,
			TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				Size = UDim2.new(0, trackWidth, fill.Size.Y.Scale, fill.Size.Y.Offset),
			}
		)
		complete:Play()
		task.wait(0.2)
		local fadeOut = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		for _, item in ipairs(opacity) do
			if item.object.Parent then
				TweenService:Create(item.object, fadeOut, { [item.property] = 1 }):Play()
			end
		end

		task.wait(0.55)
		screen.Enabled = false
		for object, properties in pairs(saved) do
			for property, value in pairs(properties) do
				pcall(function()
					object[property] = value
				end)
			end
		end
	end
end

return LoadingScreen
