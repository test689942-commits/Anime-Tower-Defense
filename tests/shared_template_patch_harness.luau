local methods={}
local classes={Frame=true,TextLabel=true,ImageLabel=true,ViewportFrame=true}
local function object(class)
	local data={Name=class,ClassName=class,children={},attributes={},Source="old",Visible=true,Archivable=true,Size="original size"}
	return setmetatable({}, {__index=function(_,key) return methods[key] or data[key] end,__newindex=function(self,key,value) if key=="Parent" then if data.Parent then local i=table.find(data.Parent.children,self); if i then table.remove(data.Parent.children,i) end end; data.Parent=value; if value then table.insert(value.children,self) end else data[key]=value end end})
end
function methods:IsA(class) return self.ClassName==class or (class=="GuiObject" and classes[self.ClassName]) end
function methods:FindFirstChild(name) for _,child in ipairs(self.children) do if child.Name==name then return child end end end
function methods:FindFirstChildOfClass(class) for _,child in ipairs(self.children) do if child:IsA(class) then return child end end end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:Destroy() self.Parent=nil end
local function add(parent,class,name) local child=object(class); child.Name=name; child.Parent=parent; return child end
local function setup()
	local replicated=object("ReplicatedStorage"); local assets=add(replicated,"Folder","Assets"); local library=add(assets,"Folder","UIGradient"); for _,name in ipairs({"Common","Uncommon","Rare","Epic","Legendary","Mythic","Omega","Sell","secret"}) do add(library,"UIGradient",name) end
	local templates=add(assets,"Folder","UITemp"); local item=add(templates,"Frame","Items"); local template=add(templates,"Frame","UnitTemp"); local stroke=add(template,"UIStroke","UIStroke"); add(stroke,"UIGradient","UIGradient"); local glow=add(template,"ImageLabel","Glow"); add(glow,"UIGradient","UIGradient"); local overlay=add(template,"Frame","SellOverlay"); local icon=add(overlay,"ImageLabel","SelectedIcon"); icon.Size="custom icon size"; local trait=add(template,"ImageLabel","TraitIcon"); add(template,"ViewportFrame","ViewportFrame"); for _,name in ipairs({"Name","Lvl","Equipped"}) do add(template,"TextLabel",name) end
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local controller=add(frames,"LocalScript","GuiAnimator"); local modules=add(controller,"Folder","UnitsSystem"); for _,name in ipairs({"InventoryController","RewardsController","RarityStyles","TraitsRarityPreview","UnitIndicators","SellVisual"}) do add(modules,"ModuleScript",name) end
	local rewards=add(starter,"ScreenGui","Rewards"); local holder=add(rewards,"Frame","Holder"); local ui=add(holder,"Frame","UI"); local obtained=add(ui,"Frame","Units obtained"); add(obtained,"Frame","RewardsList"); local top=add(obtained,"Frame","Top"); add(top,"TextLabel","NEW REWARDS!"); local mini=add(rewards,"Frame","Reward-Mini Pop UP")
	local waypoints=0; local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,ReplicatedStorage=replicated,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() waypoints+=1 end}})[name] end},Instance={new=object}}, {__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env); return fn,modules,template,icon,trait,overlay,library,item,mini,function() return waypoints end
end
local fn,modules,template,icon,trait,overlay,library,item,mini,waypoints=setup(); fn()
assert(icon.Size=="custom icon size" and icon:FindFirstChild("SellIconScale") and template:FindFirstChild("RewardsRevealScale") and trait:FindFirstChild("TraitIconGradient") and not trait:FindFirstChild("TraitIconGradient").Enabled and not overlay.Visible)
assert(library:FindFirstChild("secret") and item.Parent and mini.Parent and modules:FindFirstChild("InventoryController").Source:find("UnitTemp",1,true))
local helper=assert(modules:FindFirstChild("RewardCards")); assert(helper:GetAttribute("LobbyPreparedUI") and helper.Source:find("LobbyGeneratedReward",1,true))
local scale=icon:FindFirstChild("SellIconScale"); fn(); assert(icon:FindFirstChild("SellIconScale")==scale and modules:FindFirstChild("RewardCards")==helper and waypoints()==4)
local missing,badModules,badTemplate,badIcon,_,badOverlay,badLibrary=setup(); badLibrary:FindFirstChild("Sell"):Destroy(); assert(not pcall(missing) and badModules:FindFirstChild("SellVisual").Source=="old" and not badIcon:FindFirstChild("SellIconScale") and badOverlay.Visible)
local wrong,wrongModules,_,_,_,_,wrongLibrary=setup(); wrongLibrary:FindFirstChild("Omega"):Destroy(); assert(not pcall(wrong) and wrongModules:FindFirstChild("RewardsController").Source=="old")
print("Shared template patch validates all prerequisites, prepares missing scales, preserves icons and unrelated UI, and reruns safely")
