return function(registry)
	
	local enemyType = registry.Cmdr.Util.MakeEnumType("enemyName", 
		{
			"Risen", "Smite", "Mutant King", "Khaled", "Sprinter", "Hinged", "Tankster", "Camoflauger", "Camo Samurai",
			"Camo Warrior", "Bulger", "Chained", "Carrier", "Crate", "Protector", "Trojan Horse", "Ambush", "Charger",
			"Pawn", "Knight",  "KnightOld", "Rookie", "Imposter", "SUFFER", "FallenKing", "Armored", "ArmoredBoss", "Andre", "ABANDONED", "Glow Spike", "RadioactiveTDX",
			"SkibidiToilet", "JackoBot", "Weak"
		}
	)
	registry:RegisterType("enemy", enemyType)
end