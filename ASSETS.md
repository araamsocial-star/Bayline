# Third-Party Assets

All 3D models in Bayline are CC0 (public domain) packs. No attribution is
required, but credit is given anyway.

## City models — Kenney "Starter Kit City Builder"

- Source: https://github.com/KenneyNL/Starter-Kit-City-Builder
- License: CC0 1.0 Universal (https://creativecommons.org/publicdomain/zero/1.0/)
- Files used (`assets/city/`):
  - `building-small-a.glb`, `building-small-b.glb`, `building-small-c.glb`,
    `building-small-d.glb`, `building-garage.glb` (buildings, rescaled per lot)
  - `pavement.glb` (sidewalk slabs)
  - `grass-trees.glb`, `grass-trees-tall.glb` (park greenery)
  - `Textures/colormap.png` (palette texture referenced by the GLBs)

## Vehicle models — Quaternius "Realistic Car Pack"

- Source: https://quaternius.com (mirrored in
  https://github.com/beep2bleep/FreeAssetsByKenneyNLandQuaternius)
- License: CC0 1.0 Universal
- Files used (`assets/models/cars/`): `Cop.fbx`, `Cop_SUV.fbx` (police),
  `Taxi.fbx`, `SUV.fbx`, `NormalCar1.fbx`, `NormalCar2.fbx`,
  `SportsCar.fbx`, `SportsCar2.fbx` (civilian traffic and parked cars)

## Character models — Quaternius "Animated Men / Women Characters"

- Source: https://quaternius.com (mirrored in
  https://github.com/beep2bleep/FreeAssetsByKenneyNLandQuaternius)
- License: CC0 1.0 Universal
- Files used (`assets/models/characters/`): `Male_Shirt.fbx`, `Male_Casual.fbx`,
  `Male_Suit.fbx`, `Female_Casual.fbx`, `Female_Dress.fbx`,
  `Female_TankTop.fbx` — each with idle / walk / run / punch clips, retargeted
  at runtime by `scripts/character_model.gd`

## Integration notes

- Both FBX packs are authored with forward = +Z; Bayline actors face -Z, so
  `CarModels` / `CharacterModels` wrap every model in a 180-degree Y flip.
  If a model ever appears to walk backwards, that constant is the fix.
- Characters are T-posed at ~4.84 units; `CharacterModels.create()` measures
  the combined AABB and rescales to a per-actor height (1.75 m player default,
  1.62-1.82 m pedestrians) with feet at the origin.
- Buildings keep their 1x1 unit footprint convention from the kit; lots apply
  non-uniform scale (footprint 13-20 m, height 7-52 m) and axis-aligned
  rotation, with a matching BoxShape3D collider per building.
- All audio under `assets/audio/` is generated procedurally (see `docs/`), no
  third-party sources.

## AI-generated 3D assets (Hugging Face InstantMesh)

- `assets/models/tripo/briefcase.glb` — golden briefcase used by the rare
  cash pickup. Generated with the free HF pipeline: FLUX concept image
  (`assets/models/concept/briefcase_concept.jpg`) -> TencentARC/InstantMesh
  Space -> GLB with baked vertex colors (no textures/materials).
- `scripts/cash_pickup.gd` loads the GLB when present and rescales it to a
  ~0.9 m footprint; the BoxMesh variant remains the fallback and is still
  used for the non-rare cash stack.
- Reproduce more assets (taxi, palm cluster) with
  `python3 automation/hf/generate_assets.py --name <asset>` after generating
  the missing concept image (prompt is printed). The InstantMesh Space runs
  on ZeroGPU: anonymous quota is small and shared; set `HF_TOKEN` env var
  (https://huggingface.co/settings/tokens) for a larger free quota.
- `automation/tripo/generate_assets.py` remains available as an
  alternative pipeline (needs a Tripo3D API key with credits).
