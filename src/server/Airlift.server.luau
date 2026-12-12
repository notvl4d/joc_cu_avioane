-- Land at a neutral airfield to secure it. Deliver supplies from the home apron to an allied field.
local players = game:GetService("Players")
local rs = game:GetService("ReplicatedStorage")
local fleet = workspace:WaitForChild("Aircraft")
local map = workspace:WaitForChild("Map")
local events = rs:WaitForChild("Remotes")
local progress = {}
while task.wait(1) do
	for _, island in map.Islands:GetChildren() do
		if not island:GetAttribute("IsAirfield") then
			continue
		end
		local zone = island:FindFirstChild("CaptureZone")
		if not zone then
			continue
		end
		local pilots = {}
		local teams = {}
		for _, a in fleet:GetChildren() do
			local p = players:GetPlayerByUserId(a:GetAttribute("Pilot") or 0)
			local body = a.PrimaryPart
			if not p or not p.Team or not body or (a:GetAttribute("Airspeed") or 0) > 7 then
				continue
			end
			if
				(Vector2.new(body.Position.X, body.Position.Z) - Vector2.new(zone.Position.X, zone.Position.Z)).Magnitude
				> math.max(zone.Size.Y, zone.Size.Z) / 2
			then
				continue
			end
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { a, p.Character }
			if not workspace:Raycast(body.Position, -Vector3.yAxis * (a:GetExtentsSize().Y + 3), params) then
				continue
			end
			pilots[p] = a
			teams[p.Team.Name] = true
		end
		local team = next(teams)
		if not team or next(teams, team) then
			progress[island] = nil
			continue
		end
		if island:GetAttribute("Owner") ~= team then
			local state = progress[island]
			if not state or state.team ~= team then
				state = { team = team, ticks = 0 }
				progress[island] = state
			end
			state.ticks += 1
			island:SetAttribute("CaptureProgress", (if team == "NATO" then 1 else -1) * state.ticks * 10)
			if state.ticks < 10 then
				continue
			end
			island:SetAttribute("Owner", team)
			progress[island] = nil
		end
		for p, a in pilots do
			if a:GetAttribute("AircraftId") == "C130" and not a:GetAttribute("Delivered") then
				a:SetAttribute("Delivered", true)
				p:SetAttribute("SP", p:GetAttribute("SP") + 100)
				events.Notify:FireClient(p, "Info", "Supplies delivered at " .. island.Name .. " · +100 SP")
			end
		end
	end
	for _, a in fleet:GetChildren() do
		if not a:GetAttribute("Delivered") or not a.PrimaryPart or (a:GetAttribute("Airspeed") or 0) > 5 then
			continue
		end
		local base = map.Bases:FindFirstChild(a:GetAttribute("Team"))
		local foot = base and base.Spawns:FindFirstChild("Foot")
		if foot and (foot.Position - a.PrimaryPart.Position).Magnitude < 150 then
			a:SetAttribute("Delivered", false)
		end
	end
end
