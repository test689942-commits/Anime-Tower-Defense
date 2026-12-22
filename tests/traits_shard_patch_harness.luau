local function object(class, name)
	local item={ClassName=class,Name=name,children={},Source="original"}
	function item:IsA(kind) return self.ClassName==kind end
	function item:FindFirstChild(key) return self.children[key] end
	return item
end
local function add(parent,class,name) local child=object(class,name); parent.children[name]=child; return child end
local starter=object("StarterGui","StarterGui"); local frames=add(starter,"ScreenGui","Frames")
local gui=add(frames,"LocalScript","GuiAnimator"); local modules=add(gui,"Folder","UnitsSystem")
local traitsController=add(modules,"ModuleScript","TraitsController")
local other=add(modules,"ModuleScript","Other"); other.Source="preserve"
local traits=add(frames,"Frame","Traits"); local remnant=add(traits,"Frame","Remnant")
local holder=add(remnant,"Frame","Frame"); local shard=add(holder,"ImageLabel","Shard"); shard.Image="authored"
local waypoints=0; local running=false
local services={StarterGui=starter,RunService={IsRunning=function() return running end},ChangeHistoryService={SetWaypoint=function() waypoints+=1 end}}
local env=setmetatable({game={GetService=function(_,name) return assert(services[name]) end}}, {__index=getfenv()})
local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
fn(); assert(traitsController.Source:find('local shard =',1,true) and not traitsController.Source:find('WaitForChild("TraitIcon")',1,true))
assert(shard.Image=="authored" and other.Source=="preserve" and waypoints==2)
fn(); assert(waypoints==4 and shard.Image=="authored")
traitsController.Source="unchanged"; holder.children.Shard=nil
assert(not pcall(fn) and traitsController.Source=="unchanged" and waypoints==4)
holder.children.Shard=shard; running=true
assert(not pcall(fn) and traitsController.Source=="unchanged")
print("Traits shard patch preserves UI, validates before changes, and reruns")
