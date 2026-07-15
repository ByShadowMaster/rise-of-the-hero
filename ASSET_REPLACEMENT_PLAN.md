# Asset Replacement Plan — Rise of the Hero

**Created:** 2026-07-15  
**Scope:** Map every current graybox / placeholder visual to a specific imported Kenney GLB.  
**Constraint:** Documentation only — no gameplay, scripts, or scene wiring changed by this plan.  
**Preferred import format:** `Models/GLB format/*.glb` (Godot-ready). OBJ/FBX duplicates exist but are not the target path.

---

## 1. Imported Kenney inventory

| Pack | Path | GLB models | Role for this game |
|---|---|---|---|
| Fantasy Town Kit 2.0 | `assets/kenney_fantasy-town-kit_2.0/` | 167 | Village buildings, plazas, roads, stalls, props |
| Mini Forest 1.0 | `assets/kenney_mini-forest_1.0/` | 22 | Forest trees, rocks, camps, bridge |
| Modular Dungeon Kit 1.0 | `assets/kenney_modular-dungeon-kit_1.0/` | 39 | Dungeon corridors, rooms, gates, stairs |
| Modular Cave Kit 1.0 | `assets/kenney_modular-cave-kit_1.0/` | 40 | Boss arena / cave-like stone interiors |
| Graveyard Kit 5.0 | `assets/kenney_graveyard-kit_5.0/` | 91 | Atmosphere props, NPCs stand-ins, crypt/doors, lanterns |
| Cube Pets 1.0 | `assets/kenney_cube-pets_1.0/` | 24 | Temporary stylized creature meshes |

Empty reserved folders (no Kenney content yet): `assets/environment/`, `assets/models/`, `assets/textures/`, `assets/kenney/`.

**Shared texture note:** each kit’s GLBs typically reference that pack’s colormap under  
`Models/GLB format/Textures/colormap.png` (when present). Do not mix pack textures across models.

---

## 2. Replacement principles

1. **One source of truth per kit zone** — Village = Fantasy Town; Forest = Mini Forest (+ Town trees if needed); Dungeon = Modular Dungeon; Boss Arena = Modular Cave (+ Graveyard accents).
2. **Keep collision / scripts** — replace only `MeshInstance3D` / visual roots; leave `CharacterBody3D`, Areas, SpawnPoints, Interactables untouched.
3. **Scale in editor** — Kenney kits are often ~1 unit tile; graybox boxes are large. Expect scale factors ≈ `2–4` on environment modules; characters/creatures ≈ `1.5–3`.
4. **No gameplay retune** in this phase — only visuals.
5. **Gaps called out honestly** — if no Kenney mesh fits (true treasure chest, potion bottle, slime blob), mark **GAP** and list best temporary stand-in.

---

## 3. Placeholder → asset map

Paths below are relative to the project root. Always use the GLB under `Models/GLB format/`.

### 3.1 Village geometry (`scripts/world/graybox_builder.gd` → `_build_village`)

| Placeholder (current) | Scene / source | Replace with | Notes |
|---|---|---|---|
| Village ground slab `48×1×40` | Urban box floor | `assets/kenney_fantasy-town-kit_2.0/Models/GLB format/road.glb` tiled | Use road + `road-curb.glb` edges |
| House A `(-12,1.5,-6)` cube | Box house | Compose: `wall-wood.glb` ×4 + `roof-gable.glb` + `wall-wood-doorway-square.glb` | Or simpler single footprint: walls + `roof.glb` |
| House B `(12,1.5,-6)` cube | Box house | Same kit: `wall.glb` + `roof-high-gable.glb` + `wall-doorway-square.glb` | Stone look contrast vs wood house |
| House C `(-12,1.5,8)` cube | Box house | `wall-wood.glb` + `roof-point.glb` + `chimney.glb` | Smaller cottage |
| House D `(12,1.5,8)` cube | Box house | `wall-wood.glb` + `roof-flat.glb` + `stall-red.glb` nearby | Workshop vibe for blacksmith adjacency |
| Plaza accent slab `(0,0.05,0)` | Flat box | `fountain-round.glb` (center) + `road.glb` around | Visual landmark for NPC cluster |
| North gate pillars `(±4,2,-19)` | Accent boxes | `pillar-stone.glb` ×2 + `wall-arch.glb` or `hedge-gate.glb` | Village → forest exit |
| Zone label “VILLAGE” | Label3D | Keep Label3D or remove once unique architecture reads clearly | Optional polish |

