local vector = {}
local vmt = {}
vmt.__index = function(v,k) if k=="Magnitude" then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) elseif k=="Unit" then return vector.new(v.X/v.Magnitude,v.Y/v.Magnitude,v.Z/v.Magnitude) end end
vmt.__add=function(a,b) return vector.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
vmt.__sub=function(a,b) return vector.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function vector.new(x,y,z) return setmetatable({X=x,Y=y,Z=z},vmt) end
vector.zero=vector.new(0,0,0)
local frame={}; local fmt={}
fmt.__index=function(f,k) if k=="Position" then return f.pos elseif k=="LookVector" then return vector.new(-math.sin(f.yaw),0,-math.cos(f.yaw)) elseif k=="RightVector" then return vector.new(math.cos(f.yaw),0,-math.sin(f.yaw)) elseif k=="UpVector" then return vector.new(0,1,0) end return frame[k] end
fmt.__mul=function(a,b) local c,s=math.cos(a.yaw),math.sin(a.yaw); return setmetatable({pos=a.pos+vector.new(c*b.pos.X+s*b.pos.Z,b.pos.Y,-s*b.pos.X+c*b.pos.Z),yaw=a.yaw+b.yaw},fmt) end
fmt.__sub=function(a,b) return setmetatable({pos=a.pos-b,yaw=a.yaw},fmt) end
function frame.new(x,y,z) return setmetatable({pos=type(x)=="table" and x or vector.new(x or 0,y or 0,z or 0),yaw=0},fmt) end
function frame.lookAt(pos,target) local d=target-pos; return setmetatable({pos=pos,yaw=math.atan2(-d.X,-d.Z)},fmt) end
function frame:Lerp(other,alpha) local diff=(other.yaw-self.yaw+math.pi)%(2*math.pi)-math.pi; return setmetatable({pos=vector.new(self.pos.X+(other.pos.X-self.pos.X)*alpha,self.pos.Y+(other.pos.Y-self.pos.Y)*alpha,self.pos.Z+(other.pos.Z-self.pos.Z)*alpha),yaw=self.yaw+diff*alpha},fmt) end
function frame:ToObjectSpace(other) return frame.new() end
local function signal() local listeners={}; return {Connect=function(_,fn) local c={Disconnect=function() end}; table.insert(listeners,fn); return c end,Fire=function(_,...) for _,fn in ipairs(listeners) do fn(...) end end} end
local made={}
local tracks={}
local function makeModel()
	local root={Name="HumanoidRootPart",IsA=function(_,name) return name=="BasePart" end}
	local track={plays=0,stops=0,Play=function(self) self.plays+=1 end,Stop=function(self) self.stops+=1 end}
	local animator={FindFirstChildOfClass=function() return nil end,LoadAnimation=function() local copy=table.clone(track); table.insert(tracks,copy); return copy end}
	local humanoid={RigType="R15",FindFirstChildOfClass=function() return animator end}
	local model={PrimaryPart=root,root=root,humanoid=humanoid,position=frame.new(),pivotCount=0}
	function model:FindFirstChildOfClass(name) if name=="Humanoid" then return humanoid end end
	function model:FindFirstChild(name) if name=="HumanoidRootPart" then return root end end
	function model:GetDescendants() return {root} end
	function model:GetBoundingBox() return frame.new(),vector.new(2,4,2) end
	function model:GetPivot() return self.position end
	function model:PivotTo(cf) self.position=cf; self.pivotCount+=1 end
	function model:Destroy() self.destroyed=true end
	table.insert(made,model); return model
end
local template={GetDescendants=function() return {} end,Clone=function() return makeModel() end}
local root={Size=vector.new(2,2,2),AssemblyLinearVelocity=vector.zero,render=frame.new(0,3,0),IsA=function(_,name) return name=="BasePart" end,GetRenderCFrame=function(self) return self.render end}
local character={FindFirstChild=function(_,name) if name=="HumanoidRootPart" then return root end end,FindFirstChildOfClass=function() return {HipHeight=2} end}
local slots={}; for i=1,6 do slots[i]={Name="Slot"..i,IsA=function(_,name) return name=="StringValue" end} end
local folder={Parent=true,IsA=function(_,name) return name=="Folder" end,GetChildren=function() return slots end,ChildAdded=signal(),ChildRemoved=signal()}
local player={Character=character,ChildAdded=signal(),ChildRemoved=signal(),CharacterAdded=signal(),CharacterRemoving=signal(),FindFirstChild=function(_,name) if name=="LobbyEquippedUnits" then return folder end end}
local players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {player} end}
local update,priority
local env=setmetatable({script={Parent={WaitForChild=function() return "ModelUtil" end}},require=function() return {Find=function() return template end} end,game={GetService=function(_,name) return ({Players=players,RunService={BindToRenderStep=function(_,name,p,fn) assert(name=="LobbyFollowers"); priority=p; update=fn end}})[name] end},workspace={Raycast=function() return {Position=vector.new(0,0,0)} end},Instance={new=function(class) return {} end},RaycastParams={new=function() return {} end},Enum={HumanoidRigType={R6="R6"},HumanoidDisplayDistanceType={None=1},AnimationPriority={Idle=1,Movement=2},RaycastFilterType={Exclude=1},RenderPriority={Camera={Value=200}}},Vector3=vector,CFrame=frame,task={defer=function(fn) fn() end},warn=function(message) error(message) end},{__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk,env); local followers=chunk(); followers.Start(); assert(#made==6 and priority==201)
update(1/60); local first=made[1].position; assert(math.abs(first.Position.Y-2.03)<0.0001 and made[6].position.Position.X>first.Position.X)
root.render=frame.new(1,3,0); update(1/60); local stepped=made[1].position; assert(stepped.Position.X>first.Position.X and stepped.Position.X<first.Position.X+1)
local prior=stepped.Position.X; made[1].position=frame.new(500,500,500); update(1/60); assert(made[1].position.Position.X>prior and made[1].position.Position.X<prior+1)
root.AssemblyLinearVelocity=vector.new(1.5,0,0); update(1/60); assert(tracks[2].plays==0)
root.AssemblyLinearVelocity=vector.new(1.7,0,0); update(1/60); assert(tracks[2].plays==1)
root.AssemblyLinearVelocity=vector.new(1,0,0); update(1/60); assert(tracks[2].stops==0)
root.AssemblyLinearVelocity=vector.new(0.5,0,0); update(1/60); assert(tracks[2].stops==1)
root.render=frame.new(100,3,0); update(1/60); assert(made[1].position.Position.X>90)
local at=made[1].position.Position.X; for i=1,100 do update(1/60) end; assert(math.abs(made[1].position.Position.X-at)<0.001)
followers.Start(); assert(#made==6)
player.CharacterRemoving:Fire(); for _,m in ipairs(made) do assert(m.destroyed) end
player.CharacterAdded:Fire(); assert(#made==12); update(1/60); assert(made[7].position.Position.X>90)
print("Follower rendering preserves six-slot formation, smooths movement without model feedback, handles teleport and respawn")
