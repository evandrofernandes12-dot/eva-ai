class_name ItemDefs
extends RefCounted
## Os 9 itens da Fenda do Tempo: tipos, nomes, desenhos e sorteio balanceado por posição.

enum Type { NONE, MARTELO, OVO, ESCUDO, PORTAL, RELOGIO, FOGUETE, GOSMA, NEVE, DISCO }

const COUNT: int = 9

const NAMES: Dictionary = {
	Type.NONE: "",
	Type.MARTELO: "Martelo do Trovão",
	Type.OVO: "Ovo de Dino",
	Type.ESCUDO: "Escudo Rúnico",
	Type.PORTAL: "Mini-Portal",
	Type.RELOGIO: "Relógio do Tempo",
	Type.FOGUETE: "Foguete Cometa",
	Type.GOSMA: "Gosma da Runa",
	Type.NEVE: "Bola de Neve",
	Type.DISCO: "Disco Solar",
}

const ICONS: Dictionary = {
	Type.MARTELO: "martelo", Type.OVO: "ovo", Type.ESCUDO: "escudo", Type.PORTAL: "portal", Type.RELOGIO: "relogio",
	Type.FOGUETE: "foguete", Type.GOSMA: "caldeirao", Type.NEVE: "neve", Type.DISCO: "disco",
}

const COLORS: Dictionary = {
	Type.MARTELO: Color("3a86ff"), Type.OVO: Color("57b84a"), Type.ESCUDO: Color("29a9e0"), Type.PORTAL: Color("9b4dff"),
	Type.RELOGIO: Color("1fb3c8"), Type.FOGUETE: Color("ff6a2a"), Type.GOSMA: Color("6ecb2e"), Type.NEVE: Color("7cc4f0"),
	Type.DISCO: Color("ffa21f"),
}


static var _icons: Dictionary = {}


static func item_name(type: int) -> String:
	return str(NAMES.get(type, ""))


static func icon(type: int) -> Texture2D:
	if not ICONS.has(type):
		return null
	if not _icons.has(type): # guardado: sem isso o desenho é descartado e fica branco
		_icons[type] = load("res://assets/itens/%s.png" % str(ICONS[type])) as Texture2D
	return _icons[type] as Texture2D


## Itens que voam ou correm atrás de alguém.
static func is_thrown(type: int) -> bool:
	return type == Type.OVO or type == Type.NEVE or type == Type.DISCO


## Sorteia um item. Quem está na frente recebe mais defesa; quem está atrás, os mais fortes.
static func roll(place: int, total: int, battle: bool = false, rockets: float = 0.0) -> int:
	var t: float = float(place - 1) / maxf(float(total - 1), 1.0) # 0 = líder, 1 = último
	var weights: Dictionary = {
		Type.ESCUDO: 3.0 - t * 1.8,
		Type.GOSMA: 3.0 - t * 2.2,
		Type.NEVE: 2.0,
		Type.DISCO: 1.0 + t * 1.2,
		Type.OVO: 0.8 + t * 2.0,
		Type.MARTELO: 0.6 + t * 1.6,
		Type.FOGUETE: 0.4 + t * 2.6 + rockets,
		Type.PORTAL: 0.0 if battle else 0.2 + t * 1.8,
		Type.RELOGIO: 0.5 if battle else maxf(t - 0.35, 0.0) * 1.6,
	}
	var total_weight: float = 0.0
	for k in weights:
		total_weight += float(weights[k])
	var r: float = randf() * total_weight
	for k in weights:
		r -= float(weights[k])
		if r <= 0.0:
			return int(k)
	return Type.NEVE


## Coloca o item no mundo (irmão do kart) e o ativa.
static func spawn(kart: Node3D, type: int, net_id: int = -1) -> void:
	var file: String = "ItemPower"
	if is_thrown(type):
		file = "ItemProjectile"
	elif type == Type.GOSMA:
		file = "ItemHazard"
	elif not NAMES.has(type) or type == Type.NONE:
		return
	var inst: Node = (load("res://scripts/items/%s.gd" % file) as GDScript).new()
	inst.set("type", type)
	inst.set("net_id", net_id)
	kart.get_parent().add_child(inst)
	inst.call("activate", kart) # ItemBase.activate(kart)
