# Development Status — Rise of the Hero

**Last updated:** 2026-07-15  
**Engine:** Godot 4.4 (Forward Plus)  
**Current build focus:** Graybox vertical slice (Village → Forest → Dungeon → Boss)  
**Playable entry:** Main Menu → New Game → `scenes/levels/graybox/graybox_world.tscn`

---

## Summary

The game is past the combat-arena-only prototype. **New Game loads a connected graybox world** where you can explore, fight, talk to NPCs, shop, open chests, fight the Forest Guardian, use inventory/hotbar UI, and save/load.

**Roughly playable loop today:** spawn in Village → talk/shop/heal → walk Forest → Dungeon → Boss Arena → defeat Forest Guardian → save & continue.

Still unfinished for a content ship: Kenney art, audio, quest objective hooks, death/retry, patrol AI, and all areas/bosses after the first guardian.

---

## Playable Loop (today)

1. Launch → **Main Menu** → **New Game**
2. Start in **Village** with **75 gold**, **Rusty Sword** equipped, **2 Health Potions** on hotbar `1`
3. Talk to **Elder** (main quest accept), **Merchant** (buy/sell), **Blacksmith** (upgrade Rusty → Iron for 50g), **Healer** (full heal)
4. Open village/forest/dungeon/boss **chests** (loot UI → Take All)
5. Walk north: **Forest** (slimes/wolves) → **Dungeon** → **Boss Arena**
6. Fight **Forest Guardian** (500 HP, melee + charge, boss bar, key fragment + rewards)
7. Use **I / J / 1–8 / Esc** for inventory, quests, potions, pause + save
8. **Continue** restores position, inventory, gold, progress, and defeated bosses

Sandbox arena `scenes/main/combat_arena.tscn` still exists but is **not** the New Game entry.

---

## Working Systems

### Core / architecture

| System | Status | Notes |
|---|---|---|
| Autoloads | Done | EventBus, GameManager, InventoryManager, QuestManager, SaveManager, AudioManager, DataRegistry |
| Components | Done | Health, Hitbox, Hurtbox, Interactable, LootDrop |
| Data resources | Done | Items, enemies, bosses, shops, loot tables, quests, areas, level curve |
| Folder layout | Done | `assets/`, `scenes/`, `scripts/`, `ui/`, `data/`, etc. |

### Player / combat

| System | Status | Notes |
|---|---|---|
| FPS controller | Working | WASD, mouse look, jump, gravity |
| Sword attack | Working | Mesh + swing (LMB); damage scales with equipped weapon |
| Hit detection | Working | Area + shape query |
| Block / dodge | Working | RMB ~50% damage; Shift invuln frames |
| Player health / stats / XP | Working | Level curve; HUD updates |
| Kill rewards | Working | XP + gold via ExperienceSystem |

### World / exploration

| System | Status | Notes |
|---|---|---|
| Graybox world | Working | Village → Forest path → Dungeon → Boss arena (primitives) |
| Zone volumes | Working | HUD zone label |
| Enemy spawns | Working | Slimes + wolves; boss spawn |
| Area unlock API | Partial | Exists; graybox unlocks all zones for playtest |
| Authored level scenes | Stubbed | `village.tscn`, `forest.tscn`, etc. are thin shells — not used as entry |

### Enemies / boss

| System | Status | Notes |
|---|---|---|
| Enemy AI FSM | Working | Idle → Chase → Attack → Return |
| Slime / Wolf | Working | Data + scene; capsule placeholders |
| Death loot | Working | World pickups via LootDropComponent + `item_pickup.tscn` |
| Forest Guardian | Working | Unique placeholder model; 500 HP; melee + charge; phases; boss HUD |
| Boss rewards | Working | Ancient Key Fragment + unique item; loot table; registers defeat for save |
| Patrol AI | Broken / stub | `patrol()` stands still; Idle never enters Patrol |

### NPCs / economy

| System | Status | Notes |
|---|---|---|
| Elder | Working | Dialogue + accepts main quest |
| Merchant | Working | Opens shop UI (buy/sell) |
| Blacksmith | Working | Upgrade UI (Rusty → Iron) |
| Healer | Working | Restores player HP |
| Dialogue UI | Working | Bottom banner, Control-only |
| Shop UI | Working | Two-column sell / buy |

### Inventory / loot / chests

| System | Status | Notes |
|---|---|---|
| Inventory UI (`I`) | Working | Grid, equip, use potion, assign hotbar |
| Hotbar (`1`–`8`) | Working | HUD bar; potions default to slot 1 |
| World pickups | Working | Gold / potion / quest item orbs |
| Chests | Working | Lid anim + loot tables by zone |
| Chest UI | Working | Take All; leftovers drop as pickups; opened IDs saved |

### Save / load (JSON)

| System | Status | Notes |
|---|---|---|
| Save file | Working | `user://save_slot_1.json` |
| Snapshot | Working | Position, rotation, health, stats, gold, inventory, hotbar, quests, unlocked areas, chests, defeated bosses, playtime |
| Continue | Working | Restores managers + deferred player restore |
| Pause Save | Working | Notice + button feedback |

### UI (Control nodes)

