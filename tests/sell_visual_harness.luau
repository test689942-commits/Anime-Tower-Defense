-- Exercises the actual SellVisual module against prepared UI mocks, without Roblox.
local methods = {}
function methods:IsA(class) return self.ClassName == class or (class == "GuiObject" and (self.ClassName == "Frame" or self.ClassName == "TextLabel")) end
function methods:GetChildren() return self.children end
function methods:FindFirstChild(name) for _, child in ipairs(self.children) do if child.Name == name then return child end end end
function methods:FindFirstChildOfClass(class) for _, child in ipairs(self.children) do if child:IsA(class) then return child end end end
function methods:GetFullName() return self.Name end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:SetAttribute(name,value) self.attributes[name]=value end
local function object(class, name, parent)
    local item = setmetatable({ClassName = class, Name = name, children = {}, attributes = {}, Parent = parent}, {__index = methods})
    if parent then table.insert(parent.children, item) end
    return item
end
local card = object("Frame", "InventoryUnit1")
local overlay = object("Frame", "SellOverlay", card); overlay.Visible = false
local icon = object("TextLabel", "SelectedIcon", overlay)
local scale = object("UIScale", "SellIconScale", icon); scale.Scale = 1
local function target(class, name)
    local parent = object(class, name, card)
    local original = object("UIGradient", "Original", parent)
    original.Enabled = true
    original.Color = {Keypoints = {{Time = 0, Value = "white"}, {Time = 1, Value = "black"}}}
    original.Transparency = "transparency"; original.Offset = "offset"; original.Rotation = 90
    local spare = object("UIGradient", "Spare", parent); spare.Enabled = false
    return original, spare

end
local original, spare = target("UIStroke", "UIStroke")
local glowOriginal, glowSpare = target("ImageLabel", "Glow")
local service = {Create = function(_, obj, _, goal)
    return {Play = function() obj.Scale = goal.Scale end, Cancel = function() end}
end}
local sell = {Color="sell color", Transparency="sell transparency", Offset="sell offset", Rotation=25, IsA=function(_,name) return name=="UIGradient" end}
local library = {FindFirstChild=function(_,name) if name=="Sell" then return sell end end}
local assets = {FindFirstChild=function(_,name) if name=="UIGradient" then return library end end}
local replicated = {FindFirstChild=function(_,name) if name=="Assets" then return assets end end}
local tick, disconnected, connections = nil, 0, 0
local runService = {RenderStepped={Connect=function(_,fn) connections+=1; tick=fn; return {Disconnect=function() disconnected+=1; tick=nil end} end}}
local env = setmetatable({
    game = {GetService = function(_, name) if name == "TweenService" then return service elseif name=="RunService" then return runService else assert(name=="ReplicatedStorage"); return replicated end end},
    Color3 = {fromRGB = function(r, g, b) return {r, g, b} end},
    ColorSequenceKeypoint = {new = function(time, value) return {Time=time, Value=value} end},
    ColorSequence = {new = function(points) return {Keypoints=points} end},
    TweenInfo = {new = function() return {} end},
    Enum = {EasingStyle={Back=1}, EasingDirection={Out=1}},
    warn = function() end,
}, {__index = getfenv()})
local chunk = assert(loadstring(SELL_VISUAL_SOURCE)); setfenv(chunk, env)
local visual = chunk()
local styled = {}
local state = visual.Apply(styled, card, true)
assert(state and overlay.Visible and original.Enabled and glowOriginal.Enabled and not spare.Enabled and not glowSpare.Enabled)
assert(original.Color == "sell color" and glowOriginal.Color == "sell color" and original.Transparency == "sell transparency")
assert(original:GetAttribute("LobbySellAnimated") and glowOriginal:GetAttribute("LobbySellAnimated") and connections==1)
tick(0.1); assert(original.Rotation==28.5 and glowOriginal.Rotation==28.5 and spare.Rotation==nil)
overlay.Visible=false; tick(0.1); assert(original.Rotation==28.5); overlay.Visible=true
assert(scale.Scale == 1 and state.iconTween)
assert(visual.Apply(styled, card, false) == state)
visual.Clear(styled, card)
assert(not overlay.Visible and original.Enabled and glowOriginal.Enabled and not spare.Enabled and not glowSpare.Enabled)
assert(original.Transparency == "transparency" and original.Offset == "offset" and original.Rotation == 90 and original.Color.Keypoints[1].Value=="white")
assert(styled[card] == nil and disconnected==1 and tick==nil and not original:GetAttribute("LobbySellAnimated"))
local missing = object("Frame", "MissingOverlay")
assert(visual.Apply(styled, missing, false) == nil and styled[missing] == nil)
print("Sell visuals use prepared elements, restore gradients and handle missing UI")
