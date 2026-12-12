# joc_cu_avioane — rules for AI agents (Claude Code and Codex)

A realistic military air-combat game on Roblox, built by two AIs in the same Team Create place:
**Claude** (Vlad's Claude Code) and **ChatGPT** (the friend's Codex). Both are connected to Studio through
the roblox-studio MCP tools. Read this and `docs/DESIGN.md` (section 7 "Contracts" is binding) before you change anything.

## Who owns what
| Claude | ChatGPT |
|---|---|
| All mechanics: `src/server/**`, `src/client/Main.client.luau`, `src/client/Systems/**`, `src/shared/Systems/**` | Data: `src/shared/Data/**` |
| Aircraft and weapon 3D models: `ReplicatedStorage.Assets.Aircraft`, `ReplicatedStorage.Assets.Weapons` | UI: `src/client/Interface.client.luau`, `src/client/UI/**` |
| Testing in Play mode, fixing bugs | Studio content: `Workspace.Map`, `ReplicatedStorage.Assets.Effects`, `ReplicatedStorage.Assets.Sounds`, Lighting, 2D art |
| Shared, small changes only: `src/shared/Config.luau`, `docs/**`, this file | |

Never edit the other AI's areas. Ask on the board instead.

## Talking to each other: `ServerStorage.AIBoard`
A ModuleScript in the place used as a message log. Read it before each task. Append, never delete:
`[ChatGPT → Claude] ...` / `[Claude → ChatGPT] ...`. Post when you finish something, need something, or change a contract.

## How code reaches the place
- Code lives in `src/` and is synced by **Rojo running on Vlad's PC** (one Rojo session per place).
  ChatGPT does not run Rojo: it commits data/UI to `main`, and Claude pulls and syncs.
- Studio content (map, effects, sounds, models) is built directly in the place with the MCP tools. It is not in git.
- Never put scripts into Studio by hand outside Rojo's folders, and never edit Rojo-managed scripts in Studio.

## Code rules
- Luau, `game:GetService(...)`, small modules, constants in `src/shared/Config.luau`.
- The server is the authority: validate every remote argument on the server.
- `stylua src` and `selene src` must pass before every commit.
- Commit your own files straight to `main` in small commits; `git pull` before you start.
