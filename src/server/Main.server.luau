local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local Config = require(ReplicatedStorage.Shared.Config)
local Aircraft = require(script.Parent.Aircraft)

Players.CharacterAutoLoads = false

for name, faction in Config.Factions do
	if not Teams:FindFirstChild(name) then
		local team = Instance.new("Team")
		team.Name = name
		team.TeamColor = BrickColor.new(faction.Color)
		team.AutoAssignable = false
		team.Parent = Teams
	end
end

-- Remotes from docs/DESIGN.md 7.6
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, name in
	{
		"RequestSpawn",
		"SpawnResult",
		"Notify",
		"Crash",
		"ChooseTeam",
		"LeaveAircraft",
		"ReturnAircraft",
		"FlightInput",
		"Fire",
		"SelectWeapon",
		"Countermeasure",
		"RequestLock",
		"Contacts",
	}
do
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
end
remotes.Parent = ReplicatedStorage

-- Match state from docs/DESIGN.md 7.5 (tickets and phases are driven in M3)
local matchState = Instance.new("Folder")
matchState.Name = "MatchState"
matchState:SetAttribute("Phase", "Playing")
for name in Config.Factions do
	matchState:SetAttribute(`Tickets_{name}`, Config.StartingTickets)
	matchState:SetAttribute(`NukeReady_{name}`, false)
end
matchState.Parent = ReplicatedStorage

remotes.ChooseTeam.OnServerEvent:Connect(function(player, name)
	if player.Team or type(name) ~= "string" or not Config.Factions[name] then
		return
	end
	local team = Teams[name]
	for _, other in Teams:GetTeams() do
		if other ~= team and #team:GetPlayers() > #other:GetPlayers() then
			remotes.Notify:FireClient(player, "Info", "That team is full. Choose the other base.")
			return
		end
	end
	player.Team = team
	player:LoadCharacterAsync()
end)

local function onPlayerAdded(player: Player)
	player.Neutral = true
	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not root or not humanoid or not player.Team then
			return
		end
		local map = workspace:FindFirstChild("Map")
		local bases = map and map:FindFirstChild("Bases")
		local base = bases and bases:FindFirstChild(player.Team.Name)
		local markers = base and base:FindFirstChild("Spawns")
		local marker = markers and markers:FindFirstChild("Foot")
		if marker then
			character:PivotTo(marker.CFrame + Vector3.yAxis * 4)
		end
		humanoid.Died:Once(function()
			Aircraft.destroy(player, nil, false)
			task.delay(2, function()
				if player.Parent and player.Character == character then
					player:LoadCharacterAsync()
				end
			end)
		end)
	end)
	player:SetAttribute("SP", Config.StartingSP)
	player:SetAttribute("Kills", 0)
	player:SetAttribute("Deaths", 0)
	player:SetAttribute("Captures", 0)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

require(script.Parent.Dogfight).init(remotes)
Aircraft.init(remotes)
