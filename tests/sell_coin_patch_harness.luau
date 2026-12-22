local methods={}
local function object(class)
	local p={ClassName=class,Name=class,children={},attributes={},AnchorPoint="anchor",Position="position",Size="size",Rotation=0,LayoutOrder=1,ZIndex=8,Visible=true,Active=false,Selectable=false,ClipsDescendants=false,BackgroundTransparency=0.12}
	return setmetatable({}, {__index=function(_,key) return methods[key] or p[key] end,
		__newindex=function(self,key,value) if key=="Parent" then if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end; p.Parent=value; if value then table.insert(value.children,self) end else p[key]=value end end})
end
function methods:IsA(class) return self.ClassName==class or (class=="GuiObject" and (self.ClassName=="Frame" or self.ClassName=="ImageLabel" or self.ClassName=="TextLabel")) end
function methods:FindFirstChild(name) for _,item in ipairs(self.children) do if item.Name==name then return item end end end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetFullName() return self.Name end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:Destroy() self.Parent=nil end
local function add(parent,class,name) local item=object(class); item.Name=name; item.Parent=parent; return item end
local function setup()
	local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local units=add(frames,"Frame","Units"); local holder=add(units,"Frame","Holder"); local scroll=add(holder,"ScrollingFrame","ScrollingFrame"); local unit=add(scroll,"Frame","Unit")
	local rewards=add(starter,"ScreenGui","Rewards"); local rh=add(rewards,"Frame","Holder"); local ui=add(rh,"Frame","UI"); local section=add(ui,"Frame","RecievedRewardsSection"); local list=add(section,"ScrollingFrame","RewardsList")
	local cards={unit}; for index=1,10 do table.insert(cards,add(list,"Frame","LobbyReceivedSlot"..index)) end
	local scales={}; local icons={}; for _,card in ipairs(cards) do local overlay=add(card,"Frame","SellSelectionOverlay"); overlay:SetAttribute("LobbyPreparedUI",true); local icon=add(overlay,"TextLabel","SelectedIcon"); icon.Text="✓"; table.insert(icons,icon); table.insert(scales,add(icon,"UIScale","SellIconScale")); add(icon,"UICorner","UICorner") end
	local waypoints=0
	local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,RunService={IsRunning=function() return false end},ChangeHistoryService={SetWaypoint=function() waypoints+=1 end}})[name] end},Instance={new=object},Color3={new=function(...) return {...} end},Enum={ScaleType={Fit="Fit"}}},{__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env)
	return fn,cards,icons,scales,function() return waypoints end
end
local fn,cards,oldIcons,scales,waypoints=setup(); fn()
for index,card in ipairs(cards) do local icon=card:FindFirstChild("SellSelectionOverlay"):FindFirstChild("SelectedIcon"); assert(icon:IsA("ImageLabel") and icon.Image=="rbxassetid://88631269056488" and icon.ScaleType=="Fit" and icon.BackgroundTransparency==1 and icon.Position=="position" and icon.Size=="size" and icon.ZIndex==8); assert(icon:FindFirstChild("SellIconScale")==scales[index] and not oldIcons[index].Parent) end
local first=cards[1]:FindFirstChild("SellSelectionOverlay"):FindFirstChild("SelectedIcon"); fn(); assert(cards[1]:FindFirstChild("SellSelectionOverlay"):FindFirstChild("SelectedIcon")==first and waypoints()==4)
local bad,badCards,badIcons=setup(); badCards[11]:FindFirstChild("SellSelectionOverlay"):FindFirstChild("SelectedIcon"):FindFirstChild("SellIconScale"):Destroy(); assert(not pcall(bad)); assert(badIcons[1].Parent and badIcons[1]:IsA("TextLabel"))
local collision,collisionCards,collisionIcons=setup(); collisionCards[1]:FindFirstChild("SellSelectionOverlay"):SetAttribute("LobbyPreparedUI",false); assert(not pcall(collision) and collisionIcons[1].Parent)
print("Sell coin patch updates template and reward icons, preserves scales, validates first, and is repeatable")
