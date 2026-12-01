class_name RunNode
extends RefCounted
## Um nó do mapa da run.

enum Type {BATTLE, ELITE, EVENT, SHOP, REST, BOSS}

const TYPE_NAMES := {
	Type.BATTLE: "Batalha",
	Type.ELITE: "Elite",
	Type.EVENT: "Evento",
	Type.SHOP: "Loja",
	Type.REST: "Descanso",
	Type.BOSS: "Chefe: Ransomware",
}

const TYPE_HINTS := {
	Type.BATTLE: "Combate normal.\nRecompensa: renda + chance de componente.",
	Type.ELITE: "Inimigos mais fortes e com itens.\nRecompensa: escolha 1 componente + ouro extra.",
	Type.EVENT: "Encontro aleatorio.\nVoce escolhe o que fazer.",
	Type.SHOP: "Compre componentes, itens combinados\ne reparos com ouro.",
	Type.REST: "Escolha entre recuperar vida\nou ganhar XP.",
	Type.BOSS: "Ransomware, o chefe do Ato 1.\nSe perder, pode tentar de novo enquanto tiver vida.",
}

var id: int
var floor_index: int
var lane: int
var type: Type
var next: Array[int] = []
var visited := false


func _init(new_id: int, new_floor: int, new_lane: int) -> void:
	id = new_id
	floor_index = new_floor
	lane = new_lane


func is_combat() -> bool:
	return type in [Type.BATTLE, Type.ELITE, Type.BOSS]


func get_type_name() -> String:
	return TYPE_NAMES[type]
