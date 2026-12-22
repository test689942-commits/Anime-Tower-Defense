local methods={}
local function object(class)
	local p={ClassName=class,Name=class,children={},attributes={},Source="original"}
	return setmetatable({}, {__index=function(_,key) return methods[key] or p[key] end,
		__newindex=function(self,key,value) if key=="Parent" then if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end; p.Parent=value; if value then table.insert(value.children,self) end else p[key]=value end end})
end
function methods:IsA(class) return self.ClassName==class end
function methods:FindFirstChild(name) for _,item in ipairs(self.children) do if item.Name==name then return item end end end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:Destroy() self.Parent=nil end
local function add(parent,class,name) local item=object(class); item.Name=name; item.Parent=parent; return item end
local function setup()
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local gui=add(frames,"LocalScript","GuiAnimator"); local modules=add(gui,"Folder","UnitsSystem")
	local controller=add(modules,"ModuleScript","TraitsController"); local other=add(modules,"ModuleScript","Other")
	local traits=add(frames,"Frame","Traits"); local text=add(traits,"TextLabel","TraitsText"); add(traits,"Frame","TraitChangeFrame")
	local remnant=add(traits,"Frame","Remnant"); local holder=add(remnant,"Frame","Frame"); local shard=add(holder,"ImageLabel","Shard")
	local legacy=add(traits,"TextButton","LegacyUnlock"); legacy:SetAttribute("LobbyPreparedUI",true)
	local service=object("ServerScriptService"); local server=add(service,"Script","LobbyUnitServer"); local config=add(server,"ModuleScript","Config"); config.Source="my config"
	local history=0
	local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,ServerScriptService=service,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end},Instance={new=object}}, {__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,traits,text,shard,legacy,controller,server,config,other,function() return history end
end
local fn,traits,text,shard,legacy,controller,server,config,other,history=setup()
fn()
local textGradient=assert(text:FindFirstChild("TraitRollGradient")); local shardGradient=assert(shard:FindFirstChild("ShardTraitGradient")); local stroke=assert(shard:FindFirstChild("ShardTraitStroke"))
local strokeGradient=assert(stroke:FindFirstChild("ShardTraitStrokeGradient"))
assert(not textGradient.Enabled and not shardGradient.Enabled and not stroke.Enabled and not strokeGradient.Enabled)
assert(not legacy.Parent and controller.Source:find("ShardTraitGradient",1,true) and server.Source:find("unit.TraitLocked = nil",1,true))
assert(config.Source=="my config" and other.Source=="original")
fn(); assert(text:FindFirstChild("TraitRollGradient")==textGradient and shard:FindFirstChild("ShardTraitStroke")==stroke and history()==4)
local bad,bt,_,bs,bl,bc,bserver=setup(); local foreign=add(bs,"Frame","ShardTraitGradient")
assert(not pcall(bad) and bc.Source=="original" and bserver.Source=="original" and bl.Parent==bt)
print("Traits visual patch prepares shard styles, removes legacy button, preserves modules, and validates first")
