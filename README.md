# Multiplayer Arena Shooter

An online top-down PvP shooter built in **Godot 4.5** with GDScript. Players host or join a lobby with a short code, then fight in a pixel-art arena. The first player to **3 kills** wins.

![Godot 4.5](https://img.shields.io/badge/Godot-4.5-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-355570?logo=godotengine&logoColor=white)
![Multiplayer](https://img.shields.io/badge/Online-P2P_via_relay-6E4AFF)

| Lobby | Gameplay |
|---|---|
| ![Lobby screen with Host and Join options over the arena map](docs/screenshots/lobby.png) | ![Player shooting at two opponents in the arena](docs/screenshots/gameplay.png) |

---

## Features

- **Online multiplayer with no port forwarding.** Players connect peer-to-peer through a relay using the [NodeTunnel](https://github.com/curtjs/nodetunnel) plugin. The host's lobby code is copied to the clipboard automatically so it can be sent to friends.
- **Host-authoritative networking:**
  - Each player owns its own movement and input (`set_multiplayer_authority`).
  - The host decides bullet hits, scoring and the end of the match.
  - State is synced with Godot RPCs (`@rpc`) and `MultiplayerSpawner`.
- **Combat:**
  - Mouse-aimed gun with a fire-rate cooldown.
  - Fast projectiles.
  - 3-heart health system drawn with a TileMap.
- **Dash:** right-click to dash toward the cursor, leaving an afterimage trail. The dash bar on the HUD shows the cooldown.
- **Respawning:** a countdown, a random spawn point, and a short blinking spawn-protection window.
- **Movement:** acceleration and friction for smooth, weighty controls, with idle, moving and death animations.
- **Match flow:** a live score on each player's HUD, and a Victory screen when a player reaches 3 points.
- **Polish:** sound effects with randomized pitch, and a debug overlay (Tab) showing FPS, frame time, memory and physics tick rate.

---

## Controls

| Action | Input |
|--------|-------|
| Move   | `W` `A` `S` `D` |
| Aim    | Mouse |
| Shoot  | Left click (hold) |
| Dash   | Right click |
| Toggle debug overlay | `Tab` |

---

## How it works

```
World (world.gd)                  - connects to the relay, host/join, spawns players, keeps score
├── MultiplayerSpawner            - replicates Player instances to every peer
├── Level / Spawnpoints           - arena and spawn locations
└── Player (player.gd)            - one per peer; authority = that peer's ID
    ├── GunPivot / Gun (gun.gd)   - shoot() RPC, emits bullet_fired
    ├── HUD                       - score, dash bar, respawn countdown, victory panel
    └── HealthDisplay (TileMap)   - hearts
Bullet (bullet.gd)                - hits are detected on the host only, then take_damage RPC to the target
Ghost (ghost.gd)                  - fading afterimage used by the dash
```

**A kill, step by step:**
1. The shooter calls `gun.shoot.rpc()`, so a bullet appears on every peer.
2. The host's copy of the bullet detects the hit and sends `take_damage` to the victim's owner.
3. When the victim's health reaches 0, `world.add_score` runs on the host.
4. The host sends the updated scoreboard to everyone, and calls `end_game` when someone reaches 3 points.

---

## Running the project

1. Install **[Godot 4.5](https://godotengine.org/download)** (standard version, not .NET).
2. Clone the repo and open `project.godot` in Godot.
3. Press **F5** to run.
4. One player clicks **Host**, which copies the lobby code to the clipboard. The others paste that code and click **Join**.

To test on one machine, go to **Debug → Customize Run Instances**, enable multiple instances, and run.

> **Note:** online play depends on the public NodeTunnel relay (`relay.nodetunnel.io:9998`). If that relay is offline, the lobby stays on "Loading…".

---

## Project structure

```
.
├── World/              # Main scene, match logic, debug performance overlay
├── Player/             # Player controller, HUD, gun
├── Bullet/             # Projectile
├── Ghost/              # Dash afterimage
├── assets/             # Sprites, tiles, sound effects
├── addons/nodetunnel/  # Third-party relay networking plugin
└── project.godot
```

---

## Credits

- Pixel art and sound effects: [Kenney](https://kenney.nl), CC0 (see `assets/LICENSE-Kenney.txt`)
- Arena tileset: [Cainos: Pixel Art Top Down - Basic](https://cainos.itch.io/pixel-art-top-down-basic)
- Networking relay: [NodeTunnel](https://github.com/curtjs/nodetunnel) by curtjs
- Sound effect `teleport.wav` by *fins* on [Freesound](https://freesound.org/s/172206/)
