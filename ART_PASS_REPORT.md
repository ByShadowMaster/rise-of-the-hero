# Art Pass Report — Rise of the Hero

**Date:** 2026-07-16  
**Scope:** Visual-only replacement of placeholder geometry and character/prop meshes.  
**Constraints honored:** No gameplay, quest, or save-system changes.

---

## 1. Summary

All seven open-world regions now use denser Kenney (and KayKit CC0) meshes instead of sparse graybox props. NPCs, enemies, bosses, chests, pickups, and the first-person sword use imported GLB/GLTF visuals over hidden placeholder capsules/boxes.

---

## 2. Asset packs installed / used

### Already present
| Pack | Path | Role |
|---|---|---|
| Fantasy Town Kit 2.0 | `assets/kenney_fantasy-town-kit/` | Village buildings, roads, stalls, hedges |
| Mini Forest 1.0 | `assets/kenney_mini-forest/` | Forest trees, camp, archer NPC, bow |
| Modular Dungeon Kit 1.0 | `assets/kenney_modular-dungeon-kit/` | Cave/ruins corridors, floors, gates |
| Modular Cave Kit 1.0 | `assets/kenney_modular-cave-kit/` | Cave mouth, interiors, castle floor |
| Graveyard Kit 5.0 | `assets/kenney_graveyard-kit/` | Ruins/corrupted props, NPC/boss stand-ins |
| Cube Pets 1.0 | `assets/kenney_cube-pets/` | Slime/wolf temporary creature meshes |

### Newly installed this pass (CC0 / free, Kenney-like)
| Pack | Path | Role |
|---|---|---|
| Nature Kit | `assets/kenney_nature-kit/` | Forest/swamp flora, stones, campfire, pots, cliffs |
| Castle Kit | `assets/kenney_castle-kit/` | Demon Castle towers/walls/gates/flags |
| Blocky Characters 2.0 | `assets/kenney_blocky-characters/` | Village NPC variety |
| Mini Dungeon | `assets/kenney_mini-dungeon/` | Chests, barrels, banners, swords, orc boss |
| Platformer Kit | `assets/kenney_platformer-kit/` | Gold coins, hearts (pickup visuals) |
| KayKit Adventurers 1.0 (CC0) | `assets/kaykit_adventurers/` | Knight/Mage/Barbarian NPCs & bosses; swords |

License notes: Kenney packs are CC0. KayKit Adventurers is CC0 (no attribution required).

---

## 3. Region dressing (`open_world_builder.gd`)

| Region | Primary packs | Visual upgrades |
|---|---|---|
| **Village** | Fantasy Town + Nature + Mini Dungeon + Graveyard | Extra cottages, benches, flowers, pots, barrels, smithing blades, hedges, lanterns |
| **Great Forest** | Mini Forest + Nature | Nature trees mixed in, mushrooms, bushes, rocks, camp (tent/fire/log/bow) |
| **Cave Region** | Cave + Dungeon + Mini Dungeon + Nature | Extra rooms, columns, barrels, chest prop, lanterns, cliff/stone accents |
| **Ruined Kingdom** | Graveyard + Castle + Dungeon + Mini Dungeon | More columns, crypts, walls, tower base, stairs, banners, coffins, fire baskets |
| **Swamp** | Nature + Mini Forest + Graveyard | Dark/cone trees, mushrooms, large bushes, more marsh discs, log stack, stones |
| **Corrupted Lands** | Graveyard + Cave + Dungeon + Nature | More graves, coffins, columns, gate, dark trees, banners |
| **Demon Castle** | Castle + Cave + Dungeon + Graveyard + Mini Dungeon | Twin towers, walls, metal/stone gates, flags, stairs, banners, siege ram, floors |

Landmarks (tower/oak/idol/obelisk/spire) now prefer Castle / Nature / Graveyard hero props.

Terrain collision, river/road logic, spawn points, and region volumes were **not** changed.

---

## 4. Entity visual mappings

Implemented via child art scripts (no combat/AI/quest edits):

| Entity | Script | Mesh source |
|---|---|---|
| NPCs | `scripts/art/npc_visual.gd` | Elder→keeper; Merchant→blocky-c; Blacksmith→KayKit Barbarian; Healer→ghost; Alchemist→Mage; Guard→Knight; Farmer/Scholar→blocky; Hunter→forest archer; Seer→vampire |
| Slime | `scripts/art/enemy_visual.gd` | Cube Pets caterpillar |
| Wolf | same | Cube Pets fox |
| Forest Guardian | same | Mini Forest `tree-high` (procedural Model hidden) |
| Spider Queen | same | Cube Pets crab |
| Ancient Knight | same | KayKit Knight |
| Demon General | same | Mini Dungeon orc |
| Demon King | same | Graveyard vampire |
| FP sword | `scripts/art/sword_visual.gd` | Fantasy Town `blade.glb` |
| Chests | `scripts/art/chest_visual.gd` | Mini Dungeon `chest.glb` |
| Pickups | `scripts/art/pickup_visual.gd` | Coin / pot / chalice / urn / sword by item type |

Helper: `scripts/art/visual_model.gd` (`VisualModel.attach`).

Scenes wired: `graybox_npc.tscn`, `enemy_base.tscn`, `player.tscn`, `graybox_chest.tscn`, `chest.tscn`, `item_pickup.tscn`.

---

## 5. Remaining gaps (honest)

| Need | Status | Current stand-in |
|---|---|---|
| True slime blob | No dedicated Kenney slime | Caterpillar (cute mismatch) |
| True wolf | No wolf pack | Fox |
| Spider / insect boss | No spider mesh | Crab |
| Demon humanoid cast | Limited | Orc + vampire |
| Armor sets on player | FPS has no body mesh | N/A (camera-only) |
| Animated chest lid on Kenney mesh | Lid animation still drives hidden graybox lid | Static chest mesh stays closed visually |
| Hit-flash tint | Still applied to hidden capsule | Flash less visible on GLB models |

Suggested follow-up (optional): Quaternius Ultimate Monsters (CC0) for slime/wolf/demon/spider; KayKit armor/weapons extras if desired.

---

## 6. Files touched (code / scenes)

- `scripts/world/open_world_builder.gd` — denser region props + new pack paths  
- `scripts/art/*.gd` — visual attach helpers  
- `scenes/npcs/graybox_npc.tscn`  
- `scenes/enemies/enemy_base.tscn`  
- `scenes/player/player.tscn`  
- `scenes/interactables/graybox_chest.tscn`, `chest.tscn`  
- `scenes/items/item_pickup.tscn`  
- New asset folders listed in §2  

**Not modified:** quest catalogs, save/load, combat numbers, AI, spawn IDs, inventory logic.

---

## 7. How to verify in editor

1. Open project in Godot 4.4 (first open reimports new GLBs).  
2. Run New Game → `open_world`.  
3. Walk Village → Forest → Cave → Ruins → Swamp → Corrupted → Demon Castle.  
4. Confirm NPCs/enemies show Kenney/KayKit meshes; sword is `blade.glb`; chests are Mini Dungeon chests.

---

## 8. Sign-off

Visual art pass complete for the seven listed regions plus characters, weapons, chests, and pickups, using Kenney packs plus free KayKit Adventurers for missing fantasy characters/weapons.
