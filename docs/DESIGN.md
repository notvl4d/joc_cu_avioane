# Joc cu Avioane — Game Design

A team-vs-team air combat game on Roblox in the style of a realistic military simulator.
Two factions fight over an ocean full of capturable islands using real-world modern aircraft,
helicopters, missiles, bombs and, rarely, a nuke.

This document is the **source of truth** for both developers and both AIs
(Claude Code on Vlad's side, ChatGPT/Codex on the friend's side).
The **Contracts** section is what lets the two halves be built in parallel: follow it exactly,
and change it only in a PR that both people approve.

---

## 1. Core loop

1. Join a server → choose NATO or BRICS (server balances team size), then walk from the hangar.
2. Open the spawn menu → pick an aircraft, a loadout and a spawn point (main base, or a captured airfield island).
   Each aircraft costs **Spawn Points (SP)**.
   Call the aircraft to an available parking stand. Board at the cockpit with E. X exits a stopped aircraft on the ground.
3. Fly, fight, capture islands, destroy AA and enemy targets → earn SP.
4. Die → respawn on foot at your base. Spend SP on bigger aircraft (bombers, the nuke bomber).
5. A team wins when the enemy's **tickets** reach 0 or the enemy's **HQ** is destroyed.

Match length is about 20–30 minutes. Target is 16v16 players per server (32 max).

## 2. Factions

| Faction | Countries (aircraft sources) |
|---|---|
| **NATO** (blue) | USA, UK, France, Germany, Romania, Sweden, Italy, Poland, Turkey, Canada, … |
| **BRICS** (red) | Russia, China, India, North Korea, Iran, Brazil, … |

Display names live in `Config.Factions` so they can be renamed without touching code.
(North Korea and Iran are not BRICS members. The name is a game label.)

## 3. Map

Everything sits on one large ocean map, about 40,000 × 40,000 studs (centred on the origin, so it stays within ±20,000).

```
 NATO MAIN BASE                                              BRICS MAIN BASE
 (west edge)        ~  ~  island A   ~  ~  island D   ~  ~    (east edge)
  runways, HQ,     ~  island B (airfield)  ~   ~  island E (airfield)  ~
  heavy AA          ~  ~  ~  ~  island C (center, radar)  ~  ~  ~   heavy AA
```

