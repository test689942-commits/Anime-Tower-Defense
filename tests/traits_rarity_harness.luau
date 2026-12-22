local function event()
	local callback
	return { Connect = function(_, fn) callback = fn; return { Disconnect = function() end } end, Once = function() end, Fire = function(_, ...) callback(...) end }
end
local tick = event()
local function color(r, g, b) return { R = r, G = g, B = b } end
local function gradient()
	return { ClassName = "UIGradient", Name = "Gradient", Color = { Keypoints = {{Value=color(1,1,1)}} }, Transparency = "original", Offset = "original", Rotation = 10, Enabled = true, Parent = true, IsA = function(_, k) return k == "UIGradient" end }
end
local function target(grad)
	return { GetChildren = function() return {grad} end }
end
local sg, gg, ng = gradient(), gradient(), gradient()
local stroke, glow, name = target(sg), target(gg), target(ng)
stroke.Color, glow.ImageColor3, name.TextColor3 = "stroke", "glow", "text"
local scale = { Scale = 1 }
local card = { FindFirstChildOfClass = function() return stroke end, WaitForChild = function(_, n) return ({Glow=glow, Name=name, TraitsPreviewScale=scale})[n] end }
local frame = { Visible = true, Parent = true, Destroying = event() }
local env = setmetatable({
	game = { GetService = function(_, n)
		if n == "ReplicatedStorage" then return { FindFirstChild = function() end } end
		if n == "RunService" then return { RenderStepped = tick } end
		return { Create = function(_, obj, _, props) return { Play = function() obj.Scale = props.Scale end, Cancel = function() end } end }
	end },
	script = {Parent={Parent={FindFirstChild=function() end}}},
	Color3 = {new=color, fromRGB=function(r,g,b) return color(r/255,g/255,b/255) end},
	ColorSequence = {new=function(a,b) return {Keypoints={{Value=a},{Value=b}}} end},
	NumberSequence = {new=function(n) return n end}, Vector2={new=function(x,y) return {x,y} end},
	TweenInfo={new=function() end}, Enum={EasingStyle={Back=1},EasingDirection={Out=1}},
}, {__index=getfenv()})
local chunk = assert(loadstring(SOURCE)); setfenv(chunk,env)
local preview = chunk().new(frame,card)
preview.Apply("Omega")
assert(sg.Color.Keypoints[2].Value.G == 1 and ng.Color.Keypoints[2].Value.B == 1)
local rotation = sg.Rotation
tick:Fire(0.1)
assert(sg.Rotation > rotation and gg.Rotation > rotation and ng.Rotation == rotation)
frame.Visible = false; rotation = sg.Rotation; tick:Fire(0.1); assert(sg.Rotation == rotation)
preview.Apply("Mythic"); assert(ng.Color.Keypoints[1].Value.R > ng.Color.Keypoints[1].Value.G)
preview.Clear(); assert(sg.Rotation == 10 and name.TextColor3 == "text" and sg.Transparency == "original")
print("Traits rarity fallback, motion, visibility, selection and restoration passed")
