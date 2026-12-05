# BAYLINE

An **original open-world crime adventure** for laptop, desktop and mobile, built with **Godot 4.3**.
Drive, hustle and outsmart the heat across Costa Verde — a neon-soaked port city.

> 100% original IP. All code and audio is generated in-repo; 3D models come from
> CC0 public-domain packs (Kenney, Quaternius — see [ASSETS.md](ASSETS.md)).
> Mechanically inspired by the open-world sandbox genre; legally clean for commercial release.

## What's in this build (playable vertical slice)

- **Realistic city** — 9×9 road grid with real CC0 building models, park greenery, pavement, procedural asphalt with normal mapping, street lamps, lane markings
- **On-foot & driving** — skinned animated characters (walk/run/idle/punch), real car models, arcade vehicles with chase cams, engine audio, crash damping
- **Missions (levels)** — 5 story missions with unlock progression: deliveries, checkpoint races, police escapes; rewards + persistent unlocks
- **Garage** — 6 buyable cars with distinct performance (top speed / acceleration); buy with cash, select your ride, it spawns with you in the world
- **Wanted system (1–5 stars)** — heat rises from assaults/hit-and-runs; police AI units spawn, chase, ram and **bust** you (fine = 10% cash); escape by staying out of sight
- **Living streets** — wandering/fleeing pedestrians, right-hand traffic with self-resolving jams, knockdowns, cash drops
- **Courier hustle** — repeatable pickup→delivery timed missions (the revenue-prototype core loop)
- **AI 3D assets** — rare gold briefcase is a generated GLB (HF InstantMesh pipeline, see ASSETS.md)
- **Debug** — press **B** in-game to spawn a gold briefcase in front of you (for testing the drop model)
- **Retention hooks** — delivery streaks with escalating cash multipliers (up to ×3), daily login bonuses that grow with consecutive days, rare gold briefcase drops from NPCs, close-call near-miss bonuses, animated money count-up + floating reward popups
- **Day/night cycle**, SSAO + SSR + volumetric fog on desktop-high, quality settings (Low/Medium/High, dynamic resolution)
- **Mobile-ready** — touch joystick + RUN/CAR/HIT buttons, mobile renderer, dynamic resolution
- **Save system** — autosave every 30s, Continue from main menu, persistent economy, garage and mission progress
- **Cheat code** — type `admin` on the main menu (or tap the MISSIONS header 5 times on touch) to unlock all missions
- **Procedural audio** — engine, siren, punch, cash, menu/ambient music (all generated, royalty-free)

## Marketing assets

- `marketing/capsule.jpg` — store capsule banner (AI-generated key art)
- `marketing/poster.jpg` — vertical poster
- `marketing/trailer/bayline_trailer.mp4` — 12s 720p trailer (Ken Burns over AI-generated stills, in-game ambient theme)
- `assets/menu/keyart.jpg` — main menu background

All art generated with FLUX (Black Forest API); cars/city models remain CC0 (see ASSETS.md).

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
project.godot          Godot project (Forward+ desktop / mobile renderer, 1280x720, landscape)
scenes/                main_menu.tscn, world.tscn (thin roots — everything is built in code)
scripts/
  game_state.gd        autoload: economy, heat, garage, level progress, touch bus, save/load
  world.gd             orchestrator: wanted loop, police population, courier, levels, day/night
  level_manager.gd     story missions: deliveries / checkpoint races / escapes
  car_catalog.gd       buyable car lineup with per-car performance
  city_builder.gd      city construction (CC0 buildings, asphalt, lamps, lane dashes)
  character_model.gd   animated-character helper (scale normalization, anim lookup)
  car_model.gd         car-model helper (model attach, orientation)
  player.gd            on-foot controller, camera, punch, vehicle enter/exit
  vehicle.gd           arcade driving base (player-drivable, performance-scaled)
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

Two more headless checks: `res://tests/model_check.tscn` (CC0 model
integration: skinned animated player, real car models on every vehicle,
building meshes loaded, pedestrian height normalization) and
`res://tests/menu_check.tscn` (menu panels + buttons present, garage
buy/select logic):

## Design & business docs

- [docs/GDD.md](docs/GDD.md) — game design document and full feature roadmap (slice → shippable → expansion)
- [docs/MONETIZATION.md](docs/MONETIZATION.md) — pricing models, storefronts, revenue projections
- [docs/EXPORT.md](docs/EXPORT.md) — build & store submission guide

## Legal note

This project intentionally shares **no expression** with any existing title: no names, maps,
characters, art, audio, or UI from any commercial game. Genre mechanics (open world, wanted
stars, driving, missions) are not copyrightable, but all content here is original. Do not
add third-party assets without checking their license.
