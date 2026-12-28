class_name TrackCatalog
extends RefCounted
## Catálogo das pistas de corrida. Para adicionar uma pista: crie a cena (herdando TrackBase) e liste aqui.

const ARENA_SCENE: String = "res://scenes/tracks/BattleArena.tscn"

const TRACKS: Array[Dictionary] = [
	{
		"id": "vila", "name": "Circuito da Vila",
		"desc": "Grama, pedras e troncos no caminho, tobogã amarelo e rampas de madeira, ferro e pedra.",
		"scene": "res://scenes/tracks/TrackVila.tscn",
	},
	{
		"id": "acapulco", "name": "Acapulco Sunset",
		"desc": "Deque de madeira na praia, tobogã azul, 3 rampas, pedras e barris. A areia segura o kart!",
		"scene": "res://scenes/tracks/TrackAcapulco.tscn",
	},
	{
		"id": "bruxa", "name": "Casa da Bruxa do 71",
		"desc": "Calçamento de pedra no escuro, tobogã roxo, 2 rampas e caixotes. Curta e cheia de curvas.",
		"scene": "res://scenes/tracks/TrackBruxa.tscn",
	},
	{
		"id": "ferro", "name": "Ferro-Velho do Seu Barriga",
		"desc": "Asfalto e terra solta, tobogã de metal, 3 rampas, pneus e barris no caminho.",
		"scene": "res://scenes/tracks/TrackFerroVelho.tscn",
	},
	{
		"id": "fiorde", "name": "Fiorde de Neon",
		"desc": "Aldeia viking na neve, tobogã de gelo, 3 rampas, pedras de gelo e um T-Rex congelado.",
		"scene": "res://scenes/tracks/TrackFiorde.tscn",
	},
]


static func count() -> int:
	return TRACKS.size()


static func info(index: int) -> Dictionary:
	return TRACKS[clampi(index, 0, TRACKS.size() - 1)]


static func track_name(index: int) -> String:
	return str(info(index)["name"])


static func photo(index: int) -> Texture2D:
	return load("res://assets/tracks/%s.jpg" % track_id(index)) as Texture2D


static func track_id(index: int) -> String:
	return str(info(index)["id"])


## Pontos da linha central (para desenhar o contorno nos menus) sem precisar montar a pista.
static func preview_points(index: int) -> PackedVector3Array:
	var scene: PackedScene = load(str(info(index)["scene"])) as PackedScene
	if scene == null:
		return PackedVector3Array()
	var node: TrackBase = scene.instantiate() as TrackBase
	if node == null:
		return PackedVector3Array()
	var pts: PackedVector3Array = node._make_centerline()
	node.free()
	return pts
