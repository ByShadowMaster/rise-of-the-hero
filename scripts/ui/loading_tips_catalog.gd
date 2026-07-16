class_name LoadingTipsCatalog
extends RefCounted
## Gameplay tips shown on the loading screen. Add entries freely.


const TIPS: PackedStringArray = [
	"Craft better weapons at the forge",
	"Explore caves for rare loot",
	"Bosses drop unique rewards",
	"Block and dodge to survive heavy boss charges",
	"Talk to villagers — side quests unlock useful gear",
	"Sell spare materials to fund potions and upgrades",
	"The Demon Castle opens when all four seals are gathered",
	"Check your Quest Journal (J) for active objectives",
	"Greater potions are worth crafting before endgame bosses",
	"World events appear on the roads — clear them for bonus loot",
	"Equip a shield to raise your block damage reduction",
	"Death costs gold, but your inventory is kept",
]


static func random_tip() -> String:
	if TIPS.is_empty():
		return "Loading..."
	return TIPS[randi() % TIPS.size()]


static func all_tips() -> PackedStringArray:
	return TIPS.duplicate()
