class_name TrackCatalog
extends RefCounted
## Catálogo das pistas de corrida. Para adicionar uma pista: crie a cena (herdando TrackBase) e liste aqui.

const ARENA_SCENE: String = "res://scenes/tracks/BattleArena.tscn"

const TRACKS: Array[Dictionary] = [
	{
		"id": "vila", "name": "Vila do Tempo",
		"desc": "Grama, pedras e troncos no caminho, tobogã amarelo e rampas de madeira, ferro e pedra.",
		"scene": "res://scenes/tracks/TrackVila.tscn",
	},
	{
		"id": "acapulco", "name": "Praia dos Náufragos",
		"desc": "Deque de madeira na praia, tobogã azul, 3 rampas, pedras e barris. A areia segura o kart!",
		"scene": "res://scenes/tracks/TrackAcapulco.tscn",
	},
	{
		"id": "bruxa", "name": "Mansão da Vovó Runa",
		"desc": "Calçamento de pedra no escuro, tobogã roxo, 2 rampas e caixotes. Curta e cheia de curvas.",
		"scene": "res://scenes/tracks/TrackBruxa.tscn",
	},
	{
		"id": "ferro", "name": "Ferro-Velho Cósmico",
		"desc": "Asfalto e terra solta, tobogã de metal, 3 rampas, pneus e barris no caminho.",
		"scene": "res://scenes/tracks/TrackFerroVelho.tscn",
	},
	{
		"id": "fiorde", "name": "Fiorde de Neon",
		"desc": "Aldeia viking na neve, tobogã de gelo, 3 rampas, pedras de gelo e um T-Rex congelado.",
		"scene": "res://scenes/tracks/TrackFiorde.tscn",
	},
	{
		"id": "tiranos", "name": "Vale dos Tiranos",
		"desc": "Selva com vulcão de lava, T-Rex vivos espiando a corrida e ossadas gigantes por cima da pista.",
		"scene": "res://scenes/tracks/TrackTiranos.tscn",
	},
	{
		"id": "saturno", "name": "Anéis de Saturno",
		"desc": "Base espacial com pouca gravidade: nas rampas o kart voa muito mais longe!",
		"scene": "res://scenes/tracks/TrackSaturno.tscn",
	},
	{
		"id": "templo", "name": "Templo do Sol Robô",
		"desc": "Deserto com pirâmide mecânica, lasers, engrenagens e estátuas de robô. A areia segura o kart!",
		"scene": "res://scenes/tracks/TrackTemplo.tscn",
	},
]


## Música de cada pista, das secretas também (arquivos de assets/musica).
const MUSIC: Dictionary = {
	"vila": "sol", "acapulco": "sol", "bruxa": "runa", "ferro": "cosmo", "fiorde": "tribo", "tiranos": "tribo", "saturno": "cosmo", "templo": "cosmo",
	"naves": "cosmo", "castelo": "runa", "dinos": "tribo", "submersa": "cosmo", "doces": "sol", "brinquedos": "sol", "vulcao": "tribo", "videogame": "cosmo",
}


static func music(id: String) -> String:
	return str(MUSIC.get(id, "sol"))


static func count() -> int:
	return TRACKS.size()


static func info(index: int) -> Dictionary:
	return TRACKS[clampi(index, 0, TRACKS.size() - 1)]


static func track_name(index: int) -> String:
	return str(info(index)["name"])


static func photo(index: int) -> Texture2D:
	var file: String = "res://assets/tracks/%s.jpg" % track_id(index)
	return load(file) as Texture2D if ResourceLoader.exists(file) else null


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
