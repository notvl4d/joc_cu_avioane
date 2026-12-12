# Milestone 1 Studio setup

Use the shared Team Create place for the map and aircraft templates. The friend runs Rojo when the place is ready to test. [Game design and contracts](DESIGN.md#7-contracts-both-halves-must-follow-these)

## Test map

1. In Explorer, create the hierarchy below. Use Folders for `Map`, `Bases`, `Islands`, `Spawns`, and `AA`. Use Models for the two bases. Leave `Islands` and both `AA` folders empty for M1.

   ```text
   Workspace
     Map
       Ocean (Folder)
       Bases
         NATO (Model, Team = "NATO")
           HQ (Part, Health = 5000)
           RunwaySurface (Part)
           Spawns
             Runway (Part)
             Air (Part)
             Helipad (Part)
           AA
         BRICS (same children, Team = "BRICS")
       Islands
   ```

2. Select each base Model and add a **String** attribute named `Team`. Set it to the base's exact name. Add a **Number** attribute named `Health` with value `5000` to each `HQ`. A simple anchored block beside the runway is enough for M1.
3. Make the ocean from anchored Parts under `Map.Ocean`. For an 8,000 × 8,000-stud M1 test area, use sixteen 2,000 × 2 × 2,000-stud tiles with centers at every combination of X and Z in `{-3000, -1000, 1000, 3000}` and Y = -1. Give them a blue color, set `CanCollide` to false, and keep the top at Y = 0. Remove the starter baseplate if it overlaps the ocean.
4. Put the NATO base west of center and BRICS east. For each, use an anchored 360 × 12 × 1,600-stud platform centered at X = -3000 for NATO or +3000 for BRICS, Y = 6, Z = 0. Add an anchored, collidable `RunwaySurface` at the same X and Z, Y = 12.25, sized 100 × 0.5 × 1,400 studs. Put the HQ and a small visible helipad off the runway.
5. In each `Spawns` folder, make `Runway` an anchored Part, e.g. 12 × 0.2 × 12 studs. Set `Transparency = 1` and `CanCollide = false`. Use the following transforms so each spawn points down its runway. Studio orientation values below are (X, Y, Z) in degrees. Temporarily make the markers visible while lining them up.

   | Base | `Runway` position (studs) | `Runway` orientation | `Air` position (studs) |
   | --- | --- | --- | --- |
   | NATO | (-3000, 12.6, 500) | (0, 0, 0), forward is -Z | (-3000, 1012.6, 500) |
   | BRICS | (3000, 12.6, -500) | (0, 180, 0), forward is +Z | (3000, 1012.6, -500) |

6. Make each `Air` marker like `Runway` with the same orientation. The table puts it 1,000 m up at the default `WorldScale = 1`. Make a matching invisible `Helipad` marker just above each pad. The visual runway and pad stay collidable. The menu exposes the two M1 plane spawns, `Base` and `Base_Air`.

## Aircraft templates

1. Open a scratch place to inspect candidate models. Search the [Roblox Creator Store](https://create.roblox.com/docs/production/creator-store) for the aircraft and check the publisher, the [store terms](https://en.help.roblox.com/hc/en-us/articles/21308223046932-Creator-Store-Terms), and any listing restrictions. For external meshes, choose work you can verify the uploader has rights to and whose licence permits editing and use in a public Roblox experience. Check texture rights too. Record the title, creator, source URL, licence and changes for your credits.
   - **F-16C**: Carlos.Maciel's downloadable [F16-C Falcon](https://sketchfab.com/3d-models/f16-c-falcon-4bc2ff75dc584af2afd0aa6bd8b79015) is listed as CC Attribution. Check the exact licence version on download and credit the author.
   - **Su-35S**: manilov.ap's downloadable [Su35](https://sketchfab.com/3d-models/su35-e278943cc81449ffbffed19e5fb289a3) is listed as CC Attribution, but its description references the earlier Su-27M. Inspect the mesh against the production Su-35S [manufacturer reference](https://uacrussia.ru/en/aircraft/lineup/military/su-35/). Use a twin-engine, single-seat, canard-free model. If the mesh depicts the earlier variant or its rights are unclear, use an original blockout or commission a model with permission for Roblox use.
2. For an external model, export the meshes from Blender as GLB or FBX with textures, then open Studio's [3D Importer](https://create.roblox.com/docs/studio/importer) and inspect the preview. If a mesh exceeds the importer limit, split or simplify it in Blender first. For a Creator Store model, inspect its descendants in the scratch place and keep only the visual parts and textures. Remove scripts, imported welds and constraints, and unnecessary rig objects from either source.
3. Group each aircraft's parts into a Model. At the template scale of 1 stud = 0.28 m, size the F-16C to roughly 54 studs nose to tail and the Su-35S to roughly 78 studs. Keep the model's nose along -Z and top along +Y. Gameplay distances use the separate `WorldScale`.
4. Name the central fuselage BasePart `Body` and set the Model's `PrimaryPart` to it. Verify the **part's** forward axis points toward the nose. If an imported fuselage has incompatible local axes, use a small invisible Part aligned to the aircraft as `Body` and keep the fuselage mesh as another child. Leave the template unwelded and unscripted. The spawn code welds the parts and sets mass and collision.
5. Add these Attachments directly inside `Body`. Position them using Studio's attachment handles. Point each muzzle along the aircraft's forward direction. Number the pylons in the same order as the data's `Pylons` array.

   | Attachment | `F16C` | `Su35S` |
   | --- | --- | --- |
   | `Gun1` | Gun muzzle | Gun muzzle |
   | `Pylon1`, `Pylon2` | Two missile mounts, one per wing | First pair of missile mounts |
   | `Pylon3`, `Pylon4` | | Second pair of missile mounts |
   | `Engine1` | Center of the single nozzle | Center of one nozzle |
   | `Engine2` | | Center of the other nozzle |
   | `Cockpit` | Pilot viewpoint, clear of the mesh | Pilot viewpoint, clear of the mesh |

6. Move the Models to `ReplicatedStorage.Assets.Aircraft` and name them exactly `F16C` and `Su35S`. Create Folders for `Assets` and `Aircraft` if needed. The M1 flight check can use a grey placeholder if a template is absent.
7. After the data and UI PRs and Vlad's M1 spawning code are available together, sync your checkout into Team Create. Check both teams' runway and air spawns, model direction, and HUD updates in Play mode. Verify a rejected spawn returns a readable reason and leaves the menu available.