### 3.2 Path to forest (`_build_path_to_forest`)

| Placeholder | Replace with | Notes |
|---|---|---|
| Path slab `(0,-0.5,-32)` `10×1×24` | `assets/kenney_fantasy-town-kit_2.0/Models/GLB format/road.glb` (tiles along −Z) | Edge with `road-edge.glb` / `road-curb.glb` |
| Optional border props | `fence.glb`, `lantern.glb` | Spacing every ~6–8 units |

### 3.3 Forest geometry (`_build_forest`)

| Placeholder | Replace with | Notes |
|---|---|---|
| Forest ground `56×1×52` @ z≈−70 | `assets/kenney_mini-forest_1.0/Models/GLB format/patch-grass.glb` tiled | Dirt trail: `patch-dirt.glb` |
| Tree cylinders (9 spots) | `tree.glb` / `tree-high.glb` alternating | From Mini Forest (primary). Alt: Fantasy Town `tree-high-crooked.glb` |
| Forest flora accents | `plant.glb`, `stones.glb`, `rocks-low.glb` | Scatter near tree roots |
| Clearing toward dungeon `(0,0.05,-92)` | `patch-dirt.glb` + `platform.glb` | Approach pad |
| Dungeon mouth pillars/lintel @ z≈−96 | Cave kit: `gate-rock.glb` or `gate.glb` | From `kenney_modular-cave-kit_1.0` |
| Optional camp prop | Mini Forest `tent.glb`, `flag.glb` | Flavor only |

### 3.4 Dungeon geometry (`_build_dungeon`)

| Placeholder | Replace with | Notes |
|---|---|---|
| Approach slab @ z≈−100 | `corridor.glb` | Modular Dungeon |
| Main floor corridor `18×64` | `corridor-wide.glb` / `template-floor.glb` chain | Align modules on −Z axis |
| Outer walls | `template-wall.glb`, `template-wall-corner.glb` | Match corridor width |
| Ceiling strip | `template-wall-top.glb` or omit if kit implies roof | Lighting may need tweaks later (art-only) |
| Side chamber left @ (−14,−118) | `room-small.glb` or `room-small-variation.glb` | Chest A location |
| Side chamber right @ (14,−140) | `room-wide.glb` | Chest B location |
| Pillars (±4 @ −110/−125/−145) | `template-detail.glb` or Graveyard `pillar-square.glb` | Prefer dungeon kit first |
| Boss gate @ z≈−161 | `gate.glb` + `gate-door.glb` | Modular Dungeon |
| Bridge slab into arena | Cave `corridor-transition.glb` | Blend dungeon → cave |

### 3.5 Boss arena geometry (`_build_boss_arena`)

| Placeholder | Replace with | Notes |
|---|---|---|
| Arena floor `36×36` @ z≈−188 | Cave `template-floor-big.glb` / tiled `template-floor.glb` | Modular Cave Kit |
| Rim walls | `template-wall.glb` + `template-wall-corner.glb` | Enclosed ring |
| Center platform | `template-floor-layer-raised.glb` | Boss stands here |
| North back wall | `gate-rock.glb` or `room-large.glb` facade | Dramatic end-cap |
| Atmosphere | Graveyard `fire-basket.glb`, `lantern-candle.glb`, `column-large.glb` | Optional rim props |
| Reward chest spot | See Chests (§3.8) | Keep interactable root |

### 3.6 Combat arena sandbox (`scenes/main/combat_arena.tscn`)

| Placeholder | Replace with | Notes |
|---|---|---|
| Floor box | Dungeon `template-floor-big.glb` | Sandbox only; not New Game entry |
| Cover block | Dungeon `template-detail.glb` or Town `rock-large.glb` | Cover prop |

---

### 3.7 Characters & creatures

