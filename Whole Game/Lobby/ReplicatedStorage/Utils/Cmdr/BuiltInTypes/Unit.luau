return function(registry)
	
	local unitType = registry.Cmdr.Util.MakeEnumType("unitName", 
		{
			"Racecar", "Jeep", "Truck", "Construction", "Corporate Demise", "Corporate Council", "Corporate Galactic"
		}
	)
	
	registry:RegisterType("unit", unitType)
end