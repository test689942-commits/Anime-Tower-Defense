return {
	Name = "spawnEnemy";
	Aliases = {"sE"};
	Description = "Spawn any enemy.";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "enemy";
			Name = "enemyName";
			Description = "Name of enemy to spawn.";
			Default = 1;
		},
		{
			Type = "number";
			Name = "amount";
			Description = "Amount of enemies to spawn.";
			Optional = true;
		},
	};
}