local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")
local Data = require(RS.Shared.Systems.Data)
local player = Players.LocalPlayer
local remotes = RS:WaitForChild("Remotes")
local gui = Instance.new("ScreenGui")
gui.Name = "AircraftInterface"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local menu = require(script.Parent.UI.SpawnMenu).new(gui)
local hud = require(script.Parent.UI.FlightHud).new(gui)
local toggle = menu.Point:Clone()
toggle.Size = UDim2.fromOffset(180, 42)
toggle.Position = UDim2.new(0, 20, 1, -70)
toggle.Parent = gui
local open = false
local index = 1
local message = ""
local pending = false
local roster = {}
for _, spec in Data.Aircraft do
	table.insert(roster, spec)
end
table.sort(roster, function(a, b)
	return a.DisplayName < b.DisplayName
end)
local function choices(team)
	local items = {}
	for _, spec in roster do
		if spec.Faction == team then
			table.insert(items, spec)
		end
	end
	return items
end
local function teamLabel(name)
	local names = {}
	for _, spec in choices(name) do
		table.insert(names, spec.Id)
	end
	return name .. "  ·  " .. #Teams[name]:GetPlayers() .. " pilots  ·  " .. table.concat(names, " / ")
end
toggle.Activated:Connect(function()
	open = not open
	message = ""
end)
menu.Point.Activated:Connect(function()
	if not player.Team then
		remotes.ChooseTeam:FireServer("NATO")
		return
	end
	local n = #choices(player.Team.Name)
	if n > 0 then
		index = index % n + 1
	end
end)
menu.Submit.Activated:Connect(function()
	if not player.Team then
		remotes.ChooseTeam:FireServer("BRICS")
		return
	end
	local spec = choices(player.Team.Name)[index]
	if spec and not pending then
		pending = true
		remotes.RequestSpawn:FireServer(spec.Id, 1, "Base")
	end
end)
remotes.Notify.OnClientEvent:Connect(function(_, reason)
	message = reason
end)
remotes.SpawnResult.OnClientEvent:Connect(function(ok, reason)
	pending = false
	message = reason or ""
	if ok then
		open = false
	end
end)
local Controls = require(script.Parent.Systems.Controls)
local function marker(symbol)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromOffset(28, 28)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.TextColor3 = Color3.fromRGB(180, 245, 210)
	label.TextStrokeTransparency = 0.3
	label.TextSize = 23
	label.Text = symbol
	label.Parent = gui
	return label
end
local aim, nose = marker("○"), marker("+")
game:GetService("RunService").RenderStepped:Connect(function()
	local plane = workspace.Aircraft:FindFirstChild(tostring(player.UserId))
	local body = plane and plane.PrimaryPart
	for label, direction in { [aim] = Controls.direction(), [nose] = body and body.CFrame.LookVector or Vector3.zAxis } do
		label.Visible = false
		if body and plane:GetAttribute("Pilot") == player.UserId then
			local p, visible = workspace.CurrentCamera:WorldToScreenPoint(body.Position + direction * 3000)
			label.Visible = visible
			label.Position = UDim2.fromOffset(p.X, p.Y)
		end
	end
end)
local radar = require(script.Parent.UI.Radar).new(gui)
local contacts = {}
remotes.Contacts.OnClientEvent:Connect(function(update)
	contacts = update
end)
while gui.Parent do
	local team = player.Team
	local model = workspace.Aircraft:FindFirstChild(tostring(player.UserId))
	local flying = model and model:GetAttribute("Pilot") == player.UserId
	hud(if flying then model else nil)
	radar(if flying then model else nil, contacts)
	toggle.Visible = team ~= nil and not flying
	toggle.Text = if model then "Aircraft on apron · E" elseif open then "Close hangar" else "Open hangar"
	local spec = team and choices(team.Name)[index]
	menu.Heading.Text = if team then "Hangar" else "Choose your team"
	menu.Update(
		not team or (open and not model),
		team and team.Name,
		player:GetAttribute("SP"),
		spec and spec.DisplayName,
		spec and spec.SpawnCost,
		message,
		not pending
	)
	menu.Point.Text = if team then "Next aircraft" else teamLabel("NATO")
	menu.Submit.Text = if team then "Call aircraft to apron" else teamLabel("BRICS")
	if not team then
		menu.Aircraft.Text = "Select a base to deploy on foot"
	elseif spec then
		menu.Aircraft.Text = spec.DisplayName .. "  ·  " .. spec.Class .. "  ·  " .. spec.SpawnCost .. " SP"
		if message == "" then
			menu.Status.Text = spec.Loadouts[1].Name
		end
	end
	task.wait(0.15)
end
