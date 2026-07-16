# Development Status — Rise of the Hero

**Last updated:** 2026-07-16  
**Engine:** Godot 4.4 (Forward Plus) · validated also against 4.7 headless  
**Current build focus:** Seamless open-world campaign (Village → Demon Castle)  
**Playable entry:** Main Menu → New Game → `scenes/levels/open_world/open_world.tscn`  
**Latest commit:** `eb0aab5` — playable open-world campaign systems  

---

## Summary

The game is a **playable fantasy FPS RPG vertical-to-campaign slice** in one seamless open world. New Game starts in the Village with starter gear, crafting materials, and access to the full systems loop: combat, loot, equipment, crafting, side quests, world events, audio, and a **five-chapter main story** ending at the Demon King.

**Roughly playable loop today:** Elder → Chapter I → Forest Guardian (Verdant Fragment) → Cave / Spider Queen → Ruins / Ancient Knight → Corrupted Lands / Demon General → four fragments unlock Demon Castle → Demon King (multi-phase) → ending card.

Graybox world still exists as legacy; **it is not the New Game entry anymore.**

---

## Playable Loop (today)

1. Launch → **Main Menu** → **New Game**
2. Spawn in **Village** with **75 gold**, **Rusty Sword**, common starter armor rolls, **2 Health Potions** (hotbar `1`), crafting mats
3. Talk to **Elder** (Chapter I), plus Merchant / Blacksmith / Healer / Alchemist / quest givers
4. Explore zones: Village → Great Forest → Cave → Ruins → Swamp → Corrupted Lands → (gated) Demon Castle
5. Fight slimes/wolves, clear **story bosses**, gather **Key Fragments**
6. Craft at forge / alchemy; take side quests; ambient **world events** while traveling
7. Use **I / J / 1–8 / Esc** — inventory, Quests + Codex, potions, pause + save
8. Death → respawn in village (soft gold penalty); Continue restores save

---

## Working Systems

### Core / architecture

| System | Status | Notes |
|---|---|---|
| Autoloads | Done | EventBus, GameManager, InventoryManager, QuestManager, SaveManager, AudioManager, CraftingManager, WorldEventManager, LoreManager, DataRegistry |
| Components | Done | Health, Hitbox, Hurtbox, Interactable, LootDrop |
| Data resources | Done | Items, enemies, bosses, shops, loot, recipes, areas, level curve |
| Catalogs | Done | Main story, side quests, crafting recipes, world events, lore, audio |

### Player / combat / equipment

| System | Status | Notes |
|---|---|---|
| FPS controller | Working | Move, look, jump, footsteps SFX |
| Melee combat | Working | Attack / block / dodge; weapon-scaled damage |
| Stats / XP / level-up | Working | HUD + level-up SFX |
| Equipment (6 slots) | Working | Rarity rolls via EquipmentGenerator; compare/unequip in inventory |
| Death / respawn | Working | Village respawn, ~10% gold loss |

### World / exploration

| System | Status | Notes |
|---|---|---|
| Open world | Working | Authored heightfield + regions; single scene, no load screens |
| Zone volumes | Working | HUD zone label; Demon Castle gated by 4 fragments |
| Enemy / boss spawns | Working | Regional trash + 5 story bosses |
| World events | Working | Ambient toasts; merchant, ambushes, treasure, village defense, etc. |
| Chunk streamer | Present | Disabled by default (world fully resident) |

### Story / quests / lore

| System | Status | Notes |
|---|---|---|
| Main campaign (5 chapters) | Working | Elder-driven; auto progress + rewards |
| Story bosses | Working | Forest Guardian, Spider Queen, Ancient Knight, Demon General, Demon King |
| Key Fragments | Working | Verdant / Venom / Ashen / Abyssal; castle unlock at 4/4 |
| Ending sequence | Working | Post–Demon King ending card → title |
| Side quests (~40) | Working | Village / Forest / Dungeon / Endgame; kill/collect/find/deliver/explore |
| Quest Journal (`J`) | Working | Quests tab + Codex (lore) tab |
| Quest progress | Working | Kill / explore / collect / find / deliver / talk hooked |

### Crafting / economy

| System | Status | Notes |
|---|---|---|
| Crafting | Working | Forge + Alchemy; missing mats shown; inventory integration |
| Blacksmith | Working | Forge crafting + optional gold upgrades from forge UI |
| Merchant / shops | Working | Buy/sell; traveling merchant via world events |
| Alchemist / Healer | Working | Potions craft / full heal |

### Audio

| System | Status | Notes |
|---|---|---|
| AudioCatalog + AudioManager | Working | Path-based registry; easy WAV swap |
| Player / enemy / UI / boss cues | Working | Placeholders in `audio/` |
| Dual ambient beds | Working | Region primary + wind/river secondary |

