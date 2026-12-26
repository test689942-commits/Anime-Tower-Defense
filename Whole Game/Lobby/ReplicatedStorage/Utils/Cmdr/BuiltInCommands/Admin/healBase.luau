return {
	Name = "setBase";
	Aliases = {"sB"};
	Description = "Sets the base's health to the EXACT value. (Dosent add)";
	Group = "DefaultAdmin";
	Args = {
		{
			Type = "number";
			Name = "Health";
			Description = "The new health value for the base.";
		},
	};
}