# Rise of the Hero

## Game Vision

Rise of the Hero is a first-person fantasy action RPG developed by a solo developer using Godot 4.

The game focuses on:

- Exploration
- Dungeon crawling
- Action combat
- Loot collection
- Character progression
- Boss battles

The game should feel like a mix between:

- Skyrim (very simplified)
- King's Field
- Lunacid
- Legend of Grimrock
- Classic fantasy adventures

The player starts as a nobody living in a small village and must grow stronger to defeat the Demon King.

The scope must remain small and achievable.

Target playtime:

2 to 5 hours.

---

# Engine

Godot 4.4+

Language:

GDScript

Perspective:

First Person

---

# Story

For centuries the world lived in peace.

A powerful Demon King was sealed away by the ancient heroes.

The seal has now weakened.

Dark creatures are appearing across the land.

The player is a young adventurer from a small village.

After strange attacks begin happening nearby, the village elder reveals the truth.

The Demon King is returning.

The player must explore ancient ruins, defeat powerful guardians, obtain legendary relics, and eventually face the Demon King inside his fortress.

---

# World Structure

The game consists of one central village and multiple connected regions.

Village (Hub Area)

├── Forest
├── Cave System
├── Ancient Ruins
├── Corrupted Lands
└── Demon Castle

The village acts as the safe area between adventures.

---

# Main Gameplay Loop

1. Accept quests
2. Explore world
3. Fight enemies
4. Collect loot
5. Discover secrets
6. Return to village
7. Buy upgrades
8. Unlock new area
9. Defeat boss
10. Become stronger
11. Reach Demon Castle
12. Defeat Demon King

---

# Village

The village is the player's home.

Functions:

- Safe zone
- Shops
- NPCs
- Save game
- Quest hub

NPCs:

## Village Elder

Provides main story quests.

## Merchant

Buys and sells items.

## Blacksmith

Upgrades weapons.

## Healer

Restores health.

---

# Areas

## Forest

Theme:

Peaceful but dangerous.

Enemies:

- Slime
- Wolf
- Forest Spirit

Boss:

Forest Guardian

Reward:

Ancient Key Fragment

---

## Cave System

Theme:

Dark underground caves.

Enemies:

- Bat
- Spider
- Cave Beast

Boss:

Spider Queen

Reward:

Ancient Key Fragment

---

## Ancient Ruins

Theme:

Forgotten civilization.

Enemies:

- Skeleton
- Cursed Warrior
- Ancient Mage

Boss:

 Ancient Knight

Reward:

Ancient Key Fragment

---

## Corrupted Lands

Theme:

Dark corrupted wilderness.

Enemies:

- Demon Scout
- Demon Beast
- Corrupted Knight

Boss:

Demon General

Reward:

Ancient Key Fragment

---

## Demon Castle

Final Area.

Enemies:

- Elite Demons
- Demon Guards

Final Boss:

The Demon King

---

# Combat System

Combat should be simple and responsive.

Controls:

WASD = Move

Mouse = Look

Left Click = Attack

Right Click = Block

Space = Dodge

E = Interact

ESC = Pause

---

# Player Stats

Health

Attack

Defense

Movement Speed

Gold

Level

Experience

---

# Experience System

Enemies grant experience.

Leveling up grants:

- More health
- More damage
- More survivability

No complicated skill tree.

---

# Weapons

Starting Weapon:

Rusty Sword

Progression:

- Iron Sword
- Steel Sword
- Knight Sword
- Legendary Sword

Future expansion:

- Axes
- Spears
- Magic

---

# Inventory

Items:

- Weapons
- Potions
- Quest Items
- Relics

Inventory UI should remain simple.

---

# Loot

Enemies can drop:

- Gold
- Potions
- Equipment

Bosses always drop:

- Unique reward
- Progression item

---

# Quests

Main Quest:

Defeat the Demon King.

Side Quests:

- Kill monsters
- Retrieve lost items
- Explore hidden locations
- Find relics

Keep quest system simple.

---

# Enemy AI

State Machine

Idle

↓

Patrol

↓

Detect Player

↓

Chase

↓

Attack

↓

Return

Enemies should be easy to expand later.

---

# Bosses

Each boss requires:

- Unique arena
- Health bar
- Multiple attacks

Example:

Spider Queen

Attacks:

- Bite
- Poison Pool
- Charge

---

# Save System

Save locally.

Store:

- Position
- Inventory
- Gold
- Level
- Progress

Use JSON save files.

---

# User Interface

Main Menu

Pause Menu

Health Bar

Experience Bar

Gold Counter

Inventory

Quest Log

Boss Health Bar

---

# Assets

Use Kenney assets wherever possible.

Required Packs:

## Fantasy Town Kit

Used for:

- Village
- Houses
- Shops
- NPC locations

## Mini Forest

Used for:

- Trees
- Nature
- Forest area

## Modular Dungeon Kit

Used for:

- Dungeons
- Castle interiors

## Modular Cave Kit

Used for:

- Cave systems

## Graveyard Kit

Used for:

- Ruins
- Cemetery area

Optional:

## Cube Pets

Can be adapted into creatures and enemies.

---

# Secrets

Hidden chests.

Hidden rooms.

Rare equipment.

Collectible relics.

Lore books.

---

# Milestone 1

Create:

- First person controller
- Camera
- Movement
- Jump
- Attack
- Enemy
- Damage system

Goal:

Playable combat prototype.

---

# Milestone 2

Create:

- Inventory
- Loot
- Gold
- Merchant

Goal:

Gameplay loop.

---

# Milestone 3

Create:

- Village
- Forest
- First dungeon
- First boss

Goal:

Vertical slice.

---

# Milestone 4

Create:

- Remaining areas
- Remaining bosses
- Final boss

Goal:

Full game.

---

# Development Philosophy

Keep everything simple.

Avoid feature creep.

Finish systems before creating new ones.

Focus on gameplay first.

A finished game is more valuable than a huge unfinished RPG.