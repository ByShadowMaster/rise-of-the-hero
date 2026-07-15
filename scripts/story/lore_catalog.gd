class_name LoreCatalog
extends RefCounted
## Story codex entries for Rise of the Hero.


static func register_all() -> void:
	_entry(
		&"lore_fall_of_the_demon_king",
		"The Fall of the Demon King",
		"History",
		"Hace siglos — centuries past — the Demon King rose from the Abyss and nearly drowned the kingdoms in shadow. Heroes of every banner stood together, and at terrible cost they cast him down. His body was destroyed. His soul was not.",
		true, &"", &""
	)
	_entry(
		&"lore_four_seals",
		"The Four Seals",
		"History",
		"To keep the Demon King's soul from reforming, the victors shattered it into four Key Fragments — Verdant, Venom, Ashen, and Abyssal — and bound each under a living guardian. So long as the seals stood apart, the King slept.",
		true, &"", &""
	)
	_entry(
		&"lore_village_elder",
		"The Village Elder",
		"People",
		"The Elder of the border village remembers stories other lands call myth. When birds fled the forest and the northern sky bruised purple, she knew the seal had begun to crack — and that a hero must walk the old roads again.",
		false, &"main_ch1_seal_of_the_forest", &""
	)
	_entry(
		&"lore_forest_guardian",
		"Forest Guardian — Keeper of the Verdant Fragment",
		"Guardians",
		"A spirit of root and stone, awakened to ward the first seal. It does not hate mortals; it hates the returning Abyss. When the Verdant Fragment loosens, the Guardian's rage becomes the forest's last defense.",
		false, &"", &"forest_guardian"
	)
	_entry(
		&"lore_spider_queen",
		"Spider Queen — Keeper of the Venom Fragment",
		"Guardians",
		"In the Ancient Cave she spun a cathedral of silk around the Venom Fragment. Those who trespass become weave and memory. Her brood serves her — and the silence she keeps over the second seal.",
		false, &"", &"spider_queen"
	)
	_entry(
		&"lore_ancient_knight",
		"Ancient Knight — Keeper of the Ashen Fragment",
		"Guardians",
		"Once a champion of the Ruined Kingdom, bound by oath to guard the Ashen Fragment after his king fell. Armor without a soul, yet still he remembers honor: none may claim the third seal who have not proven their purpose.",
		false, &"", &"ancient_knight"
	)
	_entry(
		&"lore_demon_general",
		"Demon General — Keeper of the Abyssal Fragment",
		"Guardians",
		"The Demon King's warlord was charged to hold the Abyssal Fragment in the Corrupted Lands. Corruption is his breath; siege is his speech. He does not worship the King — he expects him.",
		false, &"", &"demon_general"
	)
	_entry(
		&"lore_demon_castle",
		"The Demon Castle",
		"Places",
		"Built where the Abyss once kissed the soil, the Demon Castle sleeps behind four seals. When all Key Fragments are gathered, its gates recognize the soul they once imprisoned — and open to end the waking.",
		false, &"main_ch4_general_of_ruin", &""
	)
	_entry(
		&"lore_demon_king",
		"The Demon King",
		"Enemies",
		"Not merely a tyrant — a hunger given crown and name. Should his four fragments reunite without a hero's blade, the world will remember the century of night as a kindness compared to what returns.",
		false, &"", &"demon_king"
	)
	_entry(
		&"lore_rise_of_the_hero",
		"Rise of the Hero",
		"Prophecy",
		"The old songs say the seal-breakers would fail unless one soul from the quiet villages carried courage farther north than fear. That song is no longer a story. It is your footsteps.",
		false, &"main_ch5_rise_of_the_hero", &""
	)


static func _entry(
	id: StringName,
	title: String,
	category: String,
	body: String,
	unlocked: bool,
	quest_id: StringName,
	boss_id: StringName
) -> void:
	var entry := LoreEntryData.new()
	entry.id = id
	entry.title = title
	entry.category = category
	entry.body = body
	entry.unlocked_by_default = unlocked
	entry.unlock_on_quest = quest_id
	entry.unlock_on_boss = boss_id
	LoreManager.register_entry(entry)
