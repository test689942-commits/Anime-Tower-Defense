return {
	Name = "tower_limit_off";
	Aliases = {"tlo"};
	Description = "This command allows the specified player to place an unlimited amount of towers.";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "player";
			Name = "Target";
			Description = "The player who will be allowed to place an unlimited amount of towers.";
		},
	};
}