local calls=0
local scriptDescendant={removed=false, IsA=function(_, name) return name=="LocalScript" or name=="BaseScript" end, Destroy=function(self) self.removed=true end}
local template={}
function template:Clone()
	calls+=1
	local scriptCopy=table.clone(scriptDescendant); scriptCopy.removed=false
	local card={attributes={}, child=scriptCopy, destroyed=false}
	function card:GetDescendants() return {self.child} end
	function card:SetAttribute(name,value) self.attributes[name]=value end
	function card:Destroy() self.destroyed=true; self.Parent=nil end
	return card
end
local scroll={}
local bindings={}
local chunk=assert(loadstring(SOURCE)); local InventoryCards=chunk()
local controller=InventoryCards.new(template,scroll,function(card)
	assert(card.attributes.UnitInstanceId and card.attributes.LobbyUnitSlot and not card.Parent)
	bindings[card]=(bindings[card] or 0)+1
end)
local empty=controller.Sync({}); assert(next(empty)==nil and calls==0)
local first={Id="first"}; local second={Id="second"}; local cards=controller.Sync({first,second})
local a,b=cards.first,cards.second
assert(calls==2 and a~=b and a.Parent==scroll and b.Parent==scroll and a.child.removed and b.child.removed)
assert(a.attributes.LobbyGeneratedUnit and a.attributes.LobbyUnitSlot==1 and b.LayoutOrder==2)
controller.Sync({second,first}); assert(cards.first==a and cards.second==b and calls==2 and a.LayoutOrder==2 and b.LayoutOrder==1 and bindings[a]==1)
controller.Sync({second}); assert(a.destroyed and cards.first==nil and cards.second==b and not b.destroyed)
controller.Sync({}); assert(b.destroyed and next(cards)==nil)
controller.Sync({first}); assert(calls==3 and cards.first~=a and bindings[cards.first]==1)
print("Inventory cards clone only owned units, reuse by instance ID, reorder, bind once, and remove sold cards")
