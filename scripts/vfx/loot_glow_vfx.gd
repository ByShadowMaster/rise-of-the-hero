extends Node
## Soft loot glow / rare beam attached to ItemPickup. Presentation only.

const _Ids := preload("res://scripts/vfx/vfx_ids.gd")

var _attached: bool = false


func _ready() -> void:
	call_deferred("_attach")


func _attach() -> void:
	if _attached:
		return
	var host := get_parent()
	if host == null or VfxManager == null:
		return
	_attached = true
	var rarity := ItemData.ItemRarity.COMMON
	if "item" in host and host.item is ItemData:
		rarity = ItemData.get_rarity(host.item as ItemData)
	elif "gold_amount" in host and int(host.gold_amount) > 0:
		rarity = ItemData.ItemRarity.RARE
	var glow := VfxManager.attach_looping(_Ids.LOOT_GLOW, host as Node3D, Vector3(0, 0.15, 0))
	if glow != null:
		var mat := glow.process_material as ParticleProcessMaterial
		if mat != null:
			mat.color = ItemData.rarity_color(rarity)
	if rarity == ItemData.ItemRarity.RARE or rarity == ItemData.ItemRarity.EPIC or rarity == ItemData.ItemRarity.LEGENDARY:
		VfxManager.attach_looping(_Ids.RARE_ITEM_BEAM, host as Node3D, Vector3(0, 0.05, 0))
