local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Systems = script.Parent:WaitForChild("Systems")
require(Systems.Flight)
require(Systems.Camera)

-- Studio-only: press P to spawn the first aircraft of your faction (stands in until the spawn menu exists).
if RunService:IsStudio() then
	local Data = require(ReplicatedStorage.Shared.Systems.Data)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remotes.SpawnResult.OnClientEvent:Connect(function(ok, reason)
		if not ok then
			warn("[Spawn]", reason)
		end
	end)
	remotes.Notify.OnClientEvent:Connect(function(kind, text)
		print(`[{kind}] {text}`)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		local team = Players.LocalPlayer.Team
		if processed or input.KeyCode ~= Enum.KeyCode.P or not team then
			return
		end
		local ids = {}
		for id, spec in Data.Aircraft do
			if spec.Faction == team.Name then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		if ids[1] then
			remotes.RequestSpawn:FireServer(ids[1], 1, "Base")
		end
	end)
end
