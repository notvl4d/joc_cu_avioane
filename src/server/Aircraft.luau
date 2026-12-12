-- Spawning, building and destroying player aircraft. The pilot's client simulates flight (network owner);
-- the server checks that movement stays physically possible.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(ReplicatedStorage.Shared.Systems.Data)

local WS = Config.WorldScale
local SPAWN_CLEARANCE = 100 -- studs: a runway spot is busy if another aircraft is this close
local MAX_SPEED_FACTOR = 2 -- dives can exceed MaxSpeed; anything past this is a teleport/speed hack
local FALLBACK_AIR_SPAWN_ALTITUDE = 1000 -- m, used when the map has no "Air" spawn part

type Active = { model: Model, body: BasePart, spec: any, lastPos: Vector3, lastTime: number }

local Aircraft = {}
local active: { [Player]: Active } = {}
local spawning: { [Player]: boolean } = {}
local remotes: Folder

local folder = Instance.new("Folder")
folder.Name = "Aircraft"
folder.Parent = workspace

local function asset(kind: string, name: string): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local group = assets and assets:FindFirstChild(kind)
	return group and group:FindFirstChild(name)
end

local function placeholder(spec): Model
	local model = Instance.new("Model")
	local color = Config.Factions[spec.Faction].Color
	local function part(name: string, size: Vector3, offset: CFrame)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = offset
		p.Color = color
		p.Parent = model
	end
	part("Body", Vector3.new(6, 4, 40), CFrame.identity)
	part("Wing", Vector3.new(36, 1, 10), CFrame.new(0, 0, 2))
	part("Fin", Vector3.new(1, 8, 6), CFrame.new(0, 5, 17))
	return model
end

local function build(spec): Model
	local source = asset("Aircraft", spec.Id)
	local model = if source and source:FindFirstChild("Body") then source:Clone() :: Model else placeholder(spec)
	local body = model:FindFirstChild("Body") :: BasePart
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy() -- free models can hide backdoor scripts
		elseif d:IsA("BasePart") then
			d.Anchored = false
			if d ~= body then
				d.CanCollide = false
				d.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = body
				weld.Part1 = d
				weld.Parent = d
			end
		end
	end
	body.CanCollide = true
	model.PrimaryPart = body
	model.WorldPivot = body.CFrame
	return model
end

local function spawnParts(team: string, kind: string): { BasePart }
	local parts = {}
	local map = workspace:FindFirstChild("Map")
	local bases = map and map:FindFirstChild("Bases")
	local base = bases and bases:FindFirstChild(team)
	local spawns = base and base:FindFirstChild("Spawns")
	if spawns then
		for _, p in spawns:GetChildren() do
			if p:IsA("BasePart") and p.Name == kind then
				table.insert(parts, p)
			end
		end
	end
	return parts
end

local function flatLook(part: BasePart): Vector3
	local look = Vector3.new(part.CFrame.LookVector.X, 0, part.CFrame.LookVector.Z)
	return if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
end

local function isFree(position: Vector3): boolean
	for _, a in active do
		if (a.body.Position - position).Magnitude < SPAWN_CLEARANCE then
			return false
		end
	end
	return true
end

-- Returns the spawn CFrame and whether it's on the ground, or nil and a reason.
local function chooseSpawn(team: string, spawnName: string): (CFrame?, boolean | string)
	if spawnName == "Base" or spawnName == "Base_Helipad" then
		for _, p in spawnParts(team, if spawnName == "Base" then "Runway" else "Helipad") do
			local top = p.CFrame:PointToWorldSpace(Vector3.new(0, p.Size.Y / 2, 0))
			if isFree(top) then
				return CFrame.lookAlong(top, flatLook(p)), true
			end
		end
	elseif spawnName ~= "Base_Air" then
		return nil, "Island spawns aren't available yet"
	end
	-- Air spawn: also the fallback when runways are full or the map is missing.
	local air = spawnParts(team, "Air")[1]
	local scatter = Vector3.new(math.random(-200, 200), 0, math.random(-200, 200))
	local position = (if air then air.Position else Vector3.new(0, FALLBACK_AIR_SPAWN_ALTITUDE * WS, 0)) + scatter
	return CFrame.lookAlong(position, if air then flatLook(air) else Vector3.new(0, 0, -1)), false
end

