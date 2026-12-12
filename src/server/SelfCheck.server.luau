-- Studio-only sanity checks for the flight model. Failures show up as warnings in the Output window.
if not game:GetService("RunService"):IsStudio() then
	return
end

local Shared = game:GetService("ReplicatedStorage").Shared
local FlightModel = require(Shared.Systems.FlightModel)
local Data = require(Shared.Systems.Data)

local spec = Data.testJet("NATO")
local none = { pitch = 0, roll = 0, yaw = 0, throttle = 0 }

local function fly(speed: number, throttle: number, input, seconds: number, onGround: boolean)
	local s = FlightModel.new(CFrame.identity, Vector3.new(0, 0, -speed), throttle)
	for _ = 1, seconds * 60 do
		FlightModel.step(s, spec, input, 1 / 60, onGround)
	end
	return s
end

local function check(ok: boolean, what: string)
	if not ok then
		warn(`[SelfCheck] FAILED: {what}`)
	end
end

check(math.abs(fly(200, 0.6, none, 10, false).velocity.Y) < 2, "level cruise holds altitude")
check(fly(200, 0, none, 10, false).velocity.Magnitude < 200, "idle throttle loses speed")
local slow = fly(spec.StallSpeed * 0.5, 0, none, 3, false)
check(slow.stalling and slow.velocity.Y < 0, "slow flight stalls and sinks")
check(fly(250, 1, { pitch = 1, roll = 0, yaw = 0, throttle = 0 }, 3, false).gForce <= spec.MaxG + 0.5, "G limit holds")
check(
	fly(200, 0.6, { pitch = 0, roll = 1, yaw = 0, throttle = 0 }, 0.5, false).rotation.RightVector.Y < -0.5,
	"roll right lowers the right wing"
)
local takeoffRoll = fly(0, 1, none, 5, true)
check(
	takeoffRoll.velocity.Magnitude > 0.9 * spec.DryThrust * 5 / ((spec.EmptyMass + spec.MaxTakeoffMass) / 2)
		and takeoffRoll.velocity.Y >= 0,
	"runway acceleration stays on the ground"
)
print("[SelfCheck] flight model checks done")
