# BAYLINE — Game Design Document (condensed)

## 1. Pitch

*"Bayline" is an open-world crime adventure for laptop, desktop and mobile: two siblings
on opposite sides of the law hustle across the neon port state of Costa Verde. Drive,
run couriers, pull scores, and manage the Heat Ledger — the city remembers everything
you do, and every faction reacts.*

- **Genre:** open-world action / driving / light RPG
- **Platforms:** Windows, Linux, macOS, Android (iOS later)
- **Engine:** Godot 4.3 (mobile renderer, one codebase)
- **Art direction:** stylized "tropical noir" — teal/magenta grade, neon nights, readable silhouettes (deliberately not photoreal)
- **Session length:** 10–30 min mobile sessions; 1–3 h desktop sessions

## 2. Pillars

1. **Density over size** — a compact, alive city beats an empty huge one.
2. **Consequences persist** — the Heat Ledger remembers *how* you crime, not just that you did.
3. **One-hand-playable on mobile** — auto-camera, three buttons, short mission loops.
4. **Everything is data** — missions, vehicles, factions, radio: config-driven for cheap content scaling.

## 3. Core loop

```
Pick a hustle (courier / repo / score) -> prepare (vehicle, approach) -> execute
   -> heat rises -> escape or bust -> spend money (cars, clothes, safehouse)
      -> story beats unlock via Loyalty (sibling relationship meter)
```

### Systems in this build

| System | Status | Notes |
|---|---|---|
| Procedural city | shipped | 9×9 grid, MultiMesh buildings, neon, lamps |
| On-foot controller | shipped | walk/sprint/jump/punch, mouse-look or auto-cam |
| Arcade vehicles | shipped | enter/exit, chase cam, engine audio, crash damping |
| Wanted system | shipped | heat → 1–5 stars, decay via escape timer |
| Police AI | shipped | spawn per star, pursue, ram, bust + fine |
| Pedestrians & traffic | shipped | wander/flee/knockdown/cash drops |
| Courier missions | shipped | repeatable timed pickup→delivery, scaling reward |
| Economy + saves | shipped | autosave 30s, Continue, persistent stats |
| Mobile controls | shipped | virtual joystick + 3 buttons, mobile renderer |
| Day/night + quality | shipped | 5-min cycle, Low/Med/High, dynamic resolution |

## 4. Roadmap

### Phase 1 — Shippable indie (target: +6–9 months)
- Story: 5 acts, ~4–6 h, 3 endings driven by **Loyalty + Heat Ledger**
- Districts: 3 (port, swamp edge, old town) via streaming
- 6 heists with 2–3 approaches (loud / silent / inside man)
- 25–40 vehicles w/ handling classes; 10–15 weapons incl. non-lethal
- In-game phone (Wave): missions, garage, radio, settings
- Original radio: 3–5 stations, royalty-free/commissioned tracks
- Monetization hooks: premium build + demo

### Phase 2 — Live/expanded (target: +12–18 months)
- Heat Ledger v2: faction memory (cops / cartels / corporations react differently)
- Sibling protagonist switching (co-op-able architecture)
- Property & business ownership (passive income sink)
- Google Play / Steam achievements, cloud saves
- Optional rewarded ads (mobile F2P variant) — never mid-mission

## 5. Technical notes

- **Renderer:** `mobile` (works on desktop too); dynamic resolution scaling per quality tier
- **World:** procedural generation seeded per-block (deterministic), collision bodies per block
- **Crowds:** ~24 active pedestrian agents + 12 traffic cars; LOD behaviors; MultiMesh statics
- **Audio:** all WAVs generated from synthesis scripts; positional 3D for sirens/engines
- **Input:** unified input bus (`Game.touch_move`, consume-pattern edge buttons) — desktop & mobile share one code path
- **Testing:** CI-able via `gdparse`/`gdlint` (gdtoolkit); headless Godot smoke tests planned

## 6. Risks

| Risk | Mitigation |
|---|---|
| Scope creep (the genre's classic killer) | slice-first roadmap; every system ships behind a mission |
| Mobile thermals | dynamic resolution, capped NPC counts, no volumetrics |
| Content cost | procedural + data-driven; art outsourcing only for hero assets |
| Platform rejection (violence) | non-lethal options, no gore, ratings plan (ESRB Teen / PEGI 16 target) |
