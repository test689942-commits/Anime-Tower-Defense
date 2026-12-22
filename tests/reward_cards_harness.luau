local clones = {}
local template = { iconSize = "user customized" }
function template:Clone()
	local scriptCopy = { removed = false }
	function scriptCopy:IsA(name) return name == "BaseScript" end
	function scriptCopy:Destroy() self.removed = true end
	local card = { attributes = {}, child = scriptCopy, iconSize = self.iconSize }
	function card:GetDescendants() return { self.child } end
	function card:SetAttribute(name, value) self.attributes[name] = value end
	function card:Destroy() self.destroyed = true; self.Parent = nil end
	table.insert(clones, card)
	return card
end
local list = {}
local chunk = assert(loadstring(SOURCE)); local RewardCards = chunk()
local rewards = RewardCards.new(template, list)
local one = rewards.Create(1)
assert(one.Parent == list and one.Name == "ReceivedRewardCard1" and one.iconSize == "user customized" and one.child.removed and one.attributes.LobbyGeneratedReward and not one.Visible)
rewards.Clear(); assert(one.destroyed and not one.Parent)
local batch = {}
for i = 1, 10 do batch[i] = rewards.Create(i) end
assert(#clones == 11 and batch[10].Name == "ReceivedRewardCard10" and batch[10].iconSize == "user customized")
rewards.Clear(); rewards.Clear(); for _, card in ipairs(batch) do assert(card.destroyed) end
assert(template.iconSize == "user customized")
print("Received reward clones preserve template appearance, strip scripts, and clean up between batches")
