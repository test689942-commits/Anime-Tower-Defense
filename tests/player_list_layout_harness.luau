local function signal()
	local listeners={}
	return {Connect=function(_,fn) table.insert(listeners,fn); return {Disconnect=function() end} end, Fire=function(_,...) for _,fn in ipairs(listeners) do fn(...) end end}
end
local function object(class,name)
	local item={ClassName=class,Name=name,children={},Visible=true,Position={Y={Scale=0.5,Offset=2}},Size={Y={Scale=0.8,Offset=3}},AnchorPoint={Y=0.5},ChildAdded=signal(),DescendantAdded=signal()}
	function item:IsA(kind) return self.ClassName==kind or (kind=="GuiObject" and (self.ClassName=="Frame" or self.ClassName=="TextLabel")) end
	function item:FindFirstChild(key) return self.children[key] end
	function item:WaitForChild(key) return self.children[key] end
	function item:GetChildren() local list={} for _,child in pairs(self.children) do table.insert(list,child) end return list end
	function item:GetDescendants() local list={} for _,child in pairs(self.children) do table.insert(list,child); for _,nested in ipairs(child:GetDescendants()) do table.insert(list,nested) end end return list end
	function item:add(child) self.children[child.Name]=child; child.Parent=self; self.ChildAdded:Fire(child); self.DescendantAdded:Fire(child) end
	return item
end
local playerGui=object("PlayerGui","PlayerGui"); local gui=object("ScreenGui","PlayerList"); playerGui:add(gui)
local top=object("Frame","TopRightContainer"); gui:add(top); local main=object("Frame","MainPanel"); top:add(main)
local scroll=object("Frame","PlayerListScroll"); main:add(scroll); local headerCanvas=object("Frame","HeaderCanvas"); main:add(headerCanvas); local header=object("Frame","HeaderBar"); headerCanvas:add(header)
for _,name in ipairs({"PeopleHeader","LevelHeader","PlaytimeHeader","GemsHeader","CoinsHeader"}) do header:add(object("TextLabel",name)) end
local function makeRow(id)
	local row=object("Frame","Row_"..id); local canvas=object("Frame","RowCanvas"); row:add(canvas); local button=object("Frame","RowButton"); canvas:add(button); local content=object("Frame","Content"); button:add(content)
	for _,name in ipairs({"NameSection","LevelLabel","PlaytimeGroup","LobbyGems","LobbyCoins"}) do content:add(object((name=="NameSection" or name=="PlaytimeGroup") and "Frame" or "TextLabel",name)) end
	return row,content
end
local row,content=makeRow(12); scroll:add(row)
local player={WaitForChild=function(_,name) assert(name=="PlayerGui"); return playerGui end}
local env=setmetatable({game={GetService=function(_,name) assert(name=="Players"); return {LocalPlayer=player} end},
	Vector2={new=function(x,y) return {X=x,Y=y} end}, UDim2={new=function(a,b,c,d) return {X={Scale=a,Offset=b},Y={Scale=c,Offset=d}} end},task={spawn=function(fn,...) fn(...) end}}, {__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk,env); local module=chunk(); module.Start()
assert(not header.children.GemsHeader.Visible and not header.children.CoinsHeader.Visible)
assert(header.children.PeopleHeader.Size.X.Scale==0.48 and header.children.LevelHeader.Position.X.Scale==0.48 and header.children.PlaytimeHeader.Position.X.Scale==0.66)
assert(not content.children.LobbyGems.Visible and not content.children.LobbyCoins.Visible)
assert(content.children.NameSection.Position.X.Scale==0 and content.children.LevelLabel.Position.X.Scale==0.48 and content.children.PlaytimeGroup.Position.X.Scale==0.66)
local newRow,newContent=makeRow(99); scroll:add(newRow); assert(not newContent.children.LobbyGems.Visible and newContent.children.LevelLabel.Position.X.Scale==0.48)
local later=object("TextLabel","GemsLabel"); newContent:add(later); assert(not later.Visible)
module.Start()
print("Player list hides currency headers and rows while retaining People, Level and Playtime")
