local methods={}
local function object(class)
	local p={ClassName=class, Name=class, children={}, attributes={}, ZIndex=1}
	return setmetatable({}, {
		__index=function(_,key) return methods[key] or p[key] end,
		__newindex=function(self,key,value)
			if key=="Parent" then
				if p.Parent then local index=table.find(p.Parent.children,self); if index then table.remove(p.Parent.children,index) end end
				p.Parent=value; if value then table.insert(value.children,self) end
			else p[key]=value end
		end,
	})
end
function methods:IsA(class) return self.ClassName==class or (class=="GuiObject" and (self.ClassName=="Frame" or self.ClassName=="TextLabel")) end
function methods:FindFirstChild(name) for _, child in ipairs(self.children) do if child.Name==name then return child end end end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants() local result={} for _,child in ipairs(self.children) do table.insert(result,child); for _,nested in ipairs(child:GetDescendants()) do table.insert(result,nested) end end return result end
function methods:FindFirstChildOfClass(class) for _,child in ipairs(self.children) do if child:IsA(class) then return child end end end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:IsDescendantOf(parent) local node=self.Parent while node do if node==parent then return true end node=node.Parent end return false end
function methods:FindFirstAncestor(name) local node=self.Parent while node do if node.Name==name then return node end node=node.Parent end end
local function add(parent,class,name) local child=object(class); child.Name=name; child.Parent=parent; return child end
local function setup()
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames")
	local gui=add(frames,"LocalScript","GuiAnimator"); local modules=add(gui,"Folder","UnitsSystem")
	local controller=add(modules,"ModuleScript","TraitsController"); controller.Source="old traits"
	local indicators=add(modules,"ModuleScript","UnitIndicators"); indicators.Source="old indicators"
	local traits=add(frames,"Frame","Traits"); local text=add(traits,"TextLabel","TraitsText"); add(traits,"Frame","TraitChangeFrame")
	local original=add(text,"UIGradient","OriginalGradient"); original.Enabled=true
	local units=add(frames,"Frame","Units"); local holder=add(units,"Frame","Holder"); local scroll=add(holder,"ScrollingFrame","ScrollingFrame")
	local template=add(scroll,"Frame","Unit"); local badge=add(template,"TextLabel","LobbyEquippedBadge"); badge:SetAttribute("LobbyPreparedUI",true); badge.Text="EQUIPPED 1"
	local existing=add(scroll,"Frame","InventoryUnit1"); existing:SetAttribute("LobbyPreparedUI",true); existing:SetAttribute("LobbyGeneratedUnit",true)
	local unrelated=add(scroll,"Frame","UserFrame")
	local history=0
	local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end},
		Instance={new=object}, Vector2={new=function(...) return {...} end}, UDim2={new=function(...) return {...} end,fromOffset=function(...) return {...} end}, UDim={new=function(...) return {...} end}, Color3={fromRGB=function(...) return {...} end}}, {__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,template,badge,text,original,existing,unrelated,controller,indicators,function() return history end
end
local fn,template,badge,text,original,existing,unrelated,controller,indicators,history=setup()
fn(); local gradient=text:FindFirstChild("TraitRollGradient"); assert(gradient and not gradient.Enabled and original.Enabled)
assert(badge.Text=="" and not badge.Visible and badge:FindFirstChildOfClass("UICorner"))
assert(badge.Size[1]==12 and badge.Size[2]==12 and existing:FindFirstChild("LobbyEquippedBadge") and not unrelated:FindFirstChild("LobbyEquippedBadge"))
assert(controller.Source:find("TraitRollGradient",1,true) and indicators.Source:find('badge.Text = ""',1,true))
fn(); assert(text:FindFirstChild("TraitRollGradient")==gradient and template:FindFirstChild("LobbyEquippedBadge")==badge and history()==4)
local bad, badTemplate, badBadge, badText, _, _, _, badController=setup()
badBadge:SetAttribute("LobbyPreparedUI",false)
assert(not pcall(bad) and badController.Source=="old traits" and not badText:FindFirstChild("TraitRollGradient"))
print("Traits style patch prepares one gradient and green-dot badge, preserves unrelated UI, and is idempotent")
