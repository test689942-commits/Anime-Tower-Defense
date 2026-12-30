local function part()
	local p = {ClassName = "Part", children = {}}
	function p:IsA(class) return class == "BasePart" end
	function p:FindFirstChild(name) return self.children[name] end
	function p:Destroy() self.destroyed = true; self.Parent = nil end
	for _, name in ipairs({"Range", "Max Range"}) do
		local a = {children = {}}
		function a:IsA(class) return class == "Attachment" end
		function a:Destroy() self.destroyed = true; p.children[name] = nil end
		function a:FindFirstChild(child) return self.children[child] end
		for _, child in ipairs({"Circle", "Thin Dotted Outline"}) do
			local emitter = {Enabled = false}
			function emitter:IsA(class) return class == "ParticleEmitter" end
			a.children[child] = emitter
		end
		p.children[name] = a
	end
	return p
end
local latest
local template = {Clone = function() latest = part(); return latest end}
local folders = {Range = template}
folders.AoeAssets = {WaitForChild = function(_, name) return folders[name] end}
folders.VFX = {WaitForChild = function(_, name) return folders[name] end}
folders.Assets = {WaitForChild = function(_, name) return folders[name] end}
local storage = {WaitForChild = function(_, name) return folders[name] end}
local workspace = {CurrentCamera = {}}
local vector = {yAxis = setmetatable({}, {__mul = function() return setmetatable({}, {__add = function() return "position" end}) end})}
local env = setmetatable({game = {GetService = function(_, name) return name == "ReplicatedStorage" and storage or workspace end},
	NumberSequence = {new = function(n) return n end}, CFrame = {new = function(pos) return pos end}, Vector3 = vector,
	typeof = function(value) return value == "point" and "Vector3" or type(value) end, warn = function(msg) error(msg) end}, {__index = getfenv()})
local run = assert(loadstring(SOURCE)); setfenv(run, env)
local controller = run().new()
controller.Show(8, 30)
assert(latest.children.Range.children.Circle.Size == 9)
assert(latest.children.Range.children["Thin Dotted Outline"].Size == 8.1)
assert(latest.children["Max Range"].children.Circle.Size == 31)
assert(latest.children["Max Range"].children["Thin Dotted Outline"].Size == 30.1)
assert(latest.children.Range.children.Circle.Enabled and latest.children["Max Range"].children.Circle.Enabled)
assert(not latest.CanCollide and not latest.CanQuery and not latest.CanTouch and latest.Anchored)
controller.Update("point"); assert(latest.Parent == workspace.CurrentCamera)
controller.Update(nil); assert(latest.Parent == nil)
controller.Update("point"); assert(latest.Parent == workspace.CurrentCamera)
local previous = latest
controller.Show(10, nil); assert(previous.destroyed)
assert(latest.children["Max Range"] == nil)
controller.Show(10, 10.5); assert(latest.children["Max Range"] == nil)
controller.Show(10, 10.51); assert(latest.children["Max Range"] ~= nil)
controller.Hide(); assert(latest.destroyed)
controller.Show(-1, 30); controller.Hide()
