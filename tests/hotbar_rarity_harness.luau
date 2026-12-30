local source = {Color = "mythic colors", Transparency = "alpha", Offset = "offset", Rotation = 23}
function source:IsA(class) return class == "UIGradient" end
local library = {FindFirstChild = function(_, name) return name == "Mythic" and source or nil end}
local assets = {FindFirstChild = function(_, name) return name == "UIGradient" and library end}
local function target(class)
	local gradient = {Name = "Common", Color = "white"}
	local value = {gradient = gradient}
	function value:FindFirstChildOfClass(name) assert(name == "UIGradient"); return self.gradient end
	function value:IsA(name) return name == class end
	return value, gradient
end
local card
local unit = {Name = "Sukuna", Level = 1, Rarity = "Mythic"}
local stroke, strokeGradient = target("UIStroke")
local glow, glowGradient = target("ImageLabel")
local trait = {Visible = true, IsA = function(_, class) return class == "GuiObject" end}
card = {Visible = false, FindFirstChildOfClass = function(_, name) assert(name == "UIStroke"); return stroke end,
	FindFirstChild = function(_, name) if name == "Glow" then return glow elseif name == "TraitIcon" then return trait end end,
	IsA = function(_, class) return class == "GuiObject" end}
local slot = {FindFirstChild = function(_, name) return name == "Unit" and card end}
local main = {FindFirstChild = function(_, name) return name == "Loadout1" and slot or nil end}
local env = setmetatable({assets = assets, main = main, units = {unit}, Color3 = {new = function() return "white" end},
	previewInViewport = function() end, warn = function(msg) error(msg) end}, {__index = getfenv()})
local run = assert(loadstring(SOURCE .. "\nreturn renderHotbar, rarityGradients")); setfenv(run, env)
local render, animated = run(); render()
assert(card.Visible and not trait.Visible)
for _, gradient in ipairs({strokeGradient, glowGradient}) do
	assert(gradient.Name == "Mythic" and gradient.Color == "mythic colors" and gradient.Transparency == "alpha")
	assert(gradient.Offset == "offset" and gradient.Rotation == 23 and gradient.Enabled and animated[gradient])
end
assert(stroke.Color == "white" and glow.ImageColor3 == "white")
