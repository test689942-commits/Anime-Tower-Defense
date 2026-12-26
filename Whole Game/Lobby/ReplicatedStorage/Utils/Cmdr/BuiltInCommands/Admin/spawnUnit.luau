return {
	Name = "spawnUnit";
	Aliases = {"sU"};
	Description = "Spawn any unit.";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "unit";
			Name = "unitName";
			Description = "Name of unit to spawn.";
			Default = 1;
		},
		{
			Type = "number";
			Name = "Amount";
			Description = "Amount of units to spawn.";
			Optional = true;
		},
	};
}