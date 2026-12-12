--!strict
return {
	Id = "Su35S",
	DisplayName = "Su-35S Flanker",
	Country = "Russia",
	Faction = "BRICS",
	Class = "Fighter",
	SpawnCost = 300,
	Health = 100,

	EmptyMass = 19000,
	MaxTakeoffMass = 34500,
	MaxThrust = 284393,
	DryThrust = 172597,
	WingArea = 62.2,
	MaxSpeed = 667,
	-- Reference settings for the flight model. Actual values depend on configuration.
	StallSpeed = 70,
	MaxG = 9,
	RollRate = 200,
	Ceiling = 18000,
	FuelTime = 900,

	Guns = { { Weapon = "GSh301", Ammo = 150 } },
	Countermeasures = { Flares = 30, Chaff = 30 },
	Loadouts = {
		{ Name = "Air superiority", Pylons = { "R73", "R73", "R73", "R73" } },
	},
}
