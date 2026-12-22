local function signal()
	local listeners={}
	return {Connect=function(_,fn) local c={active=true}; function c:Disconnect() self.active=false end; table.insert(listeners,{fn=fn,c=c}); return c end, Fire=function(_,...) for _,v in ipairs(listeners) do if v.c.active then v.fn(...) end end end}
end
local methods={}
local function obj(class,name)
	local p={ClassName=class,Name=name,children={},attributes={},Visible=true,Archivable=true,AbsoluteSize={X=500},ZIndex=1,Rotation=0,DisplayOrder=0,Enabled=false,Activated=signal(),Destroying=signal()}
	return setmetatable({}, {__index=function(_,key) return methods[key] or p[key] end,__newindex=function(self,key,value) if key=="Parent" then if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end; p.Parent=value; if value then table.insert(value.children,self) end else p[key]=value end end})
end
function methods:IsA(class) return self.ClassName==class or (class=="GuiObject" and (self.ClassName=="Frame" or self.ClassName=="TextLabel" or self.ClassName=="TextButton")) or (class=="GuiButton" and self.ClassName=="TextButton") end
function methods:FindFirstChild(name) for _,c in ipairs(self.children) do if c.Name==name then return c end end end
function methods:WaitForChild(name) return assert(self:FindFirstChild(name),name) end
function methods:FindFirstChildOfClass(class) for _,c in ipairs(self.children) do if c:IsA(class) then return c end end end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants() local result={} for _,c in ipairs(self.children) do table.insert(result,c); for _,d in ipairs(c:GetDescendants()) do table.insert(result,d) end end return result end
function methods:SetAttribute(n,v) self.attributes[n]=v end
function methods:Destroy() self.Parent=nil; self.destroyed=true end
function methods:Clone() local c=obj(self.ClassName,self.Name); c.Size=self.Size; for _,child in ipairs(self.children) do child:Clone().Parent=c end; return c end
local function add(parent,class,name) local o=obj(class,name); o.Parent=parent; return o end
local playerGui=obj("PlayerGui","PlayerGui"); local gui=add(playerGui,"ScreenGui","Rewards"); local holder=add(gui,"Frame","Holder"); local button=add(holder,"TextButton","ClickAnywhere"); local ui=add(holder,"Frame","UI")
local received=add(ui,"Frame","Units obtained"); local list=add(received,"Frame","RewardsList"); local top=add(received,"Frame","Top"); add(top,"TextLabel","NEW REWARDS!"); add(top,"Frame","Line1"); add(top,"Frame","Line2"); add(ui,"TextLabel","Click Anywhere To Continue!")
local original=add(list,"Frame","RecievedReward1"); local template=add(list,"Frame","LobbyReceivedSlot1"); template.Visible=false; local reveal=add(template,"UIScale","RewardsRevealScale"); reveal.Scale=1; add(template,"TextLabel","Name"); add(template,"TextLabel","Lvl")
local chunk=assert(loadstring(CARDS_SOURCE)); local rewardCards=chunk(); local applies,clears,pops,finishes=0,0,0,0
local fakeModules={RarityStyles={Apply=function() end},SellVisual={Apply=function(styles,card) applies+=1; styles[card]=true; return {card=card} end,Clear=function(styles,card) if styles[card] then clears+=1; styles[card]=nil end end,Pop=function() pops+=1 end,Finish=function() finishes+=1 end},RewardCards=rewardCards}
local parent={WaitForChild=function(_,name) return name end}
local runner
local env=setmetatable({script={Parent=parent},require=function(key) return assert(fakeModules[key],key) end,game={GetService=function(_,name) return ({Players={LocalPlayer={WaitForChild=function() return playerGui end}},TweenService={Create=function(_,_,_,goal) return {Play=function() end,Cancel=function() end} end},RunService={Heartbeat={Wait=function() end},RenderStepped=signal()}})[name] end},Instance={new=function(class) assert(class=="BindableEvent"); return {Event={Wait=function() coroutine.yield() end},Fire=function() local ok,err=coroutine.resume(runner); assert(ok,err) end,Destroy=function() end} end},TweenInfo={new=function() return {} end},Enum={EasingStyle={Exponential=1,Back=2,Sine=3},EasingDirection={Out=1}},UDim2={new=function(...) return {...} end},Vector2={new=function(...) return {...} end},task={delay=function(_,fn) fn() end,wait=function() end},warn=function(message) error(message) end},{__index=getfenv()})
local controllerChunk=assert(loadstring(CONTROLLER_SOURCE)); setfenv(controllerChunk,env); local controller=controllerChunk()
local function play(count)
	local results={}; for i=1,count do results[i]={Name="Unit"..i,Level=i,Rarity="Rare",AutoSold=i==1} end
	runner=coroutine.create(function() controller.Play(nil,results,template,function() end,{Possible={{Name="Should not be displayed"}}}) end)
	local ok,err=coroutine.resume(runner); assert(ok,err); assert(coroutine.status(runner)=="suspended" and gui.Enabled and not original.Visible)
	for i=1,count do local card=assert(list:FindFirstChild("ReceivedRewardCard"..i)); assert(card.Visible and card:FindFirstChild("Name").Text=="Unit"..i) end
	assert(not list:FindFirstChild("ReceivedRewardCard"..(count+1)))
	button.Activated:Fire(); assert(coroutine.status(runner)=="suspended"); button.Activated:Fire(); assert(coroutine.status(runner)=="dead" and not gui.Enabled and original.Visible)
	for i=1,count do assert(not list:FindFirstChild("ReceivedRewardCard"..i)) end
end
play(1); play(10); assert(applies==2 and clears==2 and pops==2 and finishes==2)
print("Rewards controller works without PossibleRewards, reveals 1x and 10x, and cleans up after two clicks")
