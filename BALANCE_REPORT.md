# Balance Report — Rise of the Hero

**Date:** 2026-07-16  
**Scope:** XP progression, gold economy, crafting costs, equipment stats, enemy health, boss difficulty, quest rewards  
**Sources:** `data/progression/`, `data/enemies/`, `data/items/`, `data/recipes/`, `data/shops/`, `data/loot_tables/`, `scripts/quests/`, `scripts/story/`, combat/loot runtime code  

This report audits current numbers and recommends concrete adjustments.

**Status (2026-07-16):** Recommended P0–P2 adjustments have been **applied** in data and scripts. Re-playtest with the checklist in §10.

---

## Executive verdict

The campaign **over-rewards XP and gold from quests**, while **combat XP/gold are secondary**. A player who only follows the main story reaches ~**level 12** from chapter rewards alone (3650 XP), before counting trash kills, sides, or events. Gold stacks from **enemy data + loot tables**, so income is roughly **double** what the authored enemy gold ranges imply.

Combat itself is readable early and late: trash dies quickly once gear scales; bosses are long fights that spike hard on **charge attacks**. Economy sinks (shops, blacksmith, death tax) are too weak to drain quest gold.

**Priority fixes:** cut quest XP ~40–55%, remove double gold, stretch the level curve through L15, tone early boss charges, and retune crafting so forge progression leads shops/quest gear handouts.

---

## 1. XP progression

### Current

| Reach level | Cumulative XP | Delta |
|---|---:|---:|
| 2 | 100 | 100 |
| 3 | 200 | 100 |
| 4 | 350 | 150 |
| 5 | 500 | 150 |
| 6 | 750 | 250 |
| 7 | 1000 | 250 |
| 8 | 1400 | 400 |
| 9 | 1900 | 500 |
| 10+ | +500 / level (extrapolated) | 500 |

- Per level: **+10 HP, +2 ATK, +1 DEF** (`default_level_curve.tres`)
- Authored curve covers levels **2–9** only; no hard max level
- Kill XP: slime 10 → demon 22; bosses 250 → 1200

### Analysis

| Path | Approx XP | Resulting level |
|---|---:|---|
| Main story rewards only | 3650 | **~12** |
| Story + light trash (~800) | ~4450 | **~14** |
| Story + many sides | 6000+ | **15+** |

Farming to L5 needs ~50 slime kills — fine for early game — but **story XP makes combat XP optional**. Level stats (+2 ATK/level) compound with weapon upgrades, so overleveling softens every boss.

### Recommended adjustments

1. **Extend authored curve to L15** (replace flat +500 early):

| Reach level | Cumulative XP | Delta |
|---|---:|---:|
| 2 | 120 | 120 |
| 3 | 280 | 160 |
| 4 | 480 | 200 |
| 5 | 750 | 270 |
| 6 | 1100 | 350 |
| 7 | 1550 | 450 |
| 8 | 2100 | 550 |
| 9 | 2750 | 650 |
| 10 | 3500 | 750 |
| 11 | 4400 | 900 |
| 12 | 5450 | 1050 |
| 13 | 6650 | 1200 |
| 14 | 8000 | 1350 |
| 15 | 9500 | 1500 |
| 16+ | last + 1800 × n | — |

2. **Target band by chapter** (combat + story, light sides):

| Chapter / boss | Target level |
|---|---|
| Forest Guardian | 3–4 |
| Spider Queen | 5–6 |
| Ancient Knight | 7–8 |
| Demon General | 9–10 |
| Demon King | 11–13 |

3. **Cut main-story XP ~50%:**

| Quest | Current XP | Recommended |
|---|---:|---:|
| Ch1 | 300 | **140** |
| Ch2 | 450 | **200** |
| Ch3 | 600 | **280** |
| Ch4 | 800 | **360** |
| Ch5 | 1500 | **600** |
| **Total** | **3650** | **1580** |

