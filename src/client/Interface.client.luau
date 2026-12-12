--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ui = script.Parent:WaitForChild("UI")
local FlightHud = require(ui.FlightHud)
local SpawnMenu = require(ui.SpawnMenu)
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "AircraftInterface"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local updateHud = FlightHud.new(gui)
local menu = SpawnMenu.new(gui)
local aircraftName = tostring(player.UserId)
local spawnInAir = false
local pending = false
local awaitingAircraftUntil: number? = nil
local rejection = ""
local resultRemote: RemoteEvent? = nil
local resultConnection: RBXScriptConnection? = nil

type AircraftData = {
	Id: string,
	DisplayName: string,
	Faction: string,
	SpawnCost: number,
}
local dataCache: { [ModuleScript]: AircraftData } = {}

local function findAircraft(): Model?
	local folder = Workspace:FindFirstChild("Aircraft")
	local aircraft = folder and folder:FindFirstChild(aircraftName)
	return if aircraft and aircraft:IsA("Model") then aircraft else nil
end

local function findRemote(name: string): RemoteEvent?
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = folder and folder:FindFirstChild(name)
	return if remote and remote:IsA("RemoteEvent") then remote else nil
end

local function findAircraftData(team: string?): AircraftData?
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local data = shared and shared:FindFirstChild("Data")
	local roster = data and data:FindFirstChild("Aircraft")
	if not roster or not team then
		return nil
	end
	local selected: AircraftData? = nil
	for _, module in roster:GetChildren() do
		if module:IsA("ModuleScript") then
			local entry = dataCache[module]
			if not entry then
				entry = require(module) :: AircraftData
				dataCache[module] = entry
			end
			if entry.Faction == team and (not selected or entry.Id < selected.Id) then
				selected = entry
			end
		end
	end
	return selected
end

local function bindSpawnResult()
	local remote = findRemote("SpawnResult")
	if remote == resultRemote then
		return
	end
	if resultConnection then
		resultConnection:Disconnect()
	end
	resultRemote = remote
	resultConnection = nil
	pending = false
	if remote then
		resultConnection = remote.OnClientEvent:Connect(function(ok: boolean, reason: string?)
			if not pending then
				return
			end
			pending = false
			if ok then
				awaitingAircraftUntil = os.clock() + 10
			else
				rejection = if reason and reason ~= "" then reason else "Spawn request declined."
			end
		end)
	end
end

local function readSpawnOptions()
	local team = if player.Team then player.Team.Name else nil
	local spAttribute = player:GetAttribute("SP")
	local sp = if typeof(spAttribute) == "number" then spAttribute else nil
	return team, sp, findAircraftData(team), findRemote("RequestSpawn")
end

menu.Point.Activated:Connect(function()
	spawnInAir = not spawnInAir
end)

menu.Submit.Activated:Connect(function()
	bindSpawnResult()
	local _, sp, plane, request = readSpawnOptions()
	if pending or awaitingAircraftUntil or findAircraft() or not plane or not request or not resultRemote then
		return
	end
	if sp ~= nil and sp < plane.SpawnCost then
		return
	end

	rejection = ""
	pending = true
	-- M1 uses the first loadout. The server validates the request and owns spawning.
	request:FireServer(plane.Id, 1, if spawnInAir then "Base_Air" else "Base")
end)

while gui.Parent do
	bindSpawnResult()
	local aircraft = findAircraft()
	updateHud(aircraft)
	if aircraft then
		awaitingAircraftUntil = nil
		rejection = ""
	elseif awaitingAircraftUntil and os.clock() >= awaitingAircraftUntil then
		awaitingAircraftUntil = nil
		rejection = "Aircraft did not appear. Try spawning again."
	end

	local team, sp, plane, request = readSpawnOptions()
	local message = rejection
	if pending then
		message = "Waiting for spawn result…"
	elseif awaitingAircraftUntil then
		message = "Waiting for aircraft…"
	elseif not team then
		message = "Waiting for team assignment…"
	elseif not plane then
		message = "Waiting for your team's aircraft data…"
	elseif not request or not resultRemote then
		message = "Waiting for server spawning…"
	elseif sp ~= nil and sp < plane.SpawnCost then
		message = "Not enough spawn points."
	end

	local ready = aircraft == nil
		and not pending
		and not awaitingAircraftUntil
		and plane ~= nil
		and request ~= nil
		and resultRemote ~= nil
		and (sp == nil or sp >= plane.SpawnCost)
	menu.Point.Text = if spawnInAir then "Spawn point: base air" else "Spawn point: base runway"
	menu.Update(
		aircraft == nil,
		team,
		sp,
		if plane then plane.DisplayName else nil,
		if plane then plane.SpawnCost else nil,
		message,
		ready
	)
	task.wait(0.1)
end
