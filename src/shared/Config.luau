-- Shared game constants (readable by server and client). See docs/DESIGN.md.
return {
	GameName = "Joc cu Avioane",

	Factions = {
		NATO = { DisplayName = "NATO", Color = Color3.fromRGB(60, 120, 220) },
		BRICS = { DisplayName = "BRICS", Color = Color3.fromRGB(210, 60, 60) },
	},

	WorldScale = 1, -- studs per real metre for gameplay distances/speeds
	ModelScale = 1 / 0.28, -- studs per real metre for model size
	SeaLevel = 0, -- Y (studs) of the ocean surface; below it an aircraft is destroyed

	StartingTickets = 1000,
	StartingSP = 300,
	MaxMissileRange = 15000, -- m, caps long-range missiles

	CaptureMaxAltitude = 150, -- m above ground
	AAMinDetectAltitude = 50, -- m, AA can't see below this

	NukeIslandsRequired = 3,
	NukeSpawnCost = 3000, -- SP
	NukeCooldown = 600, -- s after a detonation
	NukeBlastRadius = 3000, -- m
}
