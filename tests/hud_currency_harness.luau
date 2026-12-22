local function signal()
	local listeners={}
	return {Connect=function(_,fn) local connection={active=true}; function connection:Disconnect() self.active=false end; table.insert(listeners,{fn=fn,connection=connection}); return connection end,
		Fire=function(_,...) for _,listener in ipairs(table.clone(listeners)) do if listener.connection.active then listener.fn(...) end end end}
end
local function object(class,name)
	local item={ClassName=class,Name=name,children={},attributes={},signals={},ChildAdded=signal(),ChildRemoved=signal(),Changed=signal()}
	function item:IsA(kind) return self.ClassName==kind end
	function item:FindFirstChild(key) return self.children[key] end
	function item:WaitForChild(key) return self.children[key] end
	function item:GetAttribute(key) return self.attributes[key] end
	function item:GetAttributeChangedSignal(key) self.signals[key]=self.signals[key] or signal(); return self.signals[key] end
	function item:SetAttribute(key,value) self.attributes[key]=value; if self.signals[key] then self.signals[key]:Fire() end end
	function item:add(child) self.children[child.Name]=child; child.Parent=self; self.ChildAdded:Fire(child) end
	function item:remove(name) local child=self.children[name]; self.children[name]=nil; child.Parent=nil; self.ChildRemoved:Fire(child); return child end
	return item
end
local player=object("Player","LocalPlayer"); local playerGui=object("PlayerGui","PlayerGui"); player:add(playerGui)
local hud=object("ScreenGui","Hud"); playerGui:add(hud); local towers=object("Frame","Towers"); hud:add(towers); local currency=object("Frame","Currency"); towers:add(currency)
local labels={}; for _,name in ipairs({"Gems","Gold","Traits"}) do local item=object("Frame",name); currency:add(item); local label=object("TextLabel","Text"); item:add(label); labels[name]=label end
local env=setmetatable({game={GetService=function(_,name) assert(name=="Players"); return {LocalPlayer=player} end},warn=function(message) error(message) end},{__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk,env); local module=chunk(); module.Start()
assert(labels.Gems.Text=="—" and labels.Gold.Text=="—" and labels.Traits.Text=="—")
local stats=object("Folder","leaderstats"); player:add(stats)
local gems=object("IntValue","Gems"); gems.Value=99999; stats:add(gems)
local coins=object("IntValue","Coins"); coins.Value=1234567; stats:add(coins)
player:SetAttribute("LobbyTraitTokens",50)
assert(labels.Gems.Text=="99,999" and labels.Gold.Text=="1,234,567" and labels.Traits.Text=="50")
gems.Value=98999; gems.Changed:Fire(); coins.Value=25; coins.Changed:Fire(); player:SetAttribute("LobbyTraitTokens",49)
assert(labels.Gems.Text=="98,999" and labels.Gold.Text=="25" and labels.Traits.Text=="49")
stats:remove("Gems"); assert(labels.Gems.Text=="—" and labels.Gold.Text=="25")
local replacement=object("NumberValue","Gems"); replacement.Value=500; stats:add(replacement); assert(labels.Gems.Text=="500")
player:remove("leaderstats"); assert(labels.Gems.Text=="—" and labels.Gold.Text=="—")
local newStats=object("Folder","leaderstats"); local newGems=object("IntValue","Gems"); newGems.Value=7; newStats:add(newGems); player:add(newStats)
assert(labels.Gems.Text=="7" and labels.Gold.Text=="—")
replacement.Value=100; replacement.Changed:Fire(); assert(labels.Gems.Text=="7")
module.Start(); player:SetAttribute("LobbyTraitTokens",0); assert(labels.Traits.Text=="0")
print("HUD currency follows loaded balances, updates, replacements, and server trait token attributes")
