-- Flies the local player's aircraft. This client is the network owner, so physics run here and replicate.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(ReplicatedStorage.Shared.Systems.Data)
local FlightModel = require(ReplicatedStorage.Shared.Systems.FlightModel)
local Controls = require(script.Parent.Controls)

local WS = Config.WorldScale
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local current = nil

local function release()
	if current then
		current.touch:Disconnect()
		current.linear:Destroy()
		current.align:Destroy()
		current.attachment:Destroy()
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		end
	end
	current = nil
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

local function attach(model: Model)
	local body = model:WaitForChild("Body", 10) :: BasePart?
	local spec = Data.Aircraft[model:GetAttribute("AircraftId")]
	if not body or not spec then
		warn(`[Flight] can't fly {model.Name}: missing Body or data`)
		return
	end

	local box, size = model:GetBoundingBox()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model, player.Character }
	local gear = body.Position.Y - (box.Y - size.Y / 2) + 1.5 -- ray length from Body to just under the wheels

	local velocity = body.AssemblyLinearVelocity / WS
	Controls.reset(body.CFrame.LookVector)
	local state = FlightModel.new(body.CFrame.Rotation, velocity, 0)
	local attachment = Instance.new("Attachment")
	attachment.Parent = body
	local linear = Instance.new("LinearVelocity")
	linear.Attachment0 = attachment
	linear.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	linear.RelativeTo = Enum.ActuatorRelativeTo.World
	linear.MaxForce = math.huge
	linear.VectorVelocity = velocity * WS
	linear.Parent = body
	local align = Instance.new("AlignOrientation")
	align.Attachment0 = attachment
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.RigidityEnabled = true
	align.CFrame = state.rotation
	align.Parent = body

	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h then
		h:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
	local touch = body.Touched:Connect(function(hit)
		if
			not (player.Character and hit:IsDescendantOf(player.Character))
			and hit.CanCollide
			and not hit:IsDescendantOf(model)
			and FlightModel.isCrashImpact(state.velocity, spec)
		then
			state.crashed = true
		end
	end)

	current = {
		touch = touch,
		attachment = attachment,
		model = model,
		body = body,
		spec = spec,
		state = state,
		linear = linear,
		align = align,
		params = params,
		gear = gear,
	}
end

RunService.PreSimulation:Connect(function(dt)
	local c = current
	if not c then
		return
	end
	if not c.body:IsDescendantOf(workspace) then
		return release()
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

	local s = c.state
	local groundHit = workspace:Raycast(c.body.Position, Vector3.new(0, -c.gear, 0), c.params)
	local controls = Controls.read(s.rotation)
	controls.boost = controls.boost and c.spec.Afterburner ~= false and s.fuel > 0
	if os.clock() - (c.lastUpdate or 0) > 0.15 then
		c.lastUpdate = os.clock()
		remotes.EnginePower:FireServer(s.throttle, controls.boost)
	end
	FlightModel.step(s, c.spec, controls, dt, groundHit ~= nil and s.velocity.Y <= 1)
	if s.crashed then
		remotes.Crash:FireServer()
		return release()
	end

	c.linear.VectorVelocity = s.velocity * WS
	c.align.CFrame = s.rotation

	-- HUD attributes (docs/DESIGN.md 7.5); set locally, only this client's HUD needs them.
	c.model:SetAttribute("Throttle", s.throttle)
	c.model:SetAttribute("Airspeed", s.velocity.Magnitude)
	c.model:SetAttribute("Altitude", (c.body.Position.Y - Config.SeaLevel) / WS)
	c.model:SetAttribute("GForce", s.gForce)
	c.model:SetAttribute("Fuel", s.fuel)
	c.model:SetAttribute("Stalling", s.stalling)
end)

local folder = workspace:WaitForChild("Aircraft")
local function onAircraft(model: Instance)
	if model:IsA("Model") and model.Name == tostring(player.UserId) then
		local function update()
			if model:GetAttribute("Pilot") == player.UserId then
				if not current or current.model ~= model then
					attach(model)
				end
			elseif current and current.model == model then
				release()
			end
		end
		model:GetAttributeChangedSignal("Pilot"):Connect(update)
		update()
	end
end
folder.ChildAdded:Connect(onAircraft)
for _, model in folder:GetChildren() do
	onAircraft(model)
end

return {}
