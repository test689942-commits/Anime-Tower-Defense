local methods={}
local function object(class)
	local p={ClassName=class,Name=class,children={},attributes={},Source="original"}
	return setmetatable({}, {__index=function(_,k) return methods[k] or p[k] end,
		__newindex=function(self,k,v) if k=="Parent" then if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end; p.Parent=v; if v then table.insert(v.children,self) end else p[k]=v end end})
end
function methods:IsA(class) return self.ClassName==class end
function methods:FindFirstChild(name) for _,item in ipairs(self.children) do if item.Name==name then return item end end end
function methods:FindFirstChildOfClass(class) for _,item in ipairs(self.children) do if item:IsA(class) then return item end end end
function methods:GetDescendants() local result={} for _,item in ipairs(self.children) do table.insert(result,item); for _,child in ipairs(item:GetDescendants()) do table.insert(result,child) end end return result end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:Destroy() self.Parent=nil end
local function add(parent,class,name) local item=object(class); item.Name=name; item.Parent=parent; return item end
local function setup()
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local gui=add(frames,"LocalScript","GuiAnimator"); local modules=add(gui,"Folder","UnitsSystem")
	local controller=add(modules,"ModuleScript","TraitsController"); local other=add(modules,"ModuleScript","Other")
	local traits=add(frames,"Frame","Traits"); local text=add(traits,"TextLabel","TraitsText"); add(text,"UIGradient","TraitRollGradient")
	local remnant=add(traits,"Frame","Remnant"); local frame=add(remnant,"Frame","Frame"); local shard=add(frame,"ImageLabel","Shard")
	local glow=add(frame,"ImageLabel","Glow"); local glowGradient=add(glow,"UIGradient","Common"); glowGradient.Color="my glow"
	local stroke=add(frame,"UIStroke","UIStroke"); local strokeGradient=add(stroke,"UIGradient","Common"); strokeGradient.Color="my stroke"
	local obsolete=add(shard,"UIGradient","ShardTraitGradient"); obsolete:SetAttribute("LobbyPreparedUI",true)
	local oldStroke=add(shard,"UIStroke","ShardTraitStroke"); oldStroke:SetAttribute("LobbyPreparedUI",true)
	local nested=add(oldStroke,"UIGradient","ShardTraitStrokeGradient"); nested:SetAttribute("LobbyPreparedUI",true)
	local history=0
	local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end}}, {__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,controller,other,glow,glowGradient,stroke,strokeGradient,obsolete,oldStroke,history
end
local fn,controller,other,glow,glowGradient,stroke,strokeGradient,obsolete,oldStroke=setup()
fn(); assert(not obsolete.Parent and not oldStroke.Parent and controller.Source:find("originalGlowGradient",1,true))
assert(other.Source=="original" and glow:FindFirstChild("Common")==glowGradient and glowGradient.Color=="my glow" and stroke:FindFirstChild("Common")==strokeGradient and strokeGradient.Color=="my stroke")
fn(); assert(glow:FindFirstChild("Common")==glowGradient)
local bad,bc,_,_,_,badStroke,_,badObsolete=setup(); badStroke.children[1].Parent=nil
assert(not pcall(bad) and bc.Source=="original" and badObsolete.Parent)
local conflict,cc,_,_,_,_,_,_,old=setup(); add(old,"Frame","UserAsset")
assert(not pcall(conflict) and cc.Source=="original" and old.Parent)
print("Remnant patch preserves authored gradients, removes only owned obsolete shard visuals, and validates first")