4. **Cut side-quest XP ~40%** across catalogs (keep relative region scaling).
5. **Bump trash XP ~25%** so exploration still matters: slime 12, wolf 15, spider 18, skeleton 20, demon 28.
6. Optional: **cap level at 20** or raise post-curve step to 1800 so infinite grind does not explode ATK.

---

## 2. Gold rewards & economy

### Current income (typical)

| Source | Gold |
|---|---|
| Starter | 75 |
| Slime kill | enemy 1–4 **+** loot 1–4 → **2–8** |
| Wolf kill | 2–6 **+** 2–7 → **4–13** |
| Story chapters | 200 / 280 / 360 / 450 / **1000** |
| Side quests | ~35–280 each (~40 quests) |
| Chests | village 15–35 → boss chest 100–180 |
| Boss kill | FG 80–140 **+** loot 90–160 → **~170–300** |
| World events | 35–80 |

### Sinks

| Sink | Size |
|---|---|
| Health potion (shop) | 25 |
| Iron sword (shop) | 75 |
| Blacksmith rusty→iron | 50 |
| Death | **10%** gold |
| Sell-back | 50–55% of sell value |

Crafting has **no gold cost**.

### Analysis

- **Double gold on kills** inflates trash farming and obscures intended ranges in `enemy_data`.
- Story gold alone (~2290) buys potions forever; Ch5’s 1000g dwarfs any sink.
- Death tax is negligible once gold stacks into the thousands.

### Recommended adjustments

1. **Remove enemy `gold_reward_*` grants** *or* zero out loot-table `guaranteed_gold` for enemy tables — pick one channel. Prefer: **loot tables only** for trash; keep boss gold on `enemy_data` and set boss loot gold to 0 (or vice versa).
2. After dedupe, target **avg gold per trash kill:** slime ~3, wolf ~5, spider ~5, skeleton ~7, demon ~10.
3. **Story gold (−40%):**

| Quest | Current | Recommended |
|---|---:|---:|
| Ch1 | 200 | **120** |
| Ch2 | 280 | **160** |
| Ch3 | 360 | **220** |
| Ch4 | 450 | **280** |
| Ch5 | 1000 | **500** |

4. **Side quest gold −30%** (same relative curve).
5. **Strengthen sinks:**
   - Potion buy **35**, greater **100**
   - Blacksmith iron upgrade **80**; add steel upgrade **200** (materials optional)
   - Death loss **15%** gold (or 10% + drop a non-unique material)
6. Add **crafting gold fees** on forge recipes (see §3).

---

## 3. Crafting costs

### Current (materials only)

| Recipe | Ingredients | Result vs buy |
|---|---|---|
| Health potion | wood×1, stone×1 | vs shop 25 — **very cheap** |
| Greater potion | venom×2, wood×2 | fair midgame |
| Iron sword | ore×3, wood×2, stone×1 | vs shop 75 / smith 50 — **craft wins** |
| Steel sword | ore×5, fang×2, wood×2 | strong; also quest-granted |
| Knight sword | ore×6, bone×3, stone×3 | fair; also quest-granted |
| Demon slayer | crystal×2, fang×4, bone×2 | **Ch5 also grants the sword** |

Starter kit already includes mats for early craft/potion spam.

### Recommended adjustments

| Recipe | Recommended ingredients | Gold fee |
|---|---|---|
| Health potion | slime_gel×1, wood×1 | **5** |
| Greater potion | venom×2, gel×2, wood×1 | **15** |
| Iron sword | ore×4, wood×2, stone×2 | **25** |
| Steel sword | ore×6, fang×3, wood×2 | **60** |
| Knight sword | ore×8, bone×4, essence×1 | **120** |
| Demon slayer | crystal×3, fang×4, bone×3, heart **or** essence×2 | **200** |