### Save / load

| System | Status | Notes |
|---|---|---|
| JSON save | Working | Position, stats, inventory, equipment, quests, lore, fragments, bosses, chests, playtime |
| Continue / Pause Save | Working | Slot `user://save_slot_1.json` |

### UI

| Screen | Status |
|---|---|
| HUD, Pause, Inventory, Hotbar | Working |
| Quest Journal + Codex | Working |
| Dialogue, Shop, Crafting, Chest, Boss bar | Working |
| Ending screen | Working |
| Shared panel kit (`ui/common/`) | Done |

---

## Partial / incomplete

| System | Reality |
|---|---|
| **Art identity** | Open-world regions + NPCs/enemies/chests/sword dressed with Kenney + KayKit meshes (see `ART_PASS_REPORT.md`). Hit-flash still tints hidden capsules; slime/wolf remain cute stand-ins |

| **Boss combat depth** | Melee + charge patterns; telegraphs are color flashes; Demon King has stronger multi-phase messaging |
| **Patrol AI** | Still largely inert (`patrol()` stub) |
| **World event density** | Functional but placeholder presentation (beacons + toast) |
| **Save world fidelity** | Managers + player restore; live pickups / trash enemies not fully snapshotted |
| **Graybox scene** | Legacy; superseded by open world for New Game |
| **AreaData travel graph** | Soft unlocks + fragment gate; authored area metas underused for pathing |

---

## Not started / later polish

- Full Kenney mesh replacement for village / forest / interiors  
- Unique boss models / VFX / camera juice  
- AOE / projectile boss attacks  
- Automated tests  
- Localization  
- Multiple save slots / settings menu (volumes wired in AudioManager API)

---

## Bugs & Known Issues

### Medium
1. **Patrol AI inert** — enemies do not patrol between points.  
2. **GDD control mismatch** — Space = Jump, Shift = Dodge (design doc may differ).  
3. **Presentation** — Kenney/KayKit art pass applied; audio still placeholder-tier.

### Low / tech debt
4. Thin authored level stub scenes unused by New Game.  
5. Combat arena leftover, not the entry path.  
6. Minimal hit VFX / polish juice.  
7. Large Kenney packs inflate repo size.

---

## Milestone status

| Milestone | Goal | Status |
|---|---|---|
| **M1 — Combat prototype** | FPS fight loop | ✅ Done |
| **M2 — Gameplay loop** | Kill → loot → buy → equip → craft | ✅ Done |
| **M3 — Vertical slice** | Village ↔ Forest ↔ Guardian + systems | ✅ Systems done; art polish remaining |
| **M4 — Full campaign** | Cave → Demon King + seals | ✅ Playable campaign loop in open world |
| **M5 — Content ship** | Art pass, audio finals, balance, QA | 🟡 Art pass done; audio/balance/QA remain |


---

## Recommended next steps

1. **Audio finals / balance / QA** — art pass complete (`ART_PASS_REPORT.md`)
2. **Audio finals** — swap placeholder WAVs listed in `audio/AUDIO_ASSETS.txt`  
3. **Boss identity** — unique meshes / clearer telegraphs per guardian  
4. **Balance pass** — chapter pacing, drop rates, event frequency  
5. **Polish** — patrol AI, VFX, settings UI, save slots  

Philosophy: campaign systems are in; ship readiness is mostly presentation and tuning.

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
| J | Quest Journal / Codex |
| 1–8 | Hotbar use |
| Esc | Pause (save / quit) · leave menus |

---

## Key paths

| Area | Path |
|---|---|
| Entry | `ui/menus/main_menu.tscn`, `scripts/autoload/game_manager.gd` |
| Open world | `scenes/levels/open_world/open_world.tscn`, `scripts/world/open_world*.gd` |
| Main story | `scripts/story/main_story_catalog.gd`, `scripts/story/lore_catalog.gd` |
| Bosses | `scripts/bosses/`, `data/enemies/*`, `scenes/bosses/` |
| Crafting | `scripts/autoload/crafting_manager.gd`, `data/recipes/`, `ui/crafting/` |
| Side quests | `scripts/quests/side_quest_catalog.gd` |
| World events | `scripts/autoload/world_event_manager.gd`, `scripts/events/` |
| Audio | `scripts/audio/audio_catalog.gd`, `scripts/autoload/audio_manager.gd`, `audio/` |
| Save | `scripts/autoload/save_manager.gd`, `scripts/save/save_data.gd` |
| Design source | `GAME_DESIGN_DOCUMENT.md` |