| Placeholder | Current mesh | Replace with | Fit quality |
|---|---|---|---|
| Player body | Invisible FPS (camera only) | **No body mesh required** for FPS; keep as-is | N/A |
| Player sword (`player.tscn` Blade/Guard/Hilt boxes) | BoxMesh sword | `assets/kenney_fantasy-town-kit_2.0/Models/GLB format/blade.glb` | Good (weapon-like); may need re-pivot for FP view |
| Elder NPC | Green capsule (`graybox_npc.tscn`) | `assets/kenney_graveyard-kit_5.0/Models/GLB format/character-keeper.glb` | Good elder/warden read |
| Merchant NPC | Capsule (tint) | Graveyard `character-vampire.glb` **or** Town stall pairing + `character-keeper.glb` recolored later | Fair — no dedicated merchant mesh |
| Blacksmith NPC | Capsule | Same `character-keeper.glb` with darker materials / beside `stall.glb` + `blade.glb` prop | Fair stand-in |
| Healer NPC | Capsule | Graveyard `character-ghost.glb` (soft look) **or** reuse keeper | Weak–fair |
| Slime enemy | Capsule (`enemy_base` / slime) | Cube Pets `animal-caterpillar.glb` **or** `animal-crab.glb` | **Temporary only** — no slime pack |
| Wolf enemy | Capsule | Cube Pets `animal-fox.glb` (closest predator) **or** `animal-dog.glb` / `animal-hog.glb` | **Temporary only** — no wolf pack |
| Forest Guardian boss | Cylinder/box golem (`forest_guardian.tscn` Model) | Compose: Mini Forest `tree-high.glb` trunk + Cave `gate-rock.glb` shoulders + Graveyard `pine.glb` antlers | Custom assemble — best available set |
| Enemy world HP bars | Quad meshes | Keep (UI, not Kenney) | Keep |

> **Creature GAP:** Cubepets are stylistically mismatched (cute cube animals vs dark fantasy). Acceptable for Milestone 3 graybox-art pass; plan a dedicated enemy pack later.

---

### 3.8 Interactables

| Placeholder | Current | Replace with | Fit |
|---|---|---|---|
| Chest body/lid (`graybox_chest.tscn`, `chest.tscn`) | Wood boxes | **GAP — no chest in imported packs.** Best temporary stand-ins: Graveyard `coffin-old.glb` (loot trunk vibe) **or** Town `cart.glb` + `planks.glb` lid compose | Temporary |
| Door (`door.tscn`) | Minimal scene | Fantasy Town `wall-wood-door.glb` / `wall-door.glb` **or** Dungeon `gate-door.glb` | Good |
| Village / dungeon gates | Box pillars | Covered in §3.1 / §3.4 | — |

**Chest follow-up (content, not gameplay):** download Kenney *Nature Kit* / *Furniture* pack with crates/chests, or author a small chest mesh. Until then use `coffin-old.glb` tagged as temporary.

---

### 3.9 World pickups (`scenes/items/*`)

| Placeholder | Current | Replace with | Fit |
|---|---|---|---|
| Generic item sphere | SphereMesh | Town `blade.glb` (weapons) / Graveyard `detail-chalice.glb` (quest) / `urn-round.glb` (misc) | Fair |
| Gold pickup | Sphere / tinted | Graveyard `detail-plate.glb` (coin-plate stand-in) **or** keep emissive sphere | **GAP — no coin mesh** |
| Potion pickup | Sphere | Graveyard `detail-chalice.glb` / `candle.glb` | Weak–fair (**GAP — no potion bottle**) |
| Quest item pickup | Sphere | Graveyard `cross.glb` or `detail-bowl.glb` | Fair for “relic” read |

---

### 3.10 Props tied to NPC gameplay spots (recommended set dressing)

These are not separate placeholders today, but should be placed near existing NPC transforms in `graybox_world.tscn`:

| Near NPC | Asset |
|---|---|
| Elder `(… plaza)` | `fountain-round.glb`, `bench.glb` (graveyard) |
| Merchant | `stall-red.glb` or `stall-green.glb`, `cart.glb` |
| Blacksmith | `stall.glb`, `blade.glb`, `wheel.glb` |
| Healer | `lantern.glb`, Graveyard `candle-multiple.glb` |

