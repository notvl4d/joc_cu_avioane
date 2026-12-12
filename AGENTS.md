# joc_cu_avioane — rules for AI agents (Claude Code and Codex)

A Roblox plane game made by two people, each using their own AI. Read this before you change anything.

## How the project works
- Scripts live in `src/` as `.luau` files and sync into Studio with Rojo (`rojo serve`, then Connect in the Studio Rojo plugin).
  - `src/server` -> ServerScriptService.Server
  - `src/client` -> StarterPlayer.StarterPlayerScripts.Client
  - `src/shared` -> ReplicatedStorage.Shared (ModuleScripts used by both sides)
- File suffixes: `.server.luau` = Script, `.client.luau` = LocalScript, `.luau` = ModuleScript.
- The map, models and UI layout live in the Team Create place, NOT in this repo. Never add scripts to Studio by hand; put them in `src/`.
- **Only the friend runs `rojo serve` into the Team Create place.** Vlad tests his code in a local copy of the place
  (File > Save to File as `test.rbxl`, which is gitignored) and runs Rojo into that copy instead.

## Code rules
- Luau with `--!strict` where practical. Use `game:GetService(...)`.
- The server is the authority: validate every RemoteEvent/RemoteFunction argument on the server. Never trust the client for damage, money or position.
- Keep modules small; put constants in `src/shared/Config.luau`.
- Before you commit: `stylua src` and `selene src` must pass.

## Git workflow
- Never push to `main` directly. One branch per feature (`feat/plane-controls`), open a PR, and the other person reviews it.
- Small PRs. Don't reformat or rename files you weren't asked to touch, so the two of you don't get merge conflicts.

## Who owns what
Read `docs/DESIGN.md` section 7.1. In short:
- **Vlad (Claude Code):** `src/server/**`, `src/client/Main.client.luau`, `src/client/Systems/**`, `src/shared/Systems/**`
- **Friend (ChatGPT/Codex):** `src/shared/Data/**`, `src/client/Interface.client.luau`, `src/client/UI/**`, and in Studio: `Workspace.Map`, `ReplicatedStorage.Assets`, Lighting, VFX, sounds
- **Shared:** `src/shared/Config.luau`, `docs/**`, this file

Need something in the other person's area? Open a GitHub issue; don't edit their files.

## Game design
`docs/DESIGN.md` is the source of truth: the game, the **contracts** (data format, map layout, model rules,
attributes, remotes) and the milestones with owners. Follow the contracts exactly. Change them only in a PR both people approve.