function Aircraft.destroy(player: Player, reason: string?, countDeath: boolean)
	local a = active[player]
	if not a then
		return
	end
	active[player] = nil
	if player.ReplicationFocus == a.body then
		player.ReplicationFocus = nil
	end
	local position = a.body.Position
	local effect = asset("Effects", "Explosion")
	if effect and effect:IsA("PVInstance") then
		local e = effect:Clone()
		e:PivotTo(CFrame.new(position))
		e.Parent = workspace
		Debris:AddItem(e, 10)
	else
		local e = Instance.new("Explosion")
		e.Position = position
		e.BlastRadius = 30
		e.BlastPressure = 0
		e.DestroyJointRadiusPercent = 0
		e.Parent = workspace
	end
	a.model:Destroy()
	if countDeath then
		player:SetAttribute("Deaths", (player:GetAttribute("Deaths") or 0) + 1)
		remotes.Notify:FireClient(player, "Death", reason or "Destroyed")
	end
end

local function onRequestSpawn(player: Player, aircraftId: any, loadoutIndex: any, spawnName: any)
	local function fail(reason: string)
		remotes.SpawnResult:FireClient(player, false, reason)
	end
	if typeof(aircraftId) ~= "string" or typeof(loadoutIndex) ~= "number" or typeof(spawnName) ~= "string" then
		return fail("Bad request")
	end
	local spec = Data.Aircraft[aircraftId]
	if not spec then
		return fail("Unknown aircraft")
	end
	if not player.Team or spec.Faction ~= player.Team.Name then
		return fail("That aircraft belongs to the other faction")
	end
	if
		loadoutIndex ~= math.floor(loadoutIndex)
		or loadoutIndex < 1
		or loadoutIndex > math.max(#(spec.Loadouts or {}), 1)
	then
		return fail("Unknown loadout")
	end
	if active[player] or spawning[player] then
		return fail("You are already flying")
	end
	-- shortcut: SP isn't charged yet because nothing earns SP until M2; charge spec.SpawnCost then.

	local pivot, onGroundOrReason = chooseSpawn(spec.Faction, spawnName)
	if not pivot then
		return fail(onGroundOrReason :: string)
	end

	-- The pilot's client runs the physics, so the runway must exist there before the plane does.
	spawning[player] = true
	pcall(player.RequestStreamAroundAsync, player, pivot.Position, 10)
	spawning[player] = nil
	if not player.Parent then
		return
	end

	local model = build(spec)
	model.Name = tostring(player.UserId)
	model:SetAttribute("AircraftId", spec.Id)
	model:SetAttribute("Team", spec.Faction)
	model:SetAttribute("Health", spec.Health)
	model:SetAttribute("Pilot", player.UserId)
	model:PivotTo(pivot)
	if onGroundOrReason == true then -- sit the wheels on the runway
		local box, size = model:GetBoundingBox()
		model:PivotTo(model:GetPivot() + Vector3.new(0, pivot.Y - (box.Y - size.Y / 2) + 0.5, 0))
	end
	-- Players have no character, so streaming must be pointed at the plane or the pilot never receives it.
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	model.Parent = folder
	model:AddPersistentPlayer(player)

	local body = model.PrimaryPart :: BasePart
	if onGroundOrReason == false then
		body.AssemblyLinearVelocity = pivot.LookVector * spec.StallSpeed * 2 * WS
	end
	body:SetNetworkOwner(player)
	player.ReplicationFocus = body
	active[player] = { model = model, body = body, spec = spec, lastPos = body.Position, lastTime = os.clock() }
	remotes.SpawnResult:FireClient(player, true)
end

local function watchdog()
	local now = os.clock()
	for player, a in active do
		local position = a.body.Position
		local elapsed = now - a.lastTime
		if not a.body:IsDescendantOf(workspace) then
			Aircraft.destroy(player, "Destroyed", true)
		elseif position.Y < Config.SeaLevel then
			Aircraft.destroy(player, "Crashed into the sea", true)
		elseif (a.model:GetAttribute("Health") or 0) <= 0 then
			Aircraft.destroy(player, "Shot down", true)
		elseif elapsed >= 0.5 then
			local allowed = a.spec.MaxSpeed * MAX_SPEED_FACTOR * elapsed * WS + 50
			if (position - a.lastPos).Magnitude > allowed then
				Aircraft.destroy(player, "Invalid movement", true)
			else
				a.lastPos = position
				a.lastTime = now
			end
		end
	end
end

function Aircraft.init(remoteFolder: Folder)
	remotes = remoteFolder
	remotes.RequestSpawn.OnServerEvent:Connect(onRequestSpawn)
	remotes.Crash.OnServerEvent:Connect(function(player)
		Aircraft.destroy(player, "Crashed", true) -- the client only reports its own crash, so trusting it is safe
	end)
	Players.PlayerRemoving:Connect(function(player)
		Aircraft.destroy(player, nil, false)
	end)

	local sinceCheck = 0
	RunService.Heartbeat:Connect(function(dt)
		sinceCheck += dt
		if sinceCheck >= 0.25 then
			sinceCheck = 0
			watchdog()
		end
	end)
end

return Aircraft
