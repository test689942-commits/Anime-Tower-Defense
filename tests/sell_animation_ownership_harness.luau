local function signal()
	local handlers={}; return {Connect=function(_,fn) local c={live=true}; function c:Disconnect() self.live=false end; table.insert(handlers,{fn=fn,c=c}); return c end, Fire=function(_,...) for _,h in ipairs(handlers) do if h.c.live then h.fn(...) end end end}
end
local tick=signal()
local function item(class,name,parent)
	local node={ClassName=class,Name=name,Parent=parent,Visible=true,Enabled=true,Rotation=0,attributes={},children={},DescendantAdded=signal(),DescendantRemoving=signal(),Destroying=signal()}
	if parent then table.insert(parent.children,node) end
	function node:IsA(kind) return kind==self.ClassName or (kind=="GuiObject" and (self.ClassName=="Frame" or self.ClassName=="ScreenGui")) or (kind=="LayerCollector" and self.ClassName=="ScreenGui") end
	function node:GetAttribute(name) return self.attributes[name] end
	function node:SetAttribute(name,value) self.attributes[name]=value end
	function node:GetDescendants() local all={} local function add(n) for _,c in ipairs(n.children) do table.insert(all,c); add(c) end end add(self); return all end
	function node:FindFirstChild() end
	function node:GetPropertyChangedSignal() return signal() end
	return node
end
local root=item("ScreenGui","Root"); local card=item("Frame","Card",root); local stroke=item("UIStroke","UIStroke",card); local gradient=item("UIGradient","UIGradient",stroke)
local env=setmetatable({game={GetService=function(_,name) if name=="RunService" then return {RenderStepped=tick} else return {} end end},warn=function(message) error(message) end},{__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk,env); chunk().Attach(root,{GradientSpeed=35})
tick:Fire(0.1); assert(gradient.Rotation==3.5)
gradient:SetAttribute("LobbySellAnimated",true); tick:Fire(0.1); assert(gradient.Rotation==3.5)
gradient:SetAttribute("LobbySellAnimated",nil); tick:Fire(0.1); assert(gradient.Rotation==7)
print("Shared animator yields ownership during sell rotation and resumes rarity animation afterwards")
