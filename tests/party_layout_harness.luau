local methods={}
local function obj(class)
	local data={ClassName=class,Name=class,children={},attributes={}}
	return setmetatable({}, {__index=function(_,key) return methods[key] or data[key] end,__newindex=function(self,key,value) if key=="Parent" then if data.Parent then local i=table.find(data.Parent.children,self); if i then table.remove(data.Parent.children,i) end end; data.Parent=value; if value then table.insert(value.children,self) end else data[key]=value end end})
end
function methods:FindFirstChild(name) for _,child in ipairs(self.children) do if child.Name==name then return child end end end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
local function add(parent,class,name) local item=obj(class); item.Name=name; item.Parent=parent; return item end
local function setup(running)
	local starter=obj("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local other=add(frames,"Frame","Units"); other.Visible=true; local waypoints=0
	local env=setmetatable({game={GetService=function(_,name) return ({RunService={IsRunning=function() return running end},StarterGui=starter,ChangeHistoryService={SetWaypoint=function() waypoints+=1 end}})[name] end},Instance={new=obj},UDim={new=function(...) return {...} end},UDim2={new=function(...) return {...} end,fromScale=function(...) return {...} end},Vector2={new=function(...) return {...} end},Color3={fromRGB=function(...) return {...} end},ColorSequence={new=function(...) return {...} end},Enum={Font={GothamBold=1},TextXAlignment={Left=1,Center=2},TextYAlignment={Center=1}}},{__index=getfenv()})
	local fn=assert(loadstring(SOURCE)); setfenv(fn,env); return fn,frames,other,function() return waypoints end
end
local fn,frames,other,history=setup(false); fn(); local party=assert(frames:FindFirstChild("Party")); assert(party:GetAttribute("LobbyPreparedUI") and other.Visible and history()==2)
local modes=assert(party:FindFirstChild("Modes")); assert(modes:FindFirstChild("StoryMode") and modes:FindFirstChild("InfiniteMode") and not modes:FindFirstChild("EventMode") and not modes:FindFirstChild("RaidMode"))
local chapters=party:FindFirstChild("Chapters"); assert(chapters:FindFirstChild("Chapter1") and chapters:FindFirstChild("Chapter2") and chapters:FindFirstChild("Chapter3"))
local details=party:FindFirstChild("Details"); local difficulty=details:FindFirstChild("Difficulty"); assert(difficulty:FindFirstChild("Normal") and difficulty:FindFirstChild("Hard") and difficulty:FindFirstChild("Expert")); assert(details:FindFirstChild("Rewards"):FindFirstChild("Coins") and details:FindFirstChild("Rewards"):FindFirstChild("XP"))
assert(party:FindFirstChild("Start") and party:FindFirstChild("X")); assert(not pcall(fn) and party==frames:FindFirstChild("Party") and history()==2)
local playing,playFrames=setup(true); assert(not pcall(playing) and not playFrames:FindFirstChild("Party"))
print("Party layout creates editable Story/Infinite sections, chapters, difficulty and rewards without overwriting UI")
