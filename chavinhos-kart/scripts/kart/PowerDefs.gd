class_name PowerDefs
extends RefCounted
## O poder especial de cada piloto: nome, tipo e explicação. O efeito fica em PilotPower.

const KIND_COLORS: Dictionary = {
	"ATAQUE": Color(1.0, 0.35, 0.24), "TRAPAÇA": Color(0.75, 0.36, 1.0), "FORÇA": Color(0.85, 0.6, 0.3),
	"DEFESA": Color(0.21, 0.72, 0.91), "FUGA": Color(0.37, 0.8, 0.29), "VELOCIDADE": Color(1.0, 0.71, 0.15),
}

const DATA: Dictionary = {
	"brunhild": ["ATAQUE", "Investida Viking", "As turbinas acendem e o barco atropela: quem encostar sai rodando."],
	"rexton": ["ATAQUE", "Rugido do T-Rex", "Quem está logo à frente leva um susto, freia e derruba o item."],
	"runa": ["TRAPAÇA", "Truque da Vovó", "Uma mão mágica sai do caldeirão e rouba o item de um rival."],
	"ugo": ["FORÇA", "Pedra Rolante", "Vira uma pedra gigante: quebra obstáculos e não perde velocidade na grama."],
	"farao": ["DEFESA", "Tempestade de Areia", "Uma nuvem de areia atrapalha a visão e atrasa quem vem atrás."],
	"trixie": ["FUGA", "Ovo Saltitante", "A casca fecha e dá três pulões por cima de rivais e obstáculos."],
	"cometa": ["VELOCIDADE", "Velocidade da Luz", "O turbo mais forte do jogo. Difícil é fazer a curva!"],
	"olaf": ["DEFESA", "Pista de Gelo", "O barril derrama e congela a pista atrás: quem passar escorrega."],
	"zuzu": ["ATAQUE", "Abdução", "Um raio de luz levanta o rival da frente até você passar."],
	"kenzo": ["VELOCIDADE", "Corte do Vento", "Três arrancadas rapidíssimas, atravessando os rivais sem bater."],
	"mamu": ["TRAPAÇA", "Abraço de Mamute", "A tromba puxa o rival da frente para trás e lança você para a frente."],
	"faisca": ["VELOCIDADE", "Três Feitiços", "Três mini-turbos: você escolhe a hora de soltar cada um."],
}


static func title(id: String) -> String:
	return str(DATA[id][1]) if DATA.has(id) else ""


static func kind(id: String) -> String:
	return str(DATA[id][0]) if DATA.has(id) else ""


static func about(id: String) -> String:
	return str(DATA[id][2]) if DATA.has(id) else ""


static func color(id: String) -> Color:
	return KIND_COLORS.get(kind(id), Color.WHITE) as Color


## Precisa de alguém na frente para funcionar.
static func needs_target(id: String) -> bool:
	return id in ["rexton", "zuzu", "mamu"]


## Quantas vezes dá para usar com o medidor cheio.
static func shots(id: String) -> int:
	return 3 if id == "faisca" else 1
