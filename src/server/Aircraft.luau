-- Server-owned hangar, boarding and aircraft lifecycle.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FlightOps = require(script.Parent.FlightOps)
local Engine = require(script.Parent.Engine)
local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(ReplicatedStorage.Shared.Systems.Data)

local WS = Config.WorldScale
local SPAWN_CLEARANCE = 100 -- studs: a runway spot is busy if another aircraft is this close
local MAX_SPEED_FACTOR = 2 -- dives can exceed MaxSpeed; anything past this is a teleport/speed hack

type Active = { model: Model, body: BasePart, spec: any, lastPos: Vector3, lastTime: number }

local Aircraft = {}
local active: { [Player]: Active } = {}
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
				local hub = d:GetAttribute("Hub")
				if typeof(hub) == "Vector3" then
					local rotor = Instance.new("Motor6D")
					rotor.Name = "PropellerMotor"
					rotor.Part0 = body
					rotor.Part1 = d
					rotor.C0 = CFrame.new(hub)
					rotor.C1 = d.CFrame:ToObjectSpace(body.CFrame * rotor.C0)
					rotor.Parent = d
					continue
				end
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
	if spawnName ~= "Base" then
		return nil, "Choose base parking"
	end
	local pads = spawnParts(team, "Parking")
	table.sort(pads, function(a, b)
		local foot = spawnParts(team, "Foot")[1]
		if foot then
			return (a.Position - foot.Position).Magnitude < (b.Position - foot.Position).Magnitude
		end
		return a.Position.X < b.Position.X
	end)
	for _, p in pads do
		if isFree(p.Position) then
			return CFrame.lookAlong(p.Position, flatLook(p)), true
		end
	end
	return nil, "No parking stand available"
end

function Aircraft.destroy(player: Player, reason: string?, countDeath: boolean)
	local a = active[player]
	if not a then
		return
	end
	active[player] = nil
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
	local seated = a.model:GetAttribute("Pilot") == player.UserId
	if seated and player.Character then
		local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Sit = false
		end
	end
	a.model:Destroy()
	if seated and countDeath and player.Parent then
		task.spawn(function()
			player:LoadCharacterAsync()
		end)
	end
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
	if active[player] then
		return fail("You are already flying")
	end
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return fail("Wait for your pilot")
	end
	local cost = spec.SpawnCost
	if (player:GetAttribute("SP") or 0) < cost then
		return fail("Insufficient SP")
	end

	local pivot, onGroundOrReason = chooseSpawn(spec.Faction, spawnName)
	if not pivot then
		return fail(onGroundOrReason :: string)
	end

	local model = build(spec)
	model.Name = tostring(player.UserId)
	model:SetAttribute("AircraftId", spec.Id)
	model:SetAttribute("Team", spec.Faction)
	model:SetAttribute("Health", spec.Health)
	model:SetAttribute("Pilot", 0)
	model:PivotTo(pivot)
	if onGroundOrReason == true then -- sit the wheels on the runway
		local box, size = model:GetBoundingBox()
		model:PivotTo(model:GetPivot() + Vector3.new(0, pivot.Y - (box.Y - size.Y / 2) + 0.5, 0))
	end
	FlightOps.register(player, model, spec)
	Engine.install(model, spec)
	require(script.Parent.Dogfight).install(player, model, spec, loadoutIndex)
	model.Parent = folder

	local body = model.PrimaryPart :: BasePart
	body.Anchored = true
	local cockpit = body:FindFirstChild("Cockpit")
	local seat = Instance.new("Seat")
	seat.Name = "PilotSeat"
	seat.Size = Vector3.new(2, 1, 2)
	seat.Transparency = 1
	seat.CanCollide = false
	seat.CanTouch = false
	seat.Massless = true
	seat.CFrame = if cockpit then cockpit.WorldCFrame else body.CFrame
	seat.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = seat
	weld.Parent = seat
	local entry = Instance.new("Attachment")
	entry.Position = Vector3.new(body.Size.X * 0.5 + 3, -body.Size.Y * 0.35, -model:GetExtentsSize().Z * 0.22)
	entry.Parent = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Board aircraft"
	prompt.ObjectText = spec.DisplayName
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 18
	prompt.Parent = entry
	prompt.Triggered:Connect(function(visitor)
		local avatar = visitor.Character
		local pilot = avatar and avatar:FindFirstChildOfClass("Humanoid")
		local root = avatar and avatar:FindFirstChild("HumanoidRootPart")
		if
			visitor ~= player
			or not pilot
			or pilot.Health <= 0
			or not root
			or seat.Occupant
			or (root.Position - entry.WorldPosition).Magnitude > 20
		then
			return
		end
		seat:Sit(pilot)
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if not model.Parent then
			return
		end
		local occupant = seat.Occupant
		if occupant and occupant.Parent == player.Character then
			prompt.Enabled = false
			body.Anchored = true
			model:SetAttribute("Pilot", player.UserId)
		elseif not occupant then
			local wasFlying = model:GetAttribute("Pilot") == player.UserId
			model:SetAttribute("Pilot", 0)
			if wasFlying and (model:GetAttribute("Airspeed") or 0) > 6 then
				Aircraft.destroy(player, "Ejected", false)
				return
			end
			body.Anchored = true
			prompt.Enabled = true
			if wasFlying and player.Character then
				player.Character:PivotTo(entry.WorldCFrame * CFrame.new(5, 2, 0))
			end
		end
	end)
	player:SetAttribute("SP", player:GetAttribute("SP") - cost)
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
	FlightOps.init(remotes)
	remotes.LeaveAircraft.OnServerEvent:Connect(function(player)
		local a = active[player]
		if not a or a.model:GetAttribute("Pilot") ~= player.UserId or (a.model:GetAttribute("Airspeed") or 0) > 6 then
			return
		end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { a.model, player.Character }
		if workspace:Raycast(a.body.Position, -Vector3.yAxis * (a.model:GetExtentsSize().Y + 3), params) then
			local pilot = a.model.PilotSeat.Occupant
			if pilot then
				pilot.Sit = false
			end
		end
	end)
	remotes.ReturnAircraft.OnServerEvent:Connect(function(player)
		local a = active[player]
		if not a or a.model:GetAttribute("Pilot") ~= 0 or not a.body.Anchored then
			return
		end
		active[player] = nil
		a.model:Destroy()
	end)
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
