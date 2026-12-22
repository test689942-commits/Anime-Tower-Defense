local chunk=assert(loadstring(SOURCE))
local indicators=chunk()
local badge={Visible=false, Text="", IsA=function(_, class) return class == "TextLabel" end}
local card={FindFirstChild=function(_, name) if name == "LobbyEquippedBadge" then return badge end end}
local unit={Id="copy-a", Name="Temp Unit", Level=5, Trait="Warrior"}
local equipped={"copy-b", "copy-a"}
indicators.UpdateBadge(card, unit, equipped)
assert(badge.Visible and badge.Text == "")
assert(indicators.InfoText(unit, equipped) == "Trait: Warrior  |  Slot 2")
assert(indicators.SelectionText(unit, equipped, 2, 4):find("Equipped: Slot 2"))
indicators.UpdateBadge(card, unit, {"copy-b"})
assert(not badge.Visible and badge.Text == "")
unit.Trait=nil
assert(indicators.InfoText(unit, {}) == "Trait: None  |  Not equipped")
indicators.UpdateBadge(card, nil, equipped)
assert(not badge.Visible and badge.Text == "")
local authored={Visible=false, Text="EQUIPPED", IsA=function(_, class) return class=="TextLabel" end}
local authoredCard={FindFirstChild=function(_,name) if name=="Equipped" then return authored end end}
indicators.UpdateBadge(authoredCard, unit, equipped); assert(authored.Visible and authored.Text=="EQUIPPED")
indicators.UpdateBadge(authoredCard, unit, {}); assert(not authored.Visible and authored.Text=="EQUIPPED")
print("Unit indicators follow owned instance IDs, equipped slots and current traits")
