local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local Config = require(ReplicatedStorage.Shared.Config)
local Aircraft = require(script.Parent.Aircraft)

Players.CharacterAutoLoads = false -- players exist only as aircraft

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
for _, name in { "RequestSpawn", "SpawnResult", "Notify", "Crash" } do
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

local function smallestTeam(): Team
	local best: Team? = nil
	for name in Config.Factions do
		local team = Teams[name] :: Team
		if not best or #team:GetPlayers() < #best:GetPlayers() then
			best = team
		end
	end
	return best :: Team
end

local function onPlayerAdded(player: Player)
	player.Team = smallestTeam()
	player:SetAttribute("SP", Config.StartingSP)
	player:SetAttribute("Kills", 0)
	player:SetAttribute("Deaths", 0)
	player:SetAttribute("Captures", 0)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

Aircraft.init(remotes)