- **Ch5 reward:** keep `demon_slayer_sword` **or** the craft path — not both. Prefer craft as prestige; change Ch5 item to **greater potions ×5 + legendary off-hand** (or unfinished blade needing craft).
- Remove **steel_sword / knight_sword** from side-quest item rewards (replace with mats + gold); let forge own the weapon ladder.

---

## 4. Equipment stats

### Weapon ladder (current)

| Weapon | Damage | CD | Sell / Buy |
|---|---:|---:|---|
| Rusty | 5 | 0.50 | 5 / 20 |
| Iron | 8 | 0.48 | 25 / 75 |
| Steel | 12 | 0.45 | 60 / 180 |
| Knight | 18 | 0.42 | 120 / 360 |
| Demon Slayer | 28 | 0.38 | 300 / 0 |

Effective player ATK = `base_attack + Σ equipment attack` (weapon contributes its damage).

### Rolled armor

| Rarity | ATK | DEF | HP | Sell |
|---|---|---|---|---|
| Common | 0–2 | 0–2 | 0–8 | 8–16 |
| Rare | 2–5 | 2–5 | 8–18 | 20–40 |
| Epic | 5–10 | 5–10 | 18–35 | 50–90 |
| Legendary | 10–18 | 10–16 | 35–60 | 120–220 |

### Analysis

- Steps **5→8→12→18→28** are healthy; gaps grow late (good).
- Legendary armor ATK (10–18) can **rival knight sword** — full legendary set + mid weapon outscales intended boss bands.
- `HealthComponent` uses `max(0, dmg − defense)` → high DEF can **nullify** weak hits (slime 8 vs DEF 8+).

### Recommended adjustments

1. **Weapon damages:** 6 / 10 / 14 / 20 / 30 (slight early bump, keep late spike).
2. **Cap rolled armor ATK** by rarity: common 0–1, rare 1–3, epic 3–6, legendary 6–10 (shift power into DEF/HP).
3. **Minimum damage after defense:** `max(1, dmg − defense)` (or 10% of raw) so trash never ticks for 0.
4. Keep demon slayer as the only weapon that clearly beats full epic sets.

---

## 5. Enemy health & trash combat

### Current trash

| Enemy | HP | ATK | DEF | XP | Gold* |
|---|---:|---:|---:|---:|---|
| Slime | 25 | 8 | 0 | 10 | 1–4 |
| Wolf | 35 | 6 | 1 | 12 | 2–6 |
| Spider | 30 | 9 | 1 | 14 | 2–6 |
| Skeleton | 40 | 10 | 2 | 16 | 3–7 |
| Demon | 55 | 12 | 3 | 22 | 4–10 |

\*Plus loot-table gold today.

### TTK snapshot (no armor ATK)

| Loadout | vs Slime | vs Demon |
|---|---:|---:|
| L1 rusty (15) | 2 hits | 5 hits |
| L6 steel (~32) | 1 hit | 2 hits |

Late trash melts once overleveled. Wolf ATK (6) is oddly **below** slime (8).

### Recommended adjustments

| Enemy | HP | ATK | DEF | XP | Notes |
|---|---:|---:|---:|---:|---|
| Slime | 28 | 7 | 0 | 12 | Slightly tankier, less sting |
| Wolf | 40 | **9** | 1 | 15 | Pack threat; ATK > slime |
| Spider | 36 | 10 | 2 | 18 | Cave step-up |
| Skeleton | 50 | 12 | 3 | 22 | Ruins baseline |
| Demon | 70 | 15 | 4 | 30 | Corrupted gate trash |

Rare event multiplier (HP×1.8, ATK×1.4, XP×2.5) is fine; after XP cut on quests, keep event XP as exploration bait.

---

## 6. Boss difficulty

### Current bosses

