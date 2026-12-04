# BAYLINE

An **original open-world crime adventure** for laptop, desktop and mobile, built with **Godot 4.3**.
Drive, hustle and outsmart the heat across Costa Verde — a neon-soaked port city.

> 100% original IP. Every asset (world, code, audio) is procedural or generated in-repo.
> No third-party or licensed content. Mechanically inspired by the open-world sandbox
> genre; legally clean for commercial release.

## What's in this build (playable vertical slice)

- **Procedural city** — 9×9 road grid, buildings with collision, neon signs, street lamps, lane markings
- **On-foot & driving** — third-person controller + arcade vehicles with chase cams, engine audio, crash damping
- **Wanted system (1–5 stars)** — heat rises from assaults/hit-and-runs; police AI units spawn, chase, ram and **bust** you (fine = 10% cash); escape by staying out of sight
- **Living streets** — wandering/fleeing pedestrians, ambient traffic, knockdowns, cash drops
- **Courier hustle** — repeatable pickup→delivery timed missions (the revenue-prototype core loop)
- **Day/night cycle**, glow/neon nights, quality settings (Low/Medium/High, dynamic resolution)
- **Mobile-ready** — touch joystick + RUN/CAR/HIT buttons, mobile renderer, dynamic resolution
- **Save system** — autosave every 30s, Continue from main menu, persistent economy
- **Procedural audio** — engine, siren, punch, cash, menu/ambient music (all generated, royalty-free)

## Run it

1. Install [Godot 4.3+](https://godotengine.org/download) (standard build).
2. Open Godot → **Import** → select this folder's `project.godot`.
3. Press **F5** (Play). First run imports assets automatically.

### Controls (desktop)

| Action | Key |
|---|---|
| Move | WASD / Arrows |
| Sprint | Shift |
| Jump | Space |
| Punch | F / Left click |
| Enter / exit vehicle | E |
| Camera | Mouse |
| Pause | Esc |

On Android, controls are on-screen: left-thumb joystick, right-thumb RUN / CAR / HIT.

## Export (laptop/desktop + Android)

See [docs/EXPORT.md](docs/EXPORT.md) for step-by-step Windows/Linux/macOS and Android (APK/AAB) build instructions.

## Project layout

```
project.godot          Godot project (mobile renderer, 1280x720, landscape)
scenes/                main_menu.tscn, world.tscn (thin roots — everything is built in code)
scripts/
  game_state.gd        autoload: economy, heat, touch input bus, save/load
  world.gd             orchestrator: wanted loop, police population, courier, day/night
  city_builder.gd      procedural city (MultiMesh buildings, lamps, lane dashes)
  player.gd            on-foot controller, camera, punch, vehicle enter/exit
  vehicle.gd           arcade driving base (player-drivable)
  police.gd            pursuit AI + siren + light bar
  traffic_car.gd       ambient traffic
  npc.gd               pedestrians: wander / flee / knockdown / cash drops
  cash_pickup.gd       collectible money
  hud.gd               HUD, minimap, toasts, busted overlay, pause, touch controls
  main_menu.gd         title screen
assets/audio/          procedurally generated WAVs
assets/city/           Kenney CC0 buildings, pavement, trees (see ASSETS.md)
assets/models/         Quaternius CC0 cars + animated characters (see ASSETS.md)
docs/                  GDD, monetization, export guides
```

All 3D models are CC0 public-domain packs; sources and licenses are listed in
[ASSETS.md](ASSETS.md).

## Testing

The project ships with a headless smoke test that boots the real world and exercises
every gameplay system (spawning, driving, enter/exit, punch -> heat -> police -> bust,
courier missions, NPC/traffic movement, day/night, save/load):

```bash
godot --headless --path . res://tests/smoke_test.tscn
```

Exit code 0 = all checks passed. Also validated with `gdparse` (gdtoolkit) for syntax CI.

A second headless check, `res://tests/model_check.tscn`, verifies the CC0 model
integration specifically (skinned animated player, real car models on every
vehicle, building meshes loaded, pedestrian height normalization):

## Design & business docs

- [docs/GDD.md](docs/GDD.md) — game design document and full feature roadmap (slice → shippable → expansion)
- [docs/MONETIZATION.md](docs/MONETIZATION.md) — pricing models, storefronts, revenue projections
- [docs/EXPORT.md](docs/EXPORT.md) — build & store submission guide

## Legal note

This project intentionally shares **no expression** with any existing title: no names, maps,
characters, art, audio, or UI from any commercial game. Genre mechanics (open world, wanted
stars, driving, missions) are not copyrightable, but all content here is original. Do not
add third-party assets without checking their license.