---

## 4. Zone kit assignment (summary)

```
Village  ...... kenney_fantasy-town-kit_2.0
Path .......... kenney_fantasy-town-kit_2.0 (roads) + lanterns/fence
Forest ........ kenney_mini-forest_1.0 (+ town trees optional)
Dungeon ....... kenney_modular-dungeon-kit_1.0
Boss Arena .... kenney_modular-cave-kit_1.0 (+ graveyard rim props)
NPCs .......... kenney_graveyard-kit_5.0 characters
Creatures ..... kenney_cube-pets_1.0 (temporary)
Weapons ....... fantasy-town blade.glb + mini-forest bow (future archery)
```

---

## 5. Explicit gaps (need future packs or custom art)

| Need | Status in imports | Temporary stand-in |
|---|---|---|
| Treasure chest | Missing | `coffin-old.glb` / `cart.glb` |
| Gold coins / pouch | Missing | emissive sphere or `detail-plate.glb` |
| Potion bottle | Missing | `detail-chalice.glb` |
| True slime mesh | Missing | `animal-caterpillar.glb` |
| True wolf mesh | Missing | `animal-fox.glb` |
| Humanoid hero/NPC variety | Only graveyard cast + forest archer | `character-keeper` / `character-archer` |
| Demon / castle modular set | Missing (M4) | N/A until imported |

Suggested future Kenney packs (not imported yet): **Nature Kit** (chests/crates), **Animated Characters** / fantasy character packs, **RPG items** (coins/potions).

---

## 6. Suggested replacement order (implementation later — not done now)

1. Village + path (Fantasy Town) — biggest first-impression win  
2. Forest trees/ground (Mini Forest)  
3. Dungeon modules (Modular Dungeon)  
4. Boss arena (Modular Cave)  
5. NPC meshes (Graveyard characters)  
6. Sword FP mesh (`blade.glb`)  
7. Enemy temporary pets → later real creature pack  
8. Chest temporary coffin → real chest when pack available  

**Do not change** collision thicknesses, spawn markers, interact ranges, combat numbers, or save IDs during visual swap.

---

## 7. Quick reference — primary GLB picks

| Use | GLB path |
|---|---|
| Village road | `assets/kenney_fantasy-town-kit_2.0/Models/GLB format/road.glb` |
| Village house wall | `.../wall-wood.glb` |
| Village roof | `.../roof-gable.glb` |
| Village fountain | `.../fountain-round.glb` |
| Forest tree | `assets/kenney_mini-forest_1.0/Models/GLB format/tree-high.glb` |
| Forest ground | `.../patch-grass.glb` |
| Dungeon corridor | `assets/kenney_modular-dungeon-kit_1.0/Models/GLB format/corridor-wide.glb` |
| Dungeon room | `.../room-small.glb` |
| Dungeon gate | `.../gate-door.glb` |
| Boss floor | `assets/kenney_modular-cave-kit_1.0/Models/GLB format/template-floor-big.glb` |
| Boss raised pad | `.../template-floor-layer-raised.glb` |
| NPC elder | `assets/kenney_graveyard-kit_5.0/Models/GLB format/character-keeper.glb` |
| Slime temp | `assets/kenney_cube-pets_1.0/Models/GLB format/animal-caterpillar.glb` |
| Wolf temp | `assets/kenney_cube-pets_1.0/Models/GLB format/animal-fox.glb` |
| Sword | `assets/kenney_fantasy-town-kit_2.0/Models/GLB format/blade.glb` |
| Chest temp | `assets/kenney_graveyard-kit_5.0/Models/GLB format/coffin-old.glb` |

---

## 8. Sign-off

- **Analyzed packs:** 6 Kenney kits (383 GLBs).  
- **Mapped placeholders:** graybox world parts, combat arena, NPCs, enemies, boss, chests, door, pickups, player sword.  
- **Gameplay unmodified** by this document.  
- Next action when ready: execute visual swaps per §6 without touching scripts/systems.