| Boss | HP | ATK | DEF | XP | Gold | Charge dmg | Phases |
|---|---:|---:|---:|---:|---|---:|---|
| Forest Guardian | 500 | 18 | 6 | 250 | 80–140 | **28** | 66 / 33 |
| Spider Queen | 650 | 22 | 7 | 350 | 100–170 | 32 | 60 / 30 |
| Ancient Knight | 800 | 26 | 10 | 450 | 120–200 | 36 | 55 / 28 |
| Demon General | 1000 | 30 | 12 | 600 | 160–260 | 42 | 66 / 33 |
| Demon King | 1600 | 36 | 14 | 1200 | 300–500 | **50** | 75 / 50 / 25 |

Phase ≥2 → cooldown ×0.75; ≥3 → ×0.6.

### Hits-to-kill (melee only, no crit)

| Loadout (approx ATK) | FG | SQ | AK | DG | DK |
|---|---:|---:|---:|---:|---:|
| L1 rusty (15) | 56 | 82 | — | — | — |
| L4 iron (24) | 28 | 39 | 58 | 84 | — |
| L6 steel (32) | 20 | 26 | 37 | 50 | 89 |
| L8 knight (42) | 14 | 19 | 25 | 34 | 58 |
| L10 DS (56) | 10 | 14 | 18 | 23 | 39 |

### Analysis

- **HP pools are fine** if level targets in §1 hold (~20–35 meaningful hits at on-band gear).
- **Charge damage** is the real killer: FG charge 28 vs ~100 HP early (often no strong shield yet) is a near one-shot with chip + bad timing.
- Demon King charge 50 + phase haste is appropriate **only** if player is L11–13 with block/dodge mastery.
- Overleveling (current quest XP) turns DK into a slow DPS check, not a threat.

### Recommended adjustments

| Boss | HP | Melee | Charge | DEF | XP | Gold (single channel) |
|---|---:|---:|---:|---:|---:|---|
| Forest Guardian | 450 | 16 | **20** | 5 | 180 | 70–100 |
| Spider Queen | 600 | 20 | **26** | 6 | 260 | 90–130 |
| Ancient Knight | 780 | 24 | 32 | 9 | 360 | 110–160 |
| Demon General | 1050 | 28 | 38 | 11 | 480 | 150–210 |
| Demon King | 1800 | 34 | 45 | 13 | 900 | 250–350 |

- FG: lower HP slightly + much safer charge so chapter 1 teaches patterns.
- DK: **higher HP**, slightly lower charge — longer fight, fewer unfair oneshots.
- Phase haste: phase 2 ×0.85, phase 3 ×0.7 (less frantic than 0.75 / 0.6).
- Ensure potion economy: expect **2–4 potions** for on-band FG; **4–8** for DK.

---

## 7. Quest rewards

### Main story (current → recommended)

| Chapter | Gold | XP | Item notes |
|---|---|---|---|
| Ch1 | 200→**120** | 300→**140** | Keep potions×2 |
| Ch2 | 280→**160** | 450→**200** | Keep greater×1; venom×2 (not 3) |
| Ch3 | 360→**220** | 600→**280** | Keep ore/bone; no free weapons |
| Ch4 | 450→**280** | 800→**360** | crystal×**1** (not 2) — craft needs more hunting |
| Ch5 | 1000→**500** | 1500→**600** | **Remove free demon slayer**; reward mats + potions |

### Side quests — principles

| Issue | Fix |
|---|---|
| Village sides ~50–100 XP each | Cap early sides at **30–50 XP**, **25–45g** |
| `ore_delivery` grants steel sword | Replace with ore×4 + **80g** |
| `signet_return` grants knight sword + legendary shield | Replace sword with bone×3 + crystal×1; shield → **epic** |
| `key_fragment` legendary weapon | Downgrade to **epic** weapon or random rare–epic |
| `guardian_echo` gives heart + essence | Keep unique heart; cut XP 300→**160**, gold 200→**120** |
| Endgame sides 220–400 XP | Scale to **100–180 XP**, gold **100–180** |

World events (35–80g / 40–140 XP) are fine after quest cuts; optionally −20% XP.

---

## 8. Cross-system interactions

