return {
	Name = "giveCash";
	Aliases = {"gC"};
	Description = "Gives a specified amount of cash to a player.";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "player";
			Name = "Target";
			Description = "Name of player to give cash.";
		},
		{
			Type = "number";
			Name = "Cash";
			Description = "Amount of cash to give.";
		},
	};
}