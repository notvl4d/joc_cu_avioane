-- Loads every data module in Shared/Data (one file per aircraft/weapon, see docs/DESIGN.md 7.2).
local DataFolder = script.Parent.Parent:FindFirstChild("Data")

local function load(name: string)
	local out = {}
	local folder = DataFolder and DataFolder:FindFirstChild(name)
	if folder then
		for _, module in folder:GetChildren() do
			if module:IsA("ModuleScript") then
				local ok, item = pcall(require, module)
				if ok and type(item) == "table" and item.Id then
					out[item.Id] = item
				else
					warn(`[Data] skipped invalid module {module:GetFullName()}`)
				end
			end
		end
	end
	return out
end

local Data = {
	Aircraft = load("Aircraft"),
	Weapons = load("Weapons"),
}

-- Generic jet with F-16-like numbers, for self-checks and testing.
function Data.testJet(faction: string)
	return {
		Id = `TestJet_{faction}`,
		DisplayName = "Test Jet",
		Country = "Test",
		Faction = faction,
		Class = "Fighter",
		SpawnCost = 0,
		Health = 100,
		EmptyMass = 8570,
		MaxTakeoffMass = 19200,
		MaxThrust = 129000,
		DryThrust = 76300,
		WingArea = 27.87,
		MaxSpeed = 590,
		StallSpeed = 62,
		MaxG = 9,
		RollRate = 270,
		Ceiling = 15240,
		FuelTime = 900,
		Guns = {},
		Countermeasures = { Flares = 0, Chaff = 0 },
		Loadouts = { { Name = "Clean", Pylons = {} } },
	}
end

-- shortcut: test jets fill in until real data files exist in Shared/Data/Aircraft; they vanish once any do.
if next(Data.Aircraft) == nil then
	for _, faction in { "NATO", "BRICS" } do
		local jet = Data.testJet(faction)
		Data.Aircraft[jet.Id] = jet
	end
end

return Data
