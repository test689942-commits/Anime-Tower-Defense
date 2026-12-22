local function signal()
	local handlers={}
	return {Connect=function(_,fn) table.insert(handlers,fn); return {Disconnect=function() end} end,Fire=function(_,...) for _,fn in ipairs(handlers) do fn(...) end end}
end
local function object(class,name)
	local item={ClassName=class,Name=name,children={},attributes={},Visible=true,InputBegan=signal(),MouseEnter=signal(),Destroying=signal(),Activated=signal()}
	function item:IsA(kind) return self.ClassName==kind or (kind=="GuiObject" and (class=="Frame" or class=="TextButton" or class=="TextLabel")) or (kind=="GuiButton" and class=="TextButton") end
	function item:FindFirstChild(n) return self.children[n] end
	function item:WaitForChild(n) return assert(self.children[n],n) end
	function item:GetChildren() local values={} for _,v in pairs(self.children) do table.insert(values,v) end return values end
	function item:GetAttribute(n) return self.attributes[n] end
	function item:GetPropertyChangedSignal() self.changed=self.changed or signal(); return self.changed end
	function item:add(child) self.children[child.Name]=child; child.Parent=self end
	return item
end
local units=object("Frame","Units"); local buttons=object("Frame","Buttons"); units:add(buttons); local sell=object("TextButton","SellBtn"); buttons:add(sell); local label=object("TextLabel","TextLabel"); label.Text="Sell"; sell:add(label); local another=object("Frame","Other"); buttons:add(another)
local scroll=object("ScrollingFrame","ScrollingFrame"); scroll.AbsolutePosition={X=0,Y=0}; scroll.AbsoluteWindowSize={X=100,Y=100}
local cards={}; for i=1,4 do local card=object("Frame","Card"..i); card.attributes.LobbyGeneratedUnit=true; card.attributes.UnitInstanceId="id"..i; scroll:add(card); cards[i]=card end
local hit={}; local gui={GetGuiObjectsAtPosition=function() return hit end}; local inputService={InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal()}
local active={}; local visual={Apply=function(styled,card) styled[card]=true; active[card]=true end,Clear=function(styled,card) styled[card]=nil; active[card]=nil end}
local mouse={UserInputType="MouseButton1"}; local touch={UserInputType="Touch",Position={X=10,Y=10}}; local move={UserInputType="MouseMovement",Position={X=10,Y=10}}
local sold
local env=setmetatable({game={GetService=function(_,name) if name=="Players" then return {LocalPlayer={WaitForChild=function() return gui end}} else assert(name=="UserInputService"); return inputService end end},script={Parent={WaitForChild=function() return "SellVisual" end}},require=function() return visual end,Enum={UserInputType={MouseButton1="MouseButton1",MouseMovement="MouseMovement",Touch="Touch"}},task={delay=function() end},warn=function(message) error(message) end},{__index=getfenv()})
local chunk=assert(loadstring(SOURCE)); setfenv(chunk,env); local controller=chunk().new(units,scroll,function(ids) sold=ids; return true,{Refund=50} end)
for _,card in ipairs(cards) do controller.BindCard(card,function() end) end
sell.Activated:Fire(); assert(label.Text=="Cancel" and not another.Visible)
cards[1].InputBegan:Fire(mouse); cards[2].MouseEnter:Fire(); cards[3].MouseEnter:Fire(); cards[2].MouseEnter:Fire(); inputService.InputEnded:Fire(mouse)
assert(active[cards[1]] and active[cards[2]] and active[cards[3]] and label.Text=="Sell 3")
cards[1].InputBegan:Fire(mouse); cards[2].MouseEnter:Fire(); cards[2].MouseEnter:Fire(); cards[4].MouseEnter:Fire(); inputService.InputEnded:Fire(mouse)
assert(not active[cards[1]] and not active[cards[2]] and active[cards[3]] and not active[cards[4]] and label.Text=="Sell 1")
cards[1].InputBegan:Fire(touch); hit={cards[2]}; inputService.InputChanged:Fire(touch); inputService.InputEnded:Fire(touch); assert(active[cards[1]] and active[cards[2]] and active[cards[3]])
cards[1].InputBegan:Fire(touch); hit={cards[2]}; inputService.InputChanged:Fire(touch); inputService.InputChanged:Fire(touch); inputService.InputEnded:Fire(touch); assert(not active[cards[1]] and not active[cards[2]] and active[cards[3]])
cards[1].InputBegan:Fire(mouse); hit={cards[4]}; inputService.InputChanged:Fire(move); inputService.WindowFocusReleased:Fire(); cards[2].MouseEnter:Fire(); assert(active[cards[1]] and active[cards[4]] and not active[cards[2]])
sell.Activated:Fire(); assert(label.Text=="Confirm 3?"); sell.Activated:Fire(); assert(#sold==3 and sold[1]=="id1" and sold[2]=="id3" and sold[3]=="id4" and another.Visible)
print("Mouse and touch drags select or deselect by initial card, visit once, and preserve confirmation")