| Interaction | Risk | Mitigation |
|---|---|---|
| Quest XP + level ATK + weapon ladder | Bosses trivial | §1 + §7 XP cuts |
| Double gold + weak sinks | Infinite potions | §2 dedupe + sinks |
| Quest weapons + craft + shop | Ladder skipped | Remove quest weapons (§3/§7) |
| Legendary armor ATK | Softens endgame | Cap armor ATK (§4) |
| DEF nullifies hits | Boring trash | Min 1 damage (§4) |
| Ch4 crystals ×2 + Ch5 free DS | Craft obsolete | crystal×1 + no free DS |
| Starter mats | Potion/forge trivial at minute 0 | Starter: wood×4, stone×3, ore×2, gel×2 (cut fangs/venom) |

---

## 9. Implementation priority

| Priority | Change | Effort | Impact |
|---|---|---|---|
| P0 | Deduplicate kill gold | Low | Economy readable |
| P0 | Cut main + side quest XP/gold | Low | Level band restored |
| P0 | FG charge 28 → 20; soft early HP | Low | Chapter 1 fair |
| P1 | Extend level curve to L15 | Low | Long-term pacing |
| P1 | Remove quest weapon grants / Ch5 DS | Low | Crafting matters |
| P1 | Craft ingredient + gold fees | Medium | Economy sink |
| P2 | Trash HP/ATK retune | Low | Zone identity |
| P2 | Armor ATK caps + min damage 1 | Medium | Endgame fairness |
| P2 | Boss HP/charge/phase CD pass | Low | Climax feel |
| P3 | Shop prices / death tax | Low | Polish |

---

## 10. Suggested playtest checklist

After applying P0–P1:

1. **New Game → FG** with only Ch1 + village sides: expect L3–4, 1–2 deaths learning charge, not oneshot loops.
2. **No shop purchases:** craft iron before cave; steel before ruins.
3. **Gold at Demon Castle gate:** ~400–800 if exploring, not 2000+.
4. **DK on-band:** 4–8 potions used, charge telegraphed, fight 2–4 minutes.
5. **Skip all sides:** still clearable but tighter on potions/mats — sides should feel optional power, not required XP.

---

## Appendix — applied change log (2026-07-16)

| Area | Change |
|---|---|
| Level curve | Authored through L15; post-curve step 1800 |
| Kill gold | Enemy loot-table gold zeroed; kill gold from `enemy_data` only |
| Trash / bosses | HP/ATK/DEF/XP/gold + charge damage per §5–§6 |
| Main / side quests | XP/gold cuts; no free steel/knight/demon-slayer swords |
| Crafting | Harder mats + `gold_cost`; UI shows fee |
| Economy sinks | Potion buy 35/100; smith 80/200; death 15% |
| Combat | Min 1 damage after defense; armor ATK caps lowered |
| Ch5 reward | Potions + craft mats (not free Demon Slayer) |

| System | Primary files |
|---|---|
| XP curve / level stats | `data/progression/default_level_curve.tres`, `scripts/resources/level_curve_data.gd`, `scripts/player/player_stats.gd` |
| Kill XP/gold | `scripts/progression/experience_system.gd`, `data/enemies/*.tres` |
| Loot gold | `data/loot_tables/*.tres`, `scripts/components/loot_drop_component.gd` |
| Quests | `scripts/story/main_story_catalog.gd`, `scripts/quests/side_quest_catalog.gd` |
| Crafting | `data/recipes/*.tres`, `scripts/autoload/crafting_manager.gd` |
| Shops / smith | `data/shops/*.tres`, `scripts/shops/blacksmith_service.gd` |
| Weapons / items | `data/items/*.tres`, `scripts/equipment/equipment_generator.gd` |
| Bosses | `data/enemies/{forest_guardian,spider_queen,ancient_knight,demon_general,demon_king}.tres` |
| Combat resolve | `scripts/components/health_component.gd`, `scripts/player/player_combat.gd` |
