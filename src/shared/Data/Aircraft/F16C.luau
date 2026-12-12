--!strict
return {
	Id = "F16C",
	DisplayName = "F-16C Fighting Falcon",
	Country = "USA",
	Faction = "NATO",
	Class = "Fighter",
	SpawnCost = 300,
	Health = 100,

	EmptyMass = 8570,
	MaxTakeoffMass = 19200,
	MaxThrust = 129000,
	DryThrust = 76300,
	WingArea = 27.87,
	MaxSpeed = 590,
	-- Reference settings for the flight model. Actual values depend on configuration.
	StallSpeed = 62,
	MaxG = 9,
	RollRate = 270,
	Ceiling = 15240,
	FuelTime = 900,

	Guns = { { Weapon = "M61A1", Ammo = 511 } },
	Countermeasures = { Flares = 30, Chaff = 30 },
	Loadouts = {
		{ Name = "Air superiority", Pylons = { "AIM9X", "AIM9X" } },
	},
}
