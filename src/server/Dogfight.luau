-- Arcade combat. The server owns contacts, inventory, hit tests and rewards.
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Dogfight = {}
local states = {}
local remotes
local function play(parent, name)
	local source = RS.Assets.Sounds:FindFirstChild(name)
	if source then
		local sound = source:Clone()
		sound.Parent = parent
		sound:Play()
		Debris:AddItem(sound, 8)
	end
end
local function visual(name, size, cf, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Neon
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Anchored = true
	p.Parent = workspace
	return p
end
local function contacts(s)
	local found = {}
	for player, target in states do
		local delta = target.body.Position - s.body.Position
		if
			target ~= s
			and target.model:GetAttribute("Pilot") ~= 0
			and delta.Magnitude < (if target.spec.Stealth then 1800 else 5400)
		then
			table.insert(found, { player = player, state = target, distance = delta.Magnitude })
		end
	end
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	return found
end
local function damage(s, target, amount)
	local hp = target.model:GetAttribute("Health")
	if hp <= 0 or target.player.Team == s.player.Team then
		return
	end
	target.model:SetAttribute("Health", math.max(0, hp - amount))
	if hp <= amount and s.player.Parent then
		s.player:SetAttribute("Kills", s.player:GetAttribute("Kills") + 1)
		s.player:SetAttribute("SP", s.player:GetAttribute("SP") + 100)
		remotes.Notify:FireAllClients("Kill", s.player.DisplayName .. " downed " .. target.player.DisplayName)
	end
end
local function count(s)
	local n = 0
	for _, store in s.stores do
		if store.id == s.selected then
			n += 1
		end
	end
	s.model:SetAttribute("SelectedWeapon", s.selected or "Gun")
	s.model:SetAttribute("SelectedWeaponCount", if s.selected then n else s.ammo)
end
function Dogfight.install(player, model, spec, index)
	local s = {
		model = model,
		body = model.Body,
		player = player,
		spec = spec,
		stores = {},
		ammo = spec.Guns[1] and spec.Guns[1].Ammo or 0,
		cooldowns = {},
	}
	states[player] = s
	model.Destroying:Once(function()
		if states[player] == s then
			states[player] = nil
		end
	end)
	for i, id in spec.Loadouts[index].Pylons do
		local mount = s.body:FindFirstChild("Pylon" .. i)
		if mount then
			local p = visual(id, Vector3.new(0.85, 0.85, 6), mount.WorldCFrame, Color3.fromRGB(193, 198, 200))
			p.Material = Enum.Material.Metal
			p.Anchored = false
			p.Massless = true
			p.Parent = model
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = s.body
			weld.Part1 = p
			weld.Parent = p
			s.stores[i] = { id = id, part = p }
			s.selected = s.selected or id
		end
	end
	for name, n in spec.Countermeasures do
		model:SetAttribute(name, n)
	end
	model:SetAttribute("LockState", "None")
	count(s)
end
local function active(player, action, delay)
	local s = states[player]
	if not s or s.model:GetAttribute("Pilot") ~= player.UserId or (s.model:GetAttribute("Health") or 0) <= 0 then
		return
	end
	local now = os.clock()
	if now < (s.cooldowns[action] or 0) then
		return
	end
	s.cooldowns[action] = now + delay
	return s
end
local function fireGun(s)
	if s.ammo <= 0 then
		return
	end
	s.ammo -= 1
	count(s)
	local muzzle = s.body:FindFirstChild("Gun1")
	local origin = muzzle and muzzle.WorldPosition or s.body.Position
	local dir = s.body.CFrame.LookVector
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { s.model, s.player.Character }
	local hit = workspace:Raycast(origin, dir * 1600, params)
	local length = if hit then hit.Distance else 1600
	local beam = visual(
		"Tracer",
		Vector3.new(0.3, 0.3, length),
		CFrame.lookAlong(origin + dir * length / 2, dir),
		Color3.fromRGB(255, 195, 91)
	)
	Debris:AddItem(beam, 0.07)
	play(s.body, "Gun")
	if hit then
		for _, target in states do
			if hit.Instance:IsDescendantOf(target.model) then
				damage(s, target, 12)
				break
			end
		end
	end
end
local function launch(s)
	local target = s.target
	local bomb = s.selected == "PracticeBomb"
	if
		not bomb
		and (
			not target
			or states[target.player] ~= target
			or target.player.Team == s.player.Team
			or s.model:GetAttribute("LockState") ~= "Locked"
		)
	then
		return
	end
	for i, store in s.stores do
		if store.id ~= s.selected then
			continue
		end
		local cf = store.part.CFrame
		store.part:Destroy()
		s.stores[i] = nil
		count(s)
		local shot = visual("Projectile", Vector3.new(0.8, 0.8, 5), cf, Color3.fromRGB(255, 171, 67))
		local smoke = Instance.new("Smoke")
		smoke.Size = 2
		smoke.Opacity = 0.3
		smoke.Parent = shot
		play(s.body, "MissileLaunch")
		Debris:AddItem(shot, 9)
		if not bomb then
			target.warning = (target.warning or 0) + 1
			target.model:SetAttribute("MissileWarning", true)
			play(target.body, "MissileWarning")
		end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { s.model, s.player.Character }
		local forward = s.body.CFrame.LookVector
		local launched = os.clock()
		task.spawn(function()
			while shot.Parent and os.clock() - launched < 8 do
				local dt = task.wait(0.04)
				if not shot.Parent then
					break
				end
				local step
				if bomb then
					step = (forward * 90 - Vector3.yAxis * (40 + 70 * (os.clock() - launched))) * dt
				else
					if states[target.player] ~= target or (target.decoy or 0) > launched then
						break
					end
					local delta = target.body.Position - shot.Position
					if delta.Magnitude <= 16 then
						damage(s, target, 65)
						break
					end
					step = delta.Unit * math.min(720 * dt, delta.Magnitude)
				end
				local hit = workspace:Raycast(shot.Position, step, params)
				if hit then
					if bomb then
						local island = hit.Instance:FindFirstAncestor("BombTarget")
						if island and island:GetAttribute("Ready") ~= false and s.player.Parent then
							island:SetAttribute("Ready", false)
							remotes.Notify:FireClient(s.player, "Info", "Objective hit · +60 SP")
							s.player:SetAttribute("SP", s.player:GetAttribute("SP") + 60)
							task.delay(45, function()
								if island.Parent then
									island:SetAttribute("Ready", true)
								end
							end)
						end
					elseif hit.Instance:IsDescendantOf(target.model) then
						damage(s, target, 65)
					end
					break
				end
				shot.CFrame = CFrame.lookAlong(shot.Position + step, step)
			end
			if shot.Parent then
				play(shot, "Explosion")
				shot.Transparency = 1
				smoke.Enabled = false
				Debris:AddItem(shot, 4)
			end
			if not bomb then
				target.warning -= 1
				if target.model.Parent then
					target.model:SetAttribute("MissileWarning", target.warning > 0)
				end
			end
		end)
		break
	end
end
function Dogfight.init(events)
	remotes = events
	events.Fire.OnServerEvent:Connect(function(player, mode)
		if mode ~= "Gun" and mode ~= "Store" then
			return
		end
		local s = active(player, mode, if mode == "Gun" then 0.15 else 0.6)
		if s then
			if mode == "Gun" then
				fireGun(s)
			else
				launch(s)
			end
		end
	end)
	events.RequestLock.OnServerEvent:Connect(function(player)
		local s = active(player, "Lock", 0.25)
		if not s then
			return
		end
		local foes = {}
		for _, c in contacts(s) do
			if c.player.Team ~= player.Team then
				table.insert(foes, c.state)
			end
		end
		s.target = foes[(table.find(foes, s.target) or 0) % math.max(1, #foes) + 1]
		s.model:SetAttribute("LockState", if s.target then "Locked" else "Searching")
	end)
	events.SelectWeapon.OnServerEvent:Connect(function(player, i)
		local s = active(player, "Select", 0.15)
		if not s or type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > 4 then
			return
		end
		local store = s.stores[i]
		s.selected = store and store.id
		count(s)
	end)
	events.Countermeasure.OnServerEvent:Connect(function(player, key)
		if key ~= "Flares" and key ~= "Chaff" then
			return
		end
		local s = active(player, "Decoy", 0.65)
		if not s then
			return
		end
		local n = s.model:GetAttribute(key) or 0
		if n <= 0 then
			return
		end
		s.model:SetAttribute(key, n - 1)
		s.decoy = os.clock()
		local p = visual(key, Vector3.one * 2, s.body.CFrame * CFrame.new(0, 0, 12), Color3.fromRGB(255, 201, 104))
		Debris:AddItem(p, 0.7)
	end)
	task.spawn(function()
		while task.wait(0.4) do
			for player, s in states do
				if s.model:GetAttribute("Pilot") == 0 then
					continue
				end
				local lines = {}
				local valid = false
				for _, c in contacts(s) do
					local rel = s.body.CFrame:PointToObjectSpace(c.state.body.Position)
					table.insert(lines, {
						id = c.state.spec.Id,
						x = rel.X,
						z = rel.Z,
						ally = c.player.Team == player.Team,
						locked = c.state == s.target,
					})
					if c.state == s.target then
						valid = true
					end
				end
				if s.target and not valid then
					s.target = nil
					s.model:SetAttribute("LockState", "Searching")
				end
				events.Contacts:FireClient(player, lines)
			end
		end
	end)
end
return Dogfight
