local methods = {}
local function object(class)
	local p = {ClassName=class, Name=class, children={}, attributes={}, Archivable=true, ZIndex=1}
	return setmetatable({}, {
		__index=function(_, k) return methods[k] or p[k] end,
		__newindex=function(self,k,v)
			if k=="Parent" then
				if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end
				p.Parent=v; if v then table.insert(v.children,self) end
			else p[k]=v end
		end,
	})
end
function methods:IsA(kind) return kind==self.ClassName or (kind=="GuiObject" and (self.ClassName=="Frame" or self.ClassName=="ImageLabel")) end
function methods:FindFirstChild(name) for _,c in ipairs(self.children) do if c.Name==name then return c end end end
function methods:FindFirstChildOfClass(class) for _,c in ipairs(self.children) do if c:IsA(class) then return c end end end
function methods:GetFullName() return self.Name end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants() local result={} for _,child in ipairs(self.children) do table.insert(result,child); for _,nested in ipairs(child:GetDescendants()) do table.insert(result,nested) end end return result end
function methods:Clone() local c=object(self.ClassName); c.Name=self.Name; c.Image=self.Image; for _,child in ipairs(self.children) do child:Clone().Parent=c end; return c end
function methods:Destroy() self.Parent=nil end
local function add(parent,class,name) local item=object(class); item.Name=name; item.Parent=parent; return item end
local function build(withTemplate, missingSlots)
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames")
	local animator=add(frames,"LocalScript","GuiAnimator"); local modules=add(animator,"Folder","UnitsSystem")
	local inventory=add(modules,"ModuleScript","InventoryController"); inventory.Source="original"
	local units=add(frames,"Frame","Units"); local info=add(units,"Frame","Info"); add(info,"ImageLabel","TraitIcon")
	local old=add(info,"TextLabel","LobbyTraitStatus"); old:SetAttribute("LobbyPreparedUI",true)
	local holder=add(units,"Frame","Holder"); local scroll=add(holder,"Frame","ScrollingFrame")
	if withTemplate then local template=add(scroll,"Frame","Unit"); add(template,"ImageLabel","TraitIcon").Image="inventory-icon" end
	for i=1,100 do if not missingSlots then local card=add(scroll,"Frame","InventoryUnit"..i); card:SetAttribute("LobbyPreparedUI",true); card:SetAttribute("LobbyGeneratedUnit",true) end end
	local traits=add(frames,"Frame","Traits"); add(traits,"Frame","TraitChangeFrame")
	local hud=add(starter,"ScreenGui","Hud"); local towers=add(hud,"Frame","Towers"); local main=add(towers,"Frame","Main")
	for i=1,5 do
		local slot=add(main,"Frame","Loadout"..i); local card=add(slot,"Frame","Unit")
		add(card,"ImageLabel","TraitIcon").Image="hotbar-icon"; add(card,"ImageLabel","Glow"); add(card,"UIStroke","UIStroke")
		add(card,"ViewportFrame","ViewportFrame"); add(card,"TextLabel","Name"); add(card,"TextLabel","Lvl")
	end
	local services={StarterGui=starter,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() end}}
	local env=setmetatable({game={GetService=function(_,n) return services[n] end}, Instance={new=object},
		Color3={new=function(...) return {...} end,fromRGB=function(...) return {...} end},
		ColorSequence={new=function(...) return {...} end}, UDim2={fromScale=function(...) return {...} end},
		UDim={new=function(...) return {...} end}, Vector2={new=function(...) return {...} end}, Enum={Font={GothamBold=1}},
	}, {__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn, scroll, inventory, info, main
end
local run,scroll,inventory,info,main=build(true,false)
local template=scroll:FindFirstChild("Unit")
local foreign=add(scroll,"Frame","InventoryUnitExtra"); foreign:SetAttribute("LobbyPreparedUI",true)
local authored=add(scroll,"Frame","InventoryUnit101")
local old=scroll:FindFirstChild("InventoryUnit1")
run()
assert(not old.Parent and not scroll:FindFirstChild("InventoryUnit1"))
assert(foreign.Parent==scroll and authored.Parent==scroll)
assert(template:FindFirstChild("TraitIcon").Image == "inventory-icon")
assert(template:FindFirstChild("LobbyEquippedBadge") and template:FindFirstChild("GuiAnimatorEffectScale"))
assert(template:FindFirstChild("SellSelectionOverlay"):FindFirstChild("SelectedIcon"):FindFirstChild("SellIconScale"))
assert(not template.Visible and not info:FindFirstChild("LobbyTraitStatus") and inventory.Source:find("InventoryCards",1,true))
assert(not main:FindFirstChild("Loadout1"):FindFirstChild("Unit").Visible)
local badge=template:FindFirstChild("LobbyEquippedBadge"); run(); assert(template:FindFirstChild("LobbyEquippedBadge")==badge)
local invalidRun,invalidScroll,invalidInventory,invalidInfo,invalidMain=build(true,false)
invalidMain:FindFirstChild("Loadout5"):FindFirstChild("Unit").Parent=nil
assert(not pcall(invalidRun) and invalidInventory.Source == "original" and invalidInfo:FindFirstChild("LobbyTraitStatus"))
assert(invalidScroll:FindFirstChild("InventoryUnit1"))
local noTemplate,_,unmodified=build(false,false)
assert(not pcall(noTemplate) and unmodified.Source=="original")
print("Unit display patch prepares one template, safely removes only owned slots, validates and reruns")
