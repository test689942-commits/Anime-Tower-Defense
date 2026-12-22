local progression=assert(loadstring(SOURCE))()
local expected={
	Powerful={"Rare",2800,40,1.10,nil,nil}, Swift={"Rare",2450,35,nil,nil,1.08}, Range={"Rare",1750,25,nil,1.15,nil},
	Adept={"Legendary",625,25,1.15,1.10,nil}, Radiant={"Legendary",500,20,nil,nil,nil}, Lighting={"Legendary",500,20,nil,nil,1.15},
	Ascension={"Legendary",500,20,nil,nil,1.20}, Fortune={"Legendary",375,15,nil,nil,nil},
	Ethereal={"Mythic",125,25,1.30,1.15,nil}, Celestial={"Mythic",100,20,1.25,nil,nil}, Golden={"Mythic",100,20,nil,nil,nil},
	Astral={"Mythic",75,15,1.30,nil,1.20}, Aurora={"Mythic",50,10,1.20,1.25,nil}, Xenith={"Mythic",50,10,2,1.50,1.50},
}
local totals={Rare=0,Legendary=0,Mythic=0}; local conditional={Rare=0,Legendary=0,Mythic=0}; local seen={}; local total=0
for _,id in ipairs(progression.TraitOrder) do
	assert(not seen[id]); seen[id]=true
	local t=progression.Traits[id]; local e=assert(expected[id]); assert(t.Rarity==e[1] and t.Weight==e[2] and t.TierChance==e[3])
	assert(t.Damage==e[4] and t.Range==e[5] and t.AttackSpeed==e[6] and t.Description and t.DisplayName)
	totals[t.Rarity]+=t.Weight; conditional[t.Rarity]+=t.TierChance; total+=t.Weight
end
for id in pairs(expected) do assert(seen[id]) end
assert(total==10000 and totals.Rare==7000 and totals.Legendary==2500 and totals.Mythic==500)
assert(conditional.Rare==100 and conditional.Legendary==100 and conditional.Mythic==100)
assert(progression.Traits.Range.DisplayName=="Rang" and progression.Traits.Adept.DisplayName=="Adapt")
assert(progression.Traits.Lighting.DisplayName=="Lightning" and progression.Traits.Ascension.DisplayName=="Acceleration")
assert(progression.Traits.Radiant.BossDamage==1.20 and progression.Traits.Celestial.CriticalChanceBonus==0.15)
assert(progression.Traits.Fortune.CoinGeneration==1.20 and progression.Traits.Golden.CoinGeneration==1.35 and progression.Traits.Xenith.MaxPlacements==1)
assert(progression.Traits.Warrior and progression.Traits.Hunter and not progression.Traits.Warrior.Weight)
local function stats(trait) return progression.EffectiveStats({Trait=trait,Level=1,Stats={Damage=100,Range=20,SPA=3}}) end
local x=stats("Xenith"); assert(x.Damage==200 and x.Range==30 and x.SPA==2)
local s=stats("Swift"); assert(s.Damage==100 and s.Range==20 and s.SPA==2.78)
local r=stats("Radiant"); assert(r.Damage==100 and r.Range==20 and r.SPA==3)
local legacy=stats("Warrior"); assert(legacy.Damage==110)
print("Trait weights, rarity totals, mappings and stat effects match the requested balance")
