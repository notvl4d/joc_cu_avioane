--!strict
-- Pure flight physics in real units (metres, m/s). Touches no instances, so it can be self-checked.
-- The nose leads: lift bends the flight path toward where the nose points, limited by speed (stall) and MaxG.
local G = 9.81
local MAX_PITCH_RATE = math.rad(30)
local YAW_RATE = math.rad(8)
local GROUND_STEER_RATE = math.rad(25)
local STALL_NOSE_DROP_RATE = math.rad(30)
local BRAKE_DECEL = 8 -- m/s²
local THROTTLE_RATE = 0.5 -- full range in 2 s
local HARD_LANDING_SINK = 12 -- m/s

export type Input = { pitch: number, roll: number, yaw: number, throttle: number, boost: boolean? }
export type State = {
	rotation: CFrame,
	velocity: Vector3,
	throttle: number,
	fuel: number,
	gForce: number,
	stalling: boolean,
	onGround: boolean,
	crashed: boolean,
}

local FlightModel = {}

function FlightModel.new(rotation: CFrame, velocity: Vector3, throttle: number): State
	return {
		rotation = rotation,
		velocity = velocity,
		throttle = throttle,
		fuel = 1,
		gForce = 1,
		stalling = false,
		onGround = false,
		crashed = false,
	}
end

-- True if hitting something at this velocity destroys the aircraft.
function FlightModel.isCrashImpact(velocity: Vector3, spec: any): boolean
	return velocity.Y < -HARD_LANDING_SINK or velocity.Magnitude > spec.StallSpeed * 1.6
end

function FlightModel.step(s: State, spec: any, input: Input, dt: number, onGround: boolean)
	s.throttle = math.clamp(s.throttle + input.throttle * THROTTLE_RATE * dt, 0, 1)
	if spec.FuelTime then
		s.fuel = math.max(s.fuel - (if input.boost then 2.5 else s.throttle) * dt / spec.FuelTime, 0)
	end

	-- Rotation: control authority fades below stall speed; pitch rate is capped so the turn stays within MaxG.
	local speed = s.velocity.Magnitude
	local authority = math.clamp(speed / spec.StallSpeed, 0, 1) ^ 2
	local pitchRate = input.pitch * math.min(MAX_PITCH_RATE, spec.MaxG * G / math.max(speed, 1)) * authority
	local rollRate = input.roll * math.rad(spec.RollRate) * authority
	local yawRate = input.yaw * YAW_RATE * authority

	if onGround then
		rollRate = 0
		yawRate = input.yaw * GROUND_STEER_RATE * math.min(speed / 10, 1)
		local noseUp = s.rotation.LookVector.Y > 0.001
		if speed < spec.StallSpeed * 0.9 then
			pitchRate = if noseUp then -math.rad(5) else 0 -- can't rotate before takeoff speed
		elseif not noseUp then
			pitchRate = math.max(pitchRate, 0) -- nose can't go into the runway
		end
	end

	local rotation = s.rotation * CFrame.Angles(pitchRate * dt, -yawRate * dt, -rollRate * dt)
	if onGround then
		local look = rotation.LookVector -- wheels keep the wings level and the nose above the runway
		rotation = CFrame.lookAt(Vector3.zero, Vector3.new(look.X, math.max(look.Y, 0), look.Z))
	end

	-- Forces along the flight path: thrust, drag (balances full thrust at MaxSpeed), gravity.
	local forward = rotation.LookVector
	local mass = (spec.EmptyMass + spec.MaxTakeoffMass) / 2
	local thrust = if s.fuel > 0 then (if input.boost then spec.MaxThrust else s.throttle * spec.DryThrust) else 0
	local dragCoefficient = spec.MaxThrust / spec.MaxSpeed ^ 2
	local drag = dragCoefficient * speed * speed * (1 + 1.5 * (s.gForce / spec.MaxG) ^ 2) -- hard turns bleed energy
	local dragDir = if speed > 0.01 then s.velocity.Unit else Vector3.zero
	local v = s.velocity + (forward * thrust - dragDir * drag) / mass * dt + Vector3.new(0, -G * dt, 0)

	if onGround then
		if not s.onGround and FlightModel.isCrashImpact(s.velocity, spec) then
			s.crashed = true
		end
		local along = math.max(v:Dot(forward), 0) -- wheels: no sideways sliding
		if s.throttle < 0.05 then
			along = math.max(along - BRAKE_DECEL * dt, 0)
		end
		v = forward * along
		s.gForce = 1
		s.stalling = false
	elseif v.Magnitude > 1 then
		local pathDir = v.Unit
		local lift = (forward * v.Magnitude - v) / dt
		lift -= pathDir * lift:Dot(pathDir) -- lift turns the flight path, it doesn't change speed
		local maxLift = math.min(G * (speed / spec.StallSpeed) ^ 2, spec.MaxG * G)
		s.stalling = lift.Magnitude > maxLift and maxLift < spec.MaxG * G
		if lift.Magnitude > maxLift then
			lift = lift.Unit * maxLift
		end
		v += lift * dt
		s.gForce = lift:Dot(rotation.UpVector) / G
		if s.stalling then -- the nose falls toward the flight path
			local axis = forward:Cross(v.Unit)
			if axis.Magnitude > 1e-4 then
				local angle = math.acos(math.clamp(forward:Dot(v.Unit), -1, 1))
				rotation = CFrame.fromAxisAngle(axis.Unit, math.min(angle, STALL_NOSE_DROP_RATE * dt)) * rotation
			end
		end
	end

	s.rotation = rotation
	s.velocity = v
	s.onGround = onGround
end

return FlightModel
