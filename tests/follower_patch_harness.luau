local methods={}
local guiClasses={Frame=true,TextLabel=true,TextButton=true,ImageLabel=true,ImageButton=true,ScrollingFrame=true,CanvasGroup=true}
local function object(class)
	local p={ClassName=class,Name=class,children={},attributes={},Source="original",Visible=true}
	return setmetatable({}, {__index=function(_,key) return methods[key] or p[key] end,
		__newindex=function(self,key,value) if key=="Parent" then if p.Parent then local i=table.find(p.Parent.children,self); if i then table.remove(p.Parent.children,i) end end; p.Parent=value; if value then table.insert(value.children,self) end else p[key]=value end end})
end
function methods:IsA(class) return self.ClassName==class or (class=="GuiObject" and guiClasses[self.ClassName]) end
function methods:FindFirstChild(name) for _,item in ipairs(self.children) do if item.Name==name then return item end end end
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants() local result={} for _,item in ipairs(self.children) do table.insert(result,item); for _,child in ipairs(item:GetDescendants()) do table.insert(result,child) end end return result end
function methods:SetAttribute(name,value) self.attributes[name]=value end
function methods:GetAttribute(name) return self.attributes[name] end
function methods:Destroy() self.Parent=nil end
local function add(parent,class,name) local item=object(class); item.Name=name; item.Parent=parent; return item end
local function setup(running)
    local starter=object("StarterGui"); local frames=add(starter,"ScreenGui","Frames"); local coordinator=add(frames,"LocalScript","GuiAnimator"); local modules=add(coordinator,"Folder","UnitsSystem"); local followers=add(modules,"ModuleScript","Followers"); local other=add(modules,"ModuleScript","Other"); local history=0
    local env=setmetatable({game={GetService=function(_,name) return ({StarterGui=starter,RunService={IsRunning=function() return running end},ChangeHistoryService={SetWaypoint=function() history+=1 end}})[name] end}}, {__index=getfenv()})
    local fn=assert(loadstring(SOURCE)); setfenv(fn,env); return fn,followers,other,function() return history end
end
local fn,followers,other,history=setup(false); fn(); assert(followers.Source:find("GetRenderCFrame",1,true) and other.Source=="original" and history()==2)
fn(); assert(history()==4)
local running,old=setup(true); assert(not pcall(running) and old.Source=="original")
local missing,missingFollower=setup(false); missingFollower:Destroy(); assert(not pcall(missing) and missingFollower.Source=="original")
print("Follower patch replaces only the follower module and validates before edits")
