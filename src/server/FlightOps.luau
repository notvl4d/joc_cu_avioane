local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Model = require(RS.Shared.Systems.FlightModel)
local Config = require(RS.Shared.Config)
local FlightOps = {}
local pilots = {}
local idle = { pitch = 0, roll = 0, yaw = 0, throttle = 0, boost = false }
function FlightOps.register(player, plane, spec)
	local box, size = plane:GetBoundingBox()
	local body = plane.Body
	local p = {
		plane = plane,
		body = body,
		spec = spec,
		gear = body.Position.Y - box.Y + size.Y / 2 + 0.5,
		player = player,
		hud = 0,
	}
	pilots[player] = p
	plane.Destroying:Once(function()
		if pilots[player] == p then
			pilots[player] = nil
		end
	end)
	plane:GetAttributeChangedSignal("Pilot"):Connect(function()
		p.input = idle
		p.last = 0
		if plane:GetAttribute("Pilot") == player.UserId then
			p.state = Model.new(body.CFrame.Rotation, Vector3.zero, 0)
			p.state.fuel = plane:GetAttribute("Fuel") or 1
			p.params = RaycastParams.new()
			p.params.FilterDescendantsInstances = { plane, player.Character }
			p.params.RespectCanCollide = true
		else
			p.state = nil
		end
	end)
end
function FlightOps.init(remotes)
	remotes.FlightInput.OnServerEvent:Connect(function(player, pitch, roll, yaw, throttle, boost)
		local p = pilots[player]
		if not p or not p.state or os.clock() - p.last < 1 / 60 or type(boost) ~= "boolean" then
			return
		end
		local function axis(n)
			return type(n) == "number" and n >= -1 and n <= 1
		end
		if not (axis(pitch) and axis(roll) and axis(yaw) and axis(throttle)) then
			return
		end
		p.last = os.clock()
		p.input = {
			pitch = pitch,
			roll = roll,
			yaw = yaw,
			throttle = throttle,
			boost = boost and p.spec.Afterburner ~= false and p.state.fuel > 0,
		}
	end)
	Run.Heartbeat:Connect(function(dt)
		for _, p in pilots do
			local s = p.state
			if not s or not p.plane.Parent then
				continue
			end
			local pos = p.body.Position
			local floor = workspace:Raycast(pos + Vector3.yAxis * 1.5, -Vector3.yAxis * (p.gear + 4), p.params)
			local grounded = floor ~= nil and pos.Y <= floor.Position.Y + p.gear + 1 and s.velocity.Y <= 1
			local input = if os.clock() - p.last < 0.5 then p.input else idle
			dt = math.clamp(dt, 0.001, 0.1)
			Model.step(s, p.spec, input, dt, grounded)
			local step = s.velocity * dt * Config.WorldScale
			local goal = pos + step
			if grounded then
				goal = Vector3.new(goal.X, math.max(goal.Y, floor.Position.Y + p.gear), goal.Z)
			end
			if step.Magnitude > 0.01 then
				local obstacle = workspace:Raycast(pos, step, p.params)
				if obstacle and obstacle.Normal.Y < 0.6 and s.velocity.Magnitude > 15 then
					s.crashed = true
				end
			end
			if s.crashed then
				p.plane:SetAttribute("Health", 0)
				p.state = nil
				continue
			end
			p.plane:PivotTo(CFrame.new(goal) * s.rotation)
			p.hud += dt
			if p.hud >= 0.1 then
				p.hud = 0
				local a = p.plane
				a:SetAttribute("Throttle", s.throttle)
				a:SetAttribute("Power", s.throttle)
				a:SetAttribute("Afterburner", input.boost)
				a:SetAttribute("Airspeed", s.velocity.Magnitude)
				a:SetAttribute("Altitude", (goal.Y - Config.SeaLevel) / Config.WorldScale)
				a:SetAttribute("GForce", s.gForce)
				a:SetAttribute("Fuel", s.fuel)
				a:SetAttribute("Stalling", s.stalling)
				a:SetAttribute("OnGround", grounded)
			end
		end
	end)
end
return FlightOps