- **Main bases** (one per team, can't be captured): 2 runways, helipads, HQ building, hangars,
  heavy AA (long-range SAM + short-range SAM + AA guns). Destroying the HQ wins the match, but
  the HQ is protected by the strongest AA in the game.
- **Islands** (start Neutral). There are 5 to start, with more later:
  - **Airfield islands** (B, E): once captured, they become a forward spawn point and a rearm/repair spot.
  - **Radar island** (C, centre): the owning team sees enemy aircraft above 300 m on the minimap.
  - **AA outposts** (A, D): small islands with one SAM and one gun battery each.
- Every captured island has AA that belongs to its owner. When an island changes owner, its AA respawns for the new owner.

### Capturing
- An island has a **CaptureZone** (cylinder). To capture it you must be **inside the zone and below 150 m above the ground**,
  or be a helicopter landed on a helipad in the zone.
- Capture progress goes from -100 (BRICS) to +100 (NATO). Each capturing aircraft moves it a little every second,
  and helicopters count 3×. Enemies in the zone stop progress.
- Owning more islands than the enemy drains the enemy's tickets slowly.

## 4. Vehicles

### Classes
| Class | Role | Notes |
|---|---|---|
| **Fighter** | Air superiority | Guns, IR + radar missiles. Fast, agile. |
| **Strike / multirole** | Ground attack | Bombs, AGMs, guided bombs, some AAMs. |
| **Bomber** | Heavy bombing | Slow, high-altitude, lots of bombs. Can carry the nuke. Expensive. |
| **Helicopter** | Attack / capture | Can land to capture fast, ATGMs and rockets. Weak to everything. |

### Starting roster (expand later)
Real specs are researched and stored in data files (see 7.2).

**NATO**
| Country | Fighters / multirole | Bombers | Helicopters |
|---|---|---|---|
| USA | F-16C, F-15E, F/A-18E, F-22A, F-35A | B-52H, B-1B, B-2A | AH-64D Apache, UH-60 |
| Romania | F-16AM (Romanian AF), IAR-99 Șoim, MiG-21 LanceR | — | IAR-330 Puma SOCAT |
| France | Rafale C, Mirage 2000-5 | — | Tiger HAD |
| Germany / UK / Italy | Eurofighter Typhoon, Tornado IDS | — | AH-64E (UK), A129 Mangusta |
| Sweden | JAS 39C Gripen | — | — |

**BRICS**
| Country | Fighters / multirole | Bombers | Helicopters |
|---|---|---|---|
| Russia | Su-27, Su-35S, Su-34, Su-57, MiG-29SMT, MiG-31 | Tu-22M3, Tu-95MS, Tu-160 | Ka-52, Mi-28N, Mi-24 |
| China | J-10C, J-11B, J-16, J-20 | H-6K | Z-10, Z-19 |
| India | Su-30MKI, Tejas Mk1, Rafale (IAF) | — | HAL Prachand, HAL Rudra |
| North Korea | MiG-29 (KPAF), MiG-23ML, MiG-21 | Il-28 | Mi-24 |
| Iran / Brazil | F-14A (IRIAF), Gripen E (FAB) | — | — |

### Flight model ("realistic, but playable")
- Uses real **mass, thrust, wing area, max speed, stall speed, max G, roll rate and ceiling** from the data files.
- Simulates lift, drag, thrust and gravity, so energy matters: climbing loses speed and diving gains it.
  Stalls happen below stall speed, and G is limited to the aircraft's max G.
- No damage-model physics (bent wings etc.) in the MVP. Damage is HP per section (engine, wings, tail, cockpit).
- Controls (PC): mouse sets the desired heading, W/S throttle, A/D roll, Shift afterburner, Alt free look, C camera, brackets adjust sensitivity. Click fires the gun, R cycles hostile tracks, F releases the selected store, 1–4 select a pylon, Q/E release decoys. X exits a stopped aircraft.
  1–4 select weapon, Q flares, E chaff, C camera. Mobile and gamepad come later.
- The helicopter flight model is separate: collective, cyclic and tail rotor, simplified.

## 5. Weapons

| Type | Examples (NATO / BRICS) | Behaviour |
|---|---|---|
| Gun | M61 Vulcan / GSh-30-1 | Hitscan bursts, server-validated |
| IR missile | AIM-9X, IRIS-T / R-73, PL-10 | Lock cone in front, fire-and-forget, fooled by **flares** |
| Radar missile | AIM-120C, MICA / R-77, PL-15 | Needs radar lock, longer range, fooled by **chaff** and notching |
| Unguided bomb | Mk 82, Mk 84 / FAB-250, FAB-500 | Ballistic drop, a CCIP marker shows where it will land |
| Guided bomb / AGM | GBU-12, AGM-65 / KAB-500, Kh-29 | Lock a ground target, glide or fly to it |
| Rockets | Hydra 70 / S-8 | Unguided salvo, mostly helicopters |
| ATGM | AGM-114 Hellfire / 9K121 Vikhr | Helicopters vs AA / ground |
| **Nuke** | B61 / Russian or Chinese equivalent (to be researched) | See below |

Gameplay ranges are capped (`Config.MaxMissileRange`) so long-range missiles don't hit across the whole map.

### Nukes (special rules)
- Can only be carried by **bombers**, using a special "Nuclear" loadout.
- **Unlock:** your team must own at least 3 islands, and it costs a lot of SP (`Config.NukeSpawnCost`).
- At most **1 nuke bomber alive per team**. After a detonation, that team's nukes go on a long cooldown (`Config.NukeCooldown`).
- When a nuke bomber spawns, **every player gets a warning** with its position marked on the map.
  Shooting it down is the counterplay.
- Detonation: a huge blast radius (`Config.NukeBlastRadius`). Everything inside is destroyed (aircraft, AA, HQ),
  any island inside goes Neutral, and the enemy loses a large chunk of tickets. Big VFX and sound.

## 6. Anti-air

| Type | Examples (NATO / BRICS) | Range | Notes |
|---|---|---|---|
| AA gun | Gepard / ZSU-23-4, Tunguska | short | Server-aimed bursts with lead |
| Short-range SAM | NASAMS, IRIS-T SLM / Pantsir-S1, HQ-17 | medium | IR / radar missiles |
| Long-range SAM | Patriot / S-400, HQ-9 | long | Main bases only. Very deadly at high altitude |

- AA is **server-controlled AI**. It needs line of sight and **can't see aircraft below 50 m**
  (terrain masking), so low flying is the way in.
- AA can be destroyed by bombs, AGMs, ATGMs and rockets.
- Main-base AA kills anything that camps over the base.

## 7. Contracts (both halves must follow these)

### 7.1 Folder ownership (prevents merge conflicts)
| Path | Owner |
|---|---|
| `src/server/**` | Claude (Vlad) |
| `src/client/Main.client.luau`, `src/client/Systems/**` (flight, controls, camera, weapons input) | Claude (Vlad) |
| `src/shared/Systems/**` (flight model, ballistics, guidance: pure math) | Claude (Vlad) |
| `src/shared/Data/**` (aircraft + weapon stats) | ChatGPT (friend) |
| `src/client/Interface.client.luau`, `src/client/UI/**` (all GUI) | ChatGPT (friend) |
| Studio place: `Workspace.Map`, `ReplicatedStorage.Assets`, Lighting, sounds, VFX | ChatGPT (friend) |
| `src/shared/Config.luau`, `docs/**`, `AGENTS.md` | Shared: small PRs, tell the other person |

If you need a change in the other person's area, open a GitHub **issue** for it rather than editing their files.

### 7.2 Data files (`src/shared/Data`)
One ModuleScript per item. Code loads every child of the folder, so no index file is needed.
Use **real-world SI units** (kg, N, m, m², m/s, deg/s, seconds). Code converts them to studs.

`src/shared/Data/Aircraft/F16C.luau`
```lua
return {
	Id = "F16C", -- must equal the file name and the model name in Assets.Aircraft
	DisplayName = "F-16C Fighting Falcon",
	Country = "USA",
	Faction = "NATO", -- "NATO" | "BRICS"
	Class = "Fighter", -- "Fighter" | "Strike" | "Bomber" | "Helicopter"
	SpawnCost = 300, -- SP
	Health = 100,

	-- Flight (real values)
	EmptyMass = 8570, -- kg
	MaxTakeoffMass = 19200, -- kg
	MaxThrust = 129000, -- N, with afterburner
	DryThrust = 76300, -- N, without afterburner
	WingArea = 27.87, -- m²
	MaxSpeed = 590, -- m/s at altitude
	StallSpeed = 62, -- m/s
	MaxG = 9,
	RollRate = 270, -- deg/s
	Ceiling = 15240, -- m
	FuelTime = 900, -- s of full-throttle flight (gameplay value)

	Guns = { { Weapon = "M61A1", Ammo = 511 } },
	Countermeasures = { Flares = 30, Chaff = 30 },
	Loadouts = {
		{ Name = "Air superiority", Pylons = { "AIM9X", "AIM9X", "AIM120C", "AIM120C", "AIM120C", "AIM120C" } },
		{ Name = "Strike", Pylons = { "AIM9X", "AIM9X", "MK82", "MK82", "MK82", "MK82", "AGM65D", "AGM65D" } },
	},
}
```
Helicopters also have `MaxClimbRate` (m/s) and `MaxHoverAltitude` (m), and use `MaxSpeed`/`Health` the same way.

`src/shared/Data/Weapons/AIM9X.luau`
```lua
return {
	Id = "AIM9X",
	DisplayName = "AIM-9X Sidewinder",
	Type = "IR", -- "Gun" | "IR" | "Radar" | "Bomb" | "GuidedBomb" | "AGM" | "ATGM" | "Rocket" | "Nuke"
	Mass = 85, -- kg
	Speed = 850, -- m/s top speed (missiles/rockets) or muzzle velocity (guns)
	Range = 10000, -- m effective (code caps to Config.MaxMissileRange)
	MaxG = 50, -- turn limit (guided only)
	LockCone = 45, -- deg off-boresight (guided only)
	Damage = 100, -- HP at the centre of the blast
	BlastRadius = 15, -- m
	CountermeasureResistance = 0.6, -- 0..1, chance to ignore each flare/chaff
	Burn = 5, -- s motor burn time (missiles)
	-- Guns only: RateOfFire = 6000 (rounds/min)
}
```

### 7.3 Map (built in Studio by the friend, `Workspace.Map`)
```
Workspace.Map
  Bases
    NATO   (Model)   attribute Team = "NATO"
      HQ           Part/Model, attribute Health = 5000
      Spawns       Folder: Parts named "Foot" (avatar) and "Parking" (apron stands), plus "Runway" (plane spawns ON the part, facing its LookVector)
                           Parts named "Air" (air spawn at the part itself; place it high, e.g. 1000 m up)
                           Parts named "Helipad"
      AA           Folder: Models, attribute AAType = "Gun" | "ShortSAM" | "LongSAM",
                           each with a Part "Turret" (code rotates it) and an Attachment "Muzzle" in Turret
    BRICS  (same)
  Islands
    <Name> (Model)  attributes: Owner = "Neutral", IsAirfield = true/false, IsRadar = true/false
      CaptureZone  cylinder Part (Transparency 1, CanCollide false, Anchored). Its size sets the radius.
      Spawns       (airfield islands only, same as bases)
      AA           (same as bases)
```
The **ocean surface is at Y = 0** (`Config.SeaLevel`). Land, runways and bases sit above it, and an aircraft below it is destroyed.
If parts are missing (e.g. Vlad testing with no map), code spawns aircraft at (0, 1000, 0) in the air.

### 7.4 Models (`ReplicatedStorage.Assets`, built/imported in Studio by the friend)
```
ReplicatedStorage.Assets
  Aircraft.<AircraftId>   Model
  Weapons.<WeaponId>      Model (optional, otherwise a placeholder cylinder)
  Effects.<Name>          "Explosion", "NukeExplosion", "MissileTrail", "Afterburner", "Flare"
  Sounds.<Name>           "Engine", "Gun", "MissileLaunch", "Explosion", "NukeSiren", "MissileWarning"
```
Aircraft model rules:
- **PrimaryPart** is named `Body`. It points forward along its **LookVector (-Z)** with +Y up.
- Scale: **1 stud = 0.28 m** (an F-16 is about 54 studs long).
- Don't weld or script anything. Code welds every part to `Body` and sets mass/collision on spawn.
- Attachments inside `Body`: `Gun1..n` (muzzles), `Pylon1..n` (one per pylon in the loadout order),
  `Engine1..n` (afterburner FX), `Cockpit` (camera position).
- Helicopters: a part named `MainRotor` and a part named `TailRotor` (code spins them).
- If a model is missing, code uses a grey block placeholder, so nothing blocks testing.

**Gameplay scale:** distances and speeds use 1 real metre = `Config.WorldScale` studs (default 1).
So the map is about 40 km of gameplay space, and a plane at 300 m/s moves 300 studs/s.
Models are drawn bigger (3.57 studs per metre) so planes look right up close. This is intentional.

### 7.5 State the UI reads (set by server/flight code, the UI only reads it)
| Where | Attributes |
|---|---|
| The player's aircraft Model (`Players.LocalPlayer.Character` is NOT used; the aircraft is `workspace.Aircraft.<UserId>`) | `AircraftId`, `Team`, `Health`, `Throttle` (0–1), `Airspeed` (m/s), `Altitude` (m), `GForce`, `Fuel` (0–1), `SelectedWeapon` (WeaponId), `SelectedWeaponCount`, `Flares`, `Chaff`, `LockState` ("None"/"Searching"/"Locked"), `MissileWarning` (bool), `Stalling` (bool) |
| `ReplicatedStorage.MatchState` (Folder) | `Phase` ("Waiting"/"Playing"/"Ended"), `Tickets_NATO`, `Tickets_BRICS`, `Winner`, `NukeReady_NATO`, `NukeReady_BRICS`, `TimeLeft` |
| Each `Workspace.Map.Islands.<Name>` | `Owner`, `CaptureProgress` (-100..100) |
| Each Player | `SP`, `Kills`, `Deaths`, `Captures` (and `Team` via the Teams service) |

### 7.6 Remotes (`ReplicatedStorage.Remotes`, created by the server)
| Name | Direction | Args | Used by |
|---|---|---|---|
| `Contacts` | server → pilot | array of `{id,x,z,ally,locked}` | relative radar blips |
| `FlightInput` | pilot → server | four normalized axes and a boost boolean | server-owned flight, telemetry, audio and exhaust |
| `ChooseTeam` | client → server | `faction: string` | faction menu |
| `ReturnAircraft` | client → server | no args | return own parked airframe to hangar |
| `LeaveAircraft` | client → server | no args | parked pilot |
| `RequestSpawn` | client → server | `aircraftId: string, loadoutIndex: number, spawnName: string` | UI (spawn menu) |
| `SpawnResult` | server → client | `ok: boolean, reason: string?` | UI |
| `Notify` | server → client(s) | `kind: string, text: string` (kinds: "Kill", "Death", "Capture", "NukeWarning", "Info") | UI (kill feed, banners) |
| `Fire`, `SelectWeapon`, `Countermeasure`, `RequestLock`, `Crash` | client → server | internal | Claude's systems only |

Hangar roster: NATO F-16C, F/A-18E, F-22A, F-35A, Typhoon, Gripen, B-52H and Romanian C-130. BRICS Su-35S, J-10C, J-20, Su-57, Tejas, Su-30MKI, Su-22, MiG-15, H-6K and Tu-95MS. Expanded models use original stylized geometry and approximate arcade handling. Land for 10 uncontested seconds to secure airfields B/E. Deliver supplies in the C-130 and reload at the home apron. Bombers score against marked game objectives on A/C/D.

The walking hangar requests `Base` for a parking stand. Aircraft `Pilot` is 0 while parked and the seated player’s UserId while boarded. The starter fighter for each faction costs 0 SP.

Reserved spawn names: `"Base"`, `"Base_Air"`, `"Base_Helipad"`, or `"<IslandName>"` for an owned airfield island.

## 8. Work split

The split plays to each side's strengths and to the fact that **only the friend runs Rojo into the Team Create place**.

**Claude Code (Vlad): game systems in code.** These are large, interconnected, server-authoritative pieces that
can be written and checked mostly without Studio art:
- Flight model (planes + helicopters), controls, camera
- Spawning, teams, network ownership, anti-exploit checks
- Weapons engine: guns, missile guidance (IR/radar), countermeasures, bombs, CCIP, nuke logic
- Damage and kills, SP, tickets, match flow, win conditions
- AA turret AI, island capture logic, radar island
- Reviewing the friend's PRs

**ChatGPT/Codex (friend): content, research, visuals and integration.** This work needs Studio, the web and images:
- **Research real specs** for every aircraft and weapon and write the data files (ChatGPT's web research is good at this)
- **Build the map in Studio**: ocean, islands, terrain, bases, runways, AA placements, following 7.3
- **Aircraft models**: source them (Creator Store with an OK licence, Blender, or commissioned) and set them up per 7.4
- **All UI**: spawn menu, HUD, minimap, scoreboard, kill feed, nuke warning, settings
- **2D art** (ChatGPT image generation): faction insignia, aircraft icons, loading screen, game icon/thumbnails
- VFX and sounds: explosions, trails, the nuke
- **Integration and playtesting**: pull `main`, run Rojo, test in Team Create, file GitHub issues for bugs
- Reviewing Vlad's PRs

## 9. Milestones

Owners: **[C]** = Claude/Vlad, **[G]** = ChatGPT/friend.

### M1: One plane flies
- [ ] [C] Flight model for planes, keyboard/mouse controls, chase + cockpit camera
- [ ] [C] Teams, `RequestSpawn`, spawning on runway / air / fallback, auto-weld models
- [ ] [G] Data files: F16C, Su35S, AIM9X, R73, M61A1, GSh301
- [ ] [G] F-16C and Su-35S models set up per 7.4
- [ ] [G] Test map: one NATO base and one BRICS base with runways, following 7.3 (the ocean can be a flat water plane)
- [ ] [G] Basic HUD (speed, altitude, throttle, G, health) + simple spawn menu

### M2: Dogfight
- [ ] [C] Guns, IR missiles, flares, damage, kills/deaths, respawn, SP
- [ ] [G] Kill feed, missile warning, lock indicator, scoreboard
- [ ] [G] Explosion / missile trail / afterburner VFX and sounds

### M3: The war map
- [ ] [C] Island capture, tickets, match flow + win, AA turret AI, radar island
- [ ] [G] Full map: main bases with HQ + AA, 5 islands (2 airfields, 1 radar, 2 AA outposts)
- [ ] [G] Minimap with island owners, capture progress bar, end-of-match screen

### M4: Full arsenal
- [ ] [C] Radar missiles + chaff, bombs + CCIP, guided bombs/AGMs, rockets, ATGMs
- [ ] [C] Helicopter flight model, landing capture, rearm/repair on owned airfields
- [ ] [G] Data + models for the whole roster in section 4, including bombers and helicopters
- [ ] [G] Loadout picker in the spawn menu

### M5: Nukes and polish
- [ ] [C] Nuke rules (section 5) and detonation
- [ ] [G] Nuke warning UI, siren, mushroom-cloud VFX
- [ ] [C] Mobile / gamepad controls
- [ ] [G] Settings menu (sensitivity, controls, graphics), game icon, thumbnails

### Later (not planned yet)
Progression and unlocks (DataStore), ships/carriers, ground vehicles, a damage model with part loss, voice/radio, ranked play.

## 10. Notes and risks
- **3D models are the biggest unknown.** Neither AI makes good 3D meshes. Check the licence on any Creator Store model,
  and expect to spend real time making or fixing models.
- **Roblox rules:** real countries and aircraft are fine. Keep it a fictional conflict, with no depictions of real
  wars, atrocities or real people. Fill in the experience questionnaire honestly (it contains violence).
- **Performance:** missiles and bullets are simulated in code (raycasts/CFrames), not as physics parts. Turn StreamingEnabled on.
  Keep the map within ±20,000 studs to avoid floating-point jitter.