| Screen | Status | Notes |
|---|---|---|
| Player HUD | Working | HP, XP, level, gold, hotbar, interact, toasts |
| Pause menu | Working | Resume / Save / Quit to menu |
| Inventory | Working | Shared panel frame |
| Quest Journal (`J`) | Working | List + detail + objectives display |
| Dialogue / Shop / Chest / Boss bar | Working | Wired in graybox |
| Shared UI kit | Done | `ui/common/` — panel_frame, item_slot, stat_bar, gold_counter, hotbar, UiStyle |

---

## Partial / incomplete

| System | Reality |
|---|---|
| **Quests** | Accept + journal work. `QuestManager.report_progress()` is **never called** from combat/exploration. Objective targets still point at late-game IDs. Quest completion rewards not auto-granted. |
| **Boss combat depth** | Melee + charge only (no AOE / projectiles / telegraphs beyond color flash). |
| **Area gates** | Unlock signals exist; graybox does not gate Forest/Dungeon/Boss. |
| **Doors** | `door.tscn` exists; unused in open graybox layout. |
| **Blacksmith polish** | Functional, less styled than shop. |
| **Enemy identity** | Capsules + tints; guardian has custom graybox model only. |
| **Save world fidelity** | Player + managers restore; live world pickups / enemy lives are not fully snapshotted (bosses/chests are). |

---

## Not started / stubbed

- Kenney asset packs (folders empty `.gitkeep`)
- Audio content — `AudioManager` API only; no music/SFX callers or packs
- Cave / Ruins / Corrupted Lands / Demon Castle playable content
- Bosses: Spider Queen, Ancient Knight, Demon General, Demon King
- Side quests, secrets, lore books
- Player death **retry/respawn** (GAME_OVER → Esc to menu only)
- Automated tests
- Full Demon Castle gate using 4 key fragments (fragment count increments on boss defeat; no castle yet)

---

## Bugs & Known Issues

### High
1. **Quest progress never advances from gameplay** — journal shows objectives, but kills/boss wins do not call `report_progress`.
2. **No in-run respawn** — death ends the run until main menu.

### Medium
3. **Patrol AI inert** — enemies never patrol.
4. **GDD control mismatch** — design doc may say Space = Dodge; build uses Space = Jump, Shift = Dodge.
5. **Main quest objectives misaligned** with current graybox (Forest Guardian vs Demon King target).
6. **Graybox unlocks all areas** — hides real gating until authored levels return.

### Low / tech debt
7. Thin level stub scenes unused by New Game.  
8. Combat arena redundant as entry wrapper.  
9. Minimal VFX / hit juice / level-up celebration.  
10. No unit or integration tests.

---

## Milestone status (revised)

| Milestone | Goal | Status |
|---|---|---|
| **M1 — Combat prototype** | FPS fight loop | ✅ Done (also absorbed into graybox) |
| **M2 — Gameplay loop** | Kill → loot → buy → equip | ✅ Largely playable in graybox |
| **M3 — Vertical slice** | Village ↔ Forest ↔ Guardian with art | 🔄 Systems + graybox done; **art/authored maps missing** |
| **M4 — Full game** | Cave → Demon King | ❌ Not started |

### Milestone 3 remaining (to call vertical slice “content complete”)
1. Import Kenney Fantasy Town + Forest kits  
2. Replace graybox shells with authored Village / Forest / arena  
3. Wire quest progress to Forest Guardian + fragment + rewards  
4. Death/retry at village  
5. Light audio pass  

### Milestone 4 (later)
Cave (Spider Queen), Ruins (Ancient Knight), Corrupted Lands (Demon General), Demon Castle + Demon King, side content, secrets.

---

## Recommended next steps

1. **Quest wiring** — `report_progress` on enemy/boss death; fix objective IDs; grant rewards  
2. **Death/retry** — reload graybox or respawn in village with soft penalty  
3. **Kenney import** — replace primitives for M3 presentation  
4. **Audio hooks** — combat + UI + boss sting via AudioManager  
5. **Only then** expand to Cave / next bosses  

Philosophy: finish the systems already running in graybox before widening scope.

---

## Quick Reference — Controls

| Input | Action |
|---|---|
| WASD | Move |
| Mouse | Look |
| Space | Jump |
| LMB | Sword attack |
| RMB | Block |
| Shift | Dodge |
| E | Interact / talk / open chest |
| I | Inventory |
| J | Quest Journal |
| 1–8 | Hotbar use |
| Esc | Pause (save / quit) · leave menus |

---

## Key paths

| Area | Path |
|---|---|
| Entry | `ui/menus/main_menu.tscn`, `scripts/autoload/game_manager.gd` |
| Graybox | `scenes/levels/graybox/graybox_world.tscn`, `scripts/world/graybox_*.gd` |
| Player | `scripts/player/player_controller.gd`, `scripts/combat/sword_weapon.gd` |
| Boss | `scripts/bosses/boss_base.gd`, `forest_guardian.gd`, `data/enemies/forest_guardian.tres` |
| Save | `scripts/autoload/save_manager.gd`, `scripts/save/save_data.gd` |
| UI kit | `ui/common/`, `ui/hud/`, `ui/inventory/`, `ui/shops/`, `ui/chest/`, `ui/quests/`, `ui/boss/` |
| Design source | `GAME_DESIGN_DOCUMENT.md` |
