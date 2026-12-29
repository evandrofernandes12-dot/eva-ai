class_name PilotPower
extends Node3D
## O poder especial em ação (nomes e textos em PowerDefs). Existe em todos os aparelhos: cada um
## desenha tudo, mas aplica o efeito só nos karts que controla, como nos itens.

const SOFT: String = "soft"
const LIFE: Dictionary = {
	"brunhild": 2.8, "rexton": 1.3, "runa": 1.4, "ugo": 4.2, "farao": 4.6, "trixie": 2.9,
	"cometa": 2.6, "olaf": 10.0, "zuzu": 3.2, "kenzo": 1.75, "mamu": 1.3, "faisca": 1.0,
}
## Enquanto durar, o kart se comporta de outro jeito (ver KartController.power_mode).
const MODES: Array[String] = ["brunhild", "ugo", "trixie", "cometa", "kenzo"]
const ROAR_REACH: float = 30.0
const STORM_REACH: float = 27.0
const SPILL_TIME: float = 1.3
const ICE_HALF: float = 3.2

static var _shared: Dictionary = {}

var id: String = ""
var user: KartController
var target: KartController
var loot: int = 0               # item roubado (Runa)
var _age: float = 0.0
var _life: float = 1.0
var _mine: bool = false         # quem usou é controlado aqui
var _paint: bool = false        # tem tela
var _blocked: bool = false      # o alvo estava protegido
var _touched: Dictionary = {}   # karts já atingidos (ou que se protegeram)
var _step: int = 0
var _since: float = 9.0
var _held: bool = false         # Zuzu: o alvo está no ar por nossa causa
var _look: Node3D
var _bits: Array[Node3D] = []
var _dust: CPUParticles3D
var _ice: Array[Dictionary] = []
var _ice_mesh: MeshInstance3D
var _ice_t: float = 0.0


static func spawn(kart: KartController, victim: KartController, stolen: int) -> void:
	if not PowerDefs.DATA.has(kart.power_id):
		return
	var p := PilotPower.new()
	p.id = kart.power_id
	p.user = kart
	p.target = victim
	p.loot = stolen
	kart.get_parent().add_child(p)
	kart.power_used.emit(p.id)


# ===================================================================== quem está por perto

static func rivals(k: KartController) -> Array[KartController]:
	var out: Array[KartController] = []
	for node in k.get_tree().get_nodes_in_group("karts"):
		var other: KartController = node as KartController
		if other != null and other != k and not other.eliminated and not other.finished:
			out.append(other)
	return out


## Metros à frente de `k` (negativo = atrás). Na batalha vale para onde o kart aponta.
static func ahead(k: KartController, other: KartController) -> float:
	if k.path != null:
		return k.path.signed_delta(k.path_dist, other.path_dist)
	var rel: Vector3 = other.global_position - k.global_position
	rel.y = 0.0
	var d: float = rel.length()
	return d if rel.dot(-k.global_basis.z) > d * 0.35 else -d


static func find_target(k: KartController) -> KartController:
	var best: KartController = null
	var best_d: float = INF
	for other in rivals(k):
		var d: float = ahead(k, other)
		match k.power_id:
			"runa":
				if other.held_item == ItemDefs.Type.NONE:
					continue
				d = absf(d) if d > 0.0 else absf(d) + 60.0 # prefere quem está na frente
			"rexton":
				if d < 0.0 or d > ROAR_REACH:
					continue
			"zuzu", "mamu":
				if d < 3.0 or d > 65.0 or other.invuln_timer > 0.0 or other.lift_timer > 0.0:
					continue
			_:
				return null
		if d < best_d:
			best_d = d
			best = other
	return best


# ===================================================================== vida

func _ready() -> void:
	_life = float(LIFE[id])
	_mine = user.is_multiplayer_authority() and not user.is_remote
	_paint = not NetworkManager.is_headless()
	_blocked = target != null and (target.shield_timer > 0.0 or target.invuln_timer > 0.0)
	global_position = user.global_position
	rotation.y = user.rotation.y
	if id in MODES:
		user.power_mode = id
	match id:
		"brunhild":
			_sound("boost", 0.7)
			_boost(9.0, 2.8)
		"rexton":
			_sound("rugido")
			_boost(6.0, 1.2)
		"runa":
			_sound("portal_entra", 1.3)
		"ugo":
			_sound("pedra")
			_boost(6.0, 4.2)
		"farao":
			_sound("vento")
			_boost(6.0, 1.2)
		"trixie":
			_boost(8.0, 2.7)
		"cometa":
			_sound("vento", 1.8)
			_boost(18.0, 2.5)
		"olaf":
			_sound("gelo")
			_boost(6.0, 1.0)
		"zuzu":
			_sound("abduz")
			_boost(6.0, 1.4)
			if target != null and _local(target):
				_held = target.lift(2.8)
				if _held:
					target.notice.emit("ABDUZIDO!", PowerDefs.color(id))
					user.rival_hit.emit()
		"mamu":
			_sound("boing", 0.55)
		"faisca":
			_sound("portal_entra", 1.7)
			_boost(10.0, 1.0)
	if _paint:
		_build()


func _exit_tree() -> void:
	if is_instance_valid(user):
		if user.power_mode == id:
			user.power_mode = ""
		user.power_hide = false


func _physics_process(delta: float) -> void:
	_age += delta
	_since += delta
	if not is_instance_valid(user) or user.eliminated:
		queue_free()
		return
	if id in MODES and user.spin_timer > 0.0 and _age > 0.2:
		_age = _life # levou uma batida: acabou
	if _age >= _life:
		_finish()
		queue_free()
		return
	if target != null and not is_instance_valid(target):
		target = null
	if id != "olaf" and id != "zuzu":
		global_position = user.global_position
		rotation.y = user.rotation.y
		visible = user.cam_hide <= 0.0
	_act(delta)
	if _paint:
		_animate(delta)


func _boost(power: float, time: float) -> void:
	if _mine:
		user.apply_boost(power, time)


func _local(k: KartController) -> bool:
	return k.is_multiplayer_authority() and not k.is_remote


func _sound(sfx: String, pitch: float = 1.0) -> void:
	AudioManager.play_near(sfx, user, 60.0, pitch)


# ===================================================================== efeito

func _act(delta: float) -> void:
	match id:
		"brunhild":
			for other in rivals(user):
				var d: Vector3 = other.global_position - user.global_position
				if _touched.has(other) or absf(d.y) > 2.0 or Vector2(d.x, d.z).length() > 3.3:
					continue
				_touched[other] = true
				ItemBase.burst(self, other.global_position, Color(1.0, 0.6, 0.2), 26, 9.0)
				if _local(other) and other.spin_out(1.2):
					other.notice.emit("ATROPELADO!", PowerDefs.color(id))
					user.rival_hit.emit()
		"rexton":
			for other in rivals(user):
				var gap: float = ahead(user, other)
				if _touched.has(other) or gap < 0.0 or gap > minf(_age * 45.0, ROAR_REACH):
					continue
				_touched[other] = true
				if _paint and other.invuln_timer <= 0.0 and other.shield_timer <= 0.0:
					_startle(other)
				if _local(other) and other.scare(1.3):
					user.rival_hit.emit()
		"runa":
			_steal()
		"ugo":
			_crush()
		"farao":
			for other in rivals(user):
				var gap: float = -ahead(user, other)
				if gap < 1.5 or gap > STORM_REACH or not _local(other) or other.power_mode == "trixie":
					continue
				if other.shield_timer > 0.0:
					other.block_attack()
					_touched[other] = "protegido"
				if str(_touched.get(other, "")) == "protegido" or other.invuln_timer > 0.0:
					continue
				other.sand_timer = 0.25
				if not _touched.has(other):
					_touched[other] = "areia"
					other.attacked.emit()
					other.notice.emit("TEMPESTADE DE AREIA!", Color(1.0, 0.85, 0.5))
					user.rival_hit.emit()
		"trixie":
			if _mine and _since > 0.15 and user.is_on_floor():
				if _step >= 3:
					_age = _life
					return
				_step += 1
				_since = 0.0
				user.velocity.y = 12.0
				AudioManager.play_near("boing", user, 45.0, 0.9 + 0.15 * float(_step))
		"olaf":
			_freeze_track(delta)
		"zuzu":
			if target == null:
				return
			var passed: bool = _age > 0.8 and ahead(user, target) < -3.0
			if _held and (passed or target.lift_timer <= 0.0):
				_held = false
				target.drop()
			if passed:
				_age = maxf(_age, _life - 0.25)
		"kenzo":
			if _step < 3 and _age >= 0.6 * float(_step):
				_step += 1
				AudioManager.play_near("throw", user, 45.0, 1.3 + 0.2 * float(_step))
				if _mine:
					user.speed = minf(user.speed + 8.0, user.stats.max_speed + 18.0)
					user.apply_boost(15.0, 0.42)
				if _paint:
					_slash(_step)
		"mamu":
			if _step == 0 and _age >= 0.35:
				_step = 1
				_boost(12.0, 1.6)
				if target != null and _local(target) and target.yank():
					user.rival_hit.emit()


## Runa: a mão chega (0,5 s), agarra e volta (1,1 s). Sem ninguém para roubar, o caldeirão faz um item.
func _steal() -> void:
	if _step == 0 and _age >= 0.5:
		_step = 1
		if target != null and _local(target):
			if loot == 0:
				target.block_attack() # o escudo segurou a mão
			else:
				target.lose_item()
				target.notice.emit("A VOVÓ RUNA ROUBOU SEU ITEM!", PowerDefs.color(id))
				user.rival_hit.emit()
	if _step == 1 and _age >= 1.1:
		_step = 2
		AudioManager.play_near("pickup", user)
		if not _mine:
			return
		if target != null and loot == 0:
			user.notice.emit("O ESCUDO DELE SEGUROU!", Color(0.5, 0.9, 1.0))
			return
		var got: int = loot
		if got == 0:
			got = ItemDefs.roll(user.place, user.get_tree().get_nodes_in_group("karts").size(), user.path == null)
		user.give_item(got)


## Ugo: o que estiver na frente vira pedacinhos (em todos os aparelhos).
func _crush() -> void:
	if user.path == null:
		return
	var game: GameManager = get_tree().current_scene as GameManager
	if game == null or game.track == null:
		return
	for i in user.path.obstacles.size():
		var o: Dictionary = user.path.obstacles[i]
		var gap: float = user.path.signed_delta(user.path_dist, float(o["d"]))
		if absf(gap) < 4.0 and absf(user.lateral - float(o["lat"])) < float(o["r"]) + 2.0:
			if game.track.break_obstacle(i):
				AudioManager.play_near("trovao", user)


## Olaf: enquanto derrama, marca pontos no chão; quem passar por eles escorrega.
func _freeze_track(delta: float) -> void:
	_ice_t -= delta
	if _age < SPILL_TIME and _ice_t <= 0.0 and not user.airborne:
		_ice_t = 0.09
		var side: Vector3 = user.global_basis.x
		side.y = 0.0
		var at: Vector3 = user.global_position + user.global_basis.z * 2.2
		at.y = 0.0
		if user.path != null:
			var where: Dictionary = user.path.locate(at, user.path_idx)
			at.y = user.path.floor_y(float(where["dist"]), float(where["lateral"]))
		if _ice.is_empty() or at.distance_to(_ice[-1]["at"] as Vector3) > 1.4:
			_ice.append({"at": at, "side": side.normalized() * ICE_HALF})
			if _paint:
				_paint_ice()
	for other in rivals(user):
		if not _local(other) or _touched.has(other) or not other.is_on_floor():
			continue
		for spot in _ice:
			var d: Vector3 = other.global_position - (spot["at"] as Vector3)
			if absf(d.y) < 1.2 and Vector2(d.x, d.z).length() < ICE_HALF:
				_touched[other] = true
				if other.slip(1.2):
					user.rival_hit.emit()
				break


func _finish() -> void:
	if _held and target != null:
		target.drop()
	if not _paint:
		return
	match id:
		"ugo":
			ItemBase.burst(self, user.global_position, Color(0.6, 0.55, 0.5), 30, 9.0)
		"trixie":
			ItemBase.burst(self, user.global_position, Color(1.0, 0.95, 0.8), 26, 8.0)


# ===================================================================== aparência

func _build() -> void:
	_look = Node3D.new()
	add_child(_look)
	match id:
		"brunhild":
			for sx: float in [-0.75, 0.75]:
				_bits.append(_cone(_look, Vector3(sx, 0.85, 2.7), 0.55, 3.2, Color(1.0, 0.45, 0.1), 0.75))
				_bits.append(_cone(_look, Vector3(sx, 0.85, 2.2), 0.3, 2.0, Color(1.0, 0.95, 0.6), 0.95))
			for i in 2: # onda na proa
				var wave: MeshInstance3D = _mesh(_look, _crescent(2.3 + 0.7 * float(i), 0.5), SecretLib.neon(Color(1.0, 0.72, 0.2), 1.3, 0.75 - 0.25 * float(i)))
				wave.rotation.x = -PI * 0.5
				wave.position = Vector3(0, 0.5 + 0.7 * float(i), 0.2)
				_bits.append(wave)
			_dust = _puffs(self, 34, 0.55, Color(1.0, 0.55, 0.15, 0.9), 0.55, true)
			_dust.position = Vector3(0, 0.7, 1.8)
		"rexton":
			for i in 4:
				var ring: MeshInstance3D = _ring(_look, Color(1.0, 0.5, 0.15), 0.8)
				ring.rotation.x = PI * 0.5
				_bits.append(ring)
			var word: Label3D = _word("ROOOAR!", Color(1.0, 0.75, 0.2), 150)
			word.position = Vector3(0, 4.3, 0)
			_bits.append(word)
		"runa":
			_look.top_level = true
			_hand(_look)
			if loot != 0:
				var pic := Sprite3D.new()
				pic.texture = ItemDefs.icon(loot)
				pic.pixel_size = 1.5 / maxf(float(pic.texture.get_width()), 1.0)
				pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				pic.position = Vector3(0, 1.0, -0.7)
				pic.visible = false
				_look.add_child(pic)
				_bits.append(pic)
			_dust = _puffs(self, 30, 0.7, Color(0.75, 0.35, 1.0, 0.8), 0.6, true)
			_dust.position = Vector3(0, 1.0, 0)
		"ugo":
			user.power_hide = true
			var rock := Node3D.new()
			var stone := StandardMaterial3D.new()
			stone.albedo_color = Color(0.66, 0.56, 0.45)
			stone.roughness = 0.95
			stone.normal_enabled = true
			stone.normal_texture = ProcMesh.texture("n_pedra.jpg")
			stone.normal_scale = 0.5
			stone.uv1_scale = Vector3(4, 2, 1)
			var ball := SphereMesh.new()
			ball.radius = 1.0
			ball.height = 2.0
			ball.radial_segments = 14
			ball.rings = 8
			_mesh(rock, ball, stone).scale = Vector3.ONE * 1.42
			for i in 11: # calombos em volta, para a rolagem aparecer
				var y: float = 1.0 - 2.0 * (float(i) + 0.5) / 11.0
				var turn: float = float(i) * 2.4
				var bump: MeshInstance3D = _mesh(rock, ball, stone)
				bump.position = Vector3(cos(turn) * sqrt(1.0 - y * y), y, sin(turn) * sqrt(1.0 - y * y)) * 0.92
				bump.scale = Vector3.ONE * (0.58 + 0.1 * float(i % 3))
			_look.position.y = 1.5
			_look.add_child(rock)
			_bits.append(rock)
			_dust = _puffs(self, 26, 0.8, Color(0.62, 0.52, 0.4, 0.6), 1.3, false)
			_dust.position = Vector3(0, 0.4, 1.6)
		"farao":
			_dust = _puffs(self, 46, 1.5, Color(0.93, 0.74, 0.42, 0.55), 4.2, false)
			_dust.emission_box_extents = Vector3(4.5, 1.2, 1.5)
			_dust.position = Vector3(0, 1.8, 6.0)
			_dust.direction = Vector3(0, 0.3, 1)
			_dust.initial_velocity_min = 1.0
			_dust.initial_velocity_max = 5.0
			for i in 3: # redemoinhos
				var twist: MeshInstance3D = _mesh(_look, _spiral(), SecretLib.neon(Color(1.0, 0.82, 0.45), 0.95, 0.6))
				twist.position = Vector3((float(i) - 1.0) * 4.2, 0.1, 6.5 + 2.0 * absf(float(i) - 1.0))
				_bits.append(twist)
		"trixie":
			user.power_hide = true
			_egg(_look)
		"cometa":
			for i in 2:
				_bits.append(_cone(_look, Vector3(0, 0.95, 4.2 - 1.2 * float(i)), 1.15 - 0.45 * float(i), 7.0 - 2.4 * float(i),
					Color(0.4, 0.75, 1.0) if i == 0 else Color(1.0, 0.95, 0.7), 0.35 + 0.35 * float(i)))
			_dust = _puffs(self, 46, 0.9, Color(1.0, 0.9, 0.35), 0.75, true)
			_dust.mesh = _star()
			_dust.emission_box_extents = Vector3(1.3, 0.8, 0.4)
			_dust.position = Vector3(0, 1.0, 1.6)
			_dust.angle_max = 360.0
		"olaf":
			_look.top_level = true
			_look.global_transform = Transform3D.IDENTITY
			_ice_mesh = MeshInstance3D.new()
			_look.add_child(_ice_mesh)
			_dust = _puffs(user, 24, 0.6, Color(0.75, 0.95, 1.0, 0.85), 0.6, true)
			_dust.position = Vector3(0, 0.9, 1.7)
		"zuzu":
			if target == null:
				return
			_bits.append(_cone(_look, Vector3(0, 3.2, 0), 2.5, 7.6, Color(0.45, 1.0, 0.45), 0.34, false, 0.5))
			for i in 3:
				_bits.append(_ring(_look, Color(0.75, 1.0, 0.6), 0.8))
			var ship := Node3D.new()
			_look.add_child(ship)
			ship.position.y = 7.4
			ProcMesh.sphere(ship, 1.5, Vector3.ZERO, Color(0.55, 0.6, 0.72), Vector3(1, 0.28, 1), 0.3)
			ProcMesh.sphere(ship, 0.75, Vector3(0, 0.3, 0), Color(0.5, 1.0, 0.6), Vector3(1, 0.9, 1), 0.2, 0.7)
			for i in 6:
				var a: float = TAU * float(i) / 6.0
				ProcMesh.sphere(ship, 0.16, Vector3(cos(a) * 1.25, -0.12, sin(a) * 1.25), Color(1.0, 0.9, 0.3), Vector3.ONE, 0.4, 1.5)
			_bits.append(ship)
		"kenzo":
			_dust = _puffs(self, 26, 0.35, Color(0.4, 1.0, 1.0, 0.9), 0.4, true)
			_dust.position = Vector3(0, 0.9, 1.4)
		"mamu":
			_look.top_level = true
			_look.global_transform = Transform3D.IDENTITY
			for i in 13:
				var r: float = lerpf(0.5, 0.3, float(i) / 12.0)
				_bits.append(ProcMesh.sphere(_look, r, Vector3.ZERO, Color(0.55, 0.38, 0.27) if i % 2 == 0 else Color(0.48, 0.32, 0.22)))
		"faisca":
			var circle: MeshInstance3D = _ring(_look, Color(0.8, 0.4, 1.0), 0.95)
			_bits.append(circle)
			var rune: MeshInstance3D = _mesh(_look, _star(), SecretLib.neon(Color(0.9, 0.6, 1.0), 1.3, 0.8))
			rune.rotation.x = -PI * 0.5
			_bits.append(rune)
			_dust = _puffs(self, 34, 0.7, Color(0.8, 0.4, 1.0), 0.45, true)
			_dust.mesh = _star()
			_dust.position = Vector3(0, 0.8, 1.6)
			_dust.angle_max = 360.0


func _animate(delta: float) -> void:
	var fade: float = clampf(minf(_age * 8.0, (_life - _age) * 5.0), 0.01, 1.0)
	if _dust != null and is_instance_valid(_dust) and _life - _age < 0.6:
		_dust.emitting = false
	match id:
		"brunhild", "cometa":
			for i in _bits.size():
				var flick: float = 1.0 + 0.16 * sin(_age * 47.0 + float(i) * 1.7)
				_bits[i].scale = Vector3(fade, fade * flick, fade)
		"rexton":
			for i in 4:
				var t: float = clampf(_age * 1.5 - 0.13 * float(i), 0.0, 1.0)
				_bits[i].visible = t > 0.0 and t < 1.0
				_bits[i].position = Vector3(0, 1.6, -2.0 - ROAR_REACH * t)
				_bits[i].scale = Vector3.ONE * (1.0 + 5.0 * t)
			_bits[4].scale = Vector3.ONE * fade * (1.0 + 0.08 * sin(_age * 60.0))
		"runa":
			var home: Vector3 = user.global_position + Vector3.UP * 1.8
			var far: Vector3 = target.global_position + Vector3.UP * 2.0 if target != null else home + Vector3.UP * 2.6
			var go: float = smoothstep(0.0, 0.5, _age) * (1.0 - smoothstep(0.55, 1.1, _age))
			_look.global_position = home.lerp(far, go) + Vector3.UP * sin(go * PI) * 1.6
			if target != null and far.distance_to(home) > 1.0:
				_look.look_at(_look.global_position + (far - home), Vector3.UP)
			_look.scale = Vector3.ONE * maxf(fade, 0.05) * 1.25
			if not _bits.is_empty():
				_bits[0].visible = _age > 0.5
		"ugo":
			_bits[0].rotation.x -= user.speed * delta / 1.9
			_look.position.y = 1.5 + absf(sin(_age * 9.0)) * 0.18
			_look.scale = Vector3.ONE * clampf(_age * 7.0, 0.3, 1.0)
		"farao":
			for i in _bits.size():
				_bits[i].rotation.y += delta * (9.0 + float(i))
				_bits[i].scale = Vector3(fade, fade * (0.9 + 0.15 * sin(_age * 5.0 + float(i))), fade)
		"trixie":
			var y: float = user.velocity.y if _mine else 0.0
			var squash: float = clampf(y * 0.012, -0.12, 0.16)
			_look.scale = Vector3(1.0 - squash, 1.0 + squash, 1.0 - squash) * clampf(_age * 9.0, 0.4, 1.0)
			_look.rotation.z = sin(_age * 7.0) * 0.12
		"olaf":
			_ice_mesh.transparency = clampf(1.0 - (_life - _age) * 1.2, 0.0, 0.95)
			if _age > SPILL_TIME and _dust != null and is_instance_valid(_dust):
				_dust.queue_free()
				_dust = null
		"zuzu":
			if target == null or _bits.is_empty():
				return
			global_position = Vector3(target.global_position.x, target.global_position.y - (3.0 if not _blocked else 0.0) * clampf(_age * 2.0, 0.0, 1.0), target.global_position.z)
			_look.scale = Vector3(fade, 1.0, fade)
			for i in 3:
				var t: float = fposmod(_age * 0.9 + float(i) / 3.0, 1.0)
				_bits[1 + i].position.y = 6.6 * t
				_bits[1 + i].scale = Vector3.ONE * lerpf(2.4, 0.6, t)
			_bits[4].rotation.y += delta * 5.0
		"kenzo":
			for b in _bits:
				var t: float = clampf((_age - float(b.get_meta("t"))) / 0.38, 0.0, 1.0)
				b.visible = t < 1.0
				b.scale = Vector3.ONE * lerpf(0.7, 1.7, t)
				b.position.z = lerpf(-2.2, 2.5, t)
		"mamu":
			var a: Vector3 = user.global_position + Vector3.UP * 1.1 - user.global_basis.z * 1.3
			var b: Vector3 = target.global_position + Vector3.UP * 1.0 if target != null else a
			var out: float = smoothstep(0.0, 0.32, _age) * (1.0 - smoothstep(0.6, 1.1, _age))
			b = a.lerp(b, out)
			for i in _bits.size():
				var t: float = float(i) / float(_bits.size() - 1)
				var p: Vector3 = a.lerp(b, t)
				p.y += sin(t * PI) * 1.5 * out + sin(t * 9.0 - _age * 12.0) * 0.2 * out
				_bits[i].global_position = p
				_bits[i].visible = out > 0.02
		"faisca":
			var grow: float = smoothstep(0.0, 0.4, _age)
			for i in 2:
				_bits[i].position.y = 0.25 + 0.05 * float(i)
				_bits[i].visible = _age < 0.75
			_bits[0].scale = Vector3.ONE * (0.8 + 2.2 * grow)
			_bits[1].scale = Vector3.ONE * (0.8 + 2.0 * grow)
			_bits[1].rotation.z += delta * 5.0


## Rexton: "!" em cima de quem se assustou e o item voando longe.
func _startle(other: KartController) -> void:
	var mark: Label3D = _word("!", Color(1.0, 0.35, 0.2), 230)
	mark.top_level = true
	mark.global_position = other.global_position + Vector3.UP * 3.0
	if other.held_item == ItemDefs.Type.NONE:
		return
	var pic := Sprite3D.new()
	pic.texture = ItemDefs.icon(other.held_item)
	pic.pixel_size = 1.3 / maxf(float(pic.texture.get_width()), 1.0)
	pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	get_parent().add_child(pic)
	pic.global_position = other.global_position + Vector3.UP * 2.0
	var tw: Tween = pic.create_tween().set_parallel()
	tw.tween_property(pic, "global_position", pic.global_position + Vector3(randf_range(-3, 3), 2.6, 0), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(pic, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.chain().tween_callback(pic.queue_free)


## Kenzo: um golpe de luz por arrancada, cada um inclinado para um lado.
func _slash(n: int) -> void:
	var tint: Color = [Color(0.3, 1.0, 1.0), Color(1.0, 0.3, 0.8), Color(1.0, 1.0, 1.0)][n - 1]
	for i in 2:
		var cut: MeshInstance3D = _mesh(_look, _crescent(2.1 + 0.5 * float(i), 0.45), SecretLib.neon(tint, 1.4, 0.9 - 0.4 * float(i)))
		cut.rotation = Vector3(-0.5, 0.0, [0.7, -0.7, 0.0][n - 1])
		cut.set_meta("t", _age + 0.05 * float(i))
		cut.position.y = 1.1
		_bits.append(cut)


func _paint_ice() -> void:
	if _ice.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var up := Vector3.UP * 0.07
	for i in _ice.size() - 1:
		var a: Vector3 = _ice[i]["at"] as Vector3 + up
		var b: Vector3 = _ice[i + 1]["at"] as Vector3 + up
		# beirada irregular, como água que congelou
		var sa: Vector3 = (_ice[i]["side"] as Vector3) * (0.86 + 0.14 * sin(float(i) * 2.3))
		var sb: Vector3 = (_ice[i + 1]["side"] as Vector3) * (0.86 + 0.14 * sin(float(i + 1) * 2.3))
		for p: Vector3 in [a - sa, a + sa, b + sb, a - sa, b + sb, b - sb]:
			st.set_uv(Vector2(p.x, p.z) * 0.25)
			st.add_vertex(p)
	_ice_mesh.mesh = st.commit()
	if not _shared.has("gelo"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.72, 0.93, 1.0, 0.86)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.08
		m.metallic_specular = 0.9
		m.emission_enabled = true
		m.emission = Color(0.25, 0.55, 0.75)
		m.emission_energy_multiplier = 0.45
		_shared["gelo"] = m
	_ice_mesh.material_override = _shared["gelo"] as Material


# ===================================================================== peças

func _mesh(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Cone de luz. Deitado (chama, com a ponta para trás) ou em pé (raio do disco).
func _cone(parent: Node3D, at: Vector3, r: float, length: float, tint: Color, alpha: float, lying: bool = true, tip: float = 0.02) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = tip
	c.height = length
	c.radial_segments = 18
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var mat: StandardMaterial3D = SecretLib.neon(tint, 1.4, alpha)
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var mi: MeshInstance3D = _mesh(parent, c, mat)
	mi.position = at
	if lying:
		mi.rotation.x = PI * 0.5
	return mi


func _ring(parent: Node3D, tint: Color, alpha: float) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 36
	t.ring_segments = 5
	return _mesh(parent, t, SecretLib.neon(tint, 1.4, alpha))


func _word(text: String, tint: Color, size: int) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.009
	l.outline_size = size / 5
	l.modulate = tint
	l.outline_modulate = Color(0.15, 0.04, 0.0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(l)
	return l


## Partículas macias que ficam para trás do kart.
func _puffs(parent: Node3D, amount: int, life: float, tint: Color, size: float, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.9, 0.4, 0.3)
	p.direction = Vector3(0, 0.6, 1)
	p.spread = 35.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.3
	p.angle_max = 180.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	ramp.colors = PackedColorArray([Color(tint, 0.0), tint, Color(tint, 0.0)])
	p.color_ramp = ramp
	var q := QuadMesh.new()
	var key: String = "puff_%s" % glow
	if not _shared.has(key):
		_shared[key] = _soft_mat(glow)
	q.material = _shared[key] as Material
	p.mesh = q
	parent.add_child(p)
	return p


static func _soft_mat(glow: bool, round_look: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if round_look:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		m.albedo_texture = tex
	return m


## Estrela de cinco pontas.
static func _star() -> Mesh:
	if _shared.has("estrela"):
		return _shared["estrela"] as Mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var pts: Array[Vector3] = [Vector3.ZERO]
		for k in 2:
			var a: float = TAU * float(i + k) / 10.0 + PI * 0.5
			var r: float = 0.5 if (i + k) % 2 == 0 else 0.21
			pts.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
		for p in pts:
			st.set_normal(Vector3.BACK)
			st.set_color(Color.WHITE)
			st.add_vertex(p)
	st.set_material(_soft_mat(true, false))
	_shared["estrela"] = st.commit()
	return _shared["estrela"] as Mesh


## Meia-lua (golpe de lâmina, onda da proa), no plano XY com a barriga para cima.
static func _crescent(r: float, thick: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 20
	for i in n:
		var pts: Array[Vector3] = []
		for k in 2:
			var t: float = float(i + k) / float(n)
			var a: float = lerpf(0.12, 0.88, t) * PI
			var w: float = thick * sin(t * PI)
			pts.append(Vector3(cos(a), sin(a), 0.0) * (r - w))
			pts.append(Vector3(cos(a), sin(a), 0.0) * (r + w * 0.25))
		for j: int in [0, 1, 3, 0, 3, 2]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(pts[j])
	return st.commit()


## Redemoinho: fita que sobe girando e abrindo.
static func _spiral() -> Mesh:
	if _shared.has("espiral"):
		return _shared["espiral"] as Mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 60
	for i in n:
		var pts: Array[Vector3] = []
		for k in 2:
			var t: float = float(i + k) / float(n)
			var a: float = t * TAU * 4.0
			var r: float = 0.35 + 1.5 * t
			var p := Vector3(cos(a) * r, t * 4.4, sin(a) * r)
			pts.append(p)
			pts.append(p + Vector3.UP * 0.26 * sin(t * PI))
		for j: int in [0, 1, 3, 0, 3, 2]:
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[j])
	_shared["espiral"] = st.commit()
	return _shared["espiral"] as Mesh


## Luva mágica roxa, com a palma virada para a frente (-Z).
func _hand(root: Node3D) -> void:
	var skin := Color(0.72, 0.38, 0.95)
	ProcMesh.sphere(root, 0.55, Vector3.ZERO, skin, Vector3(1.0, 0.55, 1.05), 0.4, 0.5)
	for i in 4:
		var x: float = -0.42 + 0.28 * float(i)
		ProcMesh.capsule(root, 0.13, 0.75, Vector3(x, 0.05, -0.72), skin, Vector3(80, 0, -x * 25.0))
		ProcMesh.capsule(root, 0.12, 0.5, Vector3(x * 1.1, -0.16, -1.1), skin, Vector3(35, 0, 0))
	ProcMesh.capsule(root, 0.14, 0.7, Vector3(0.62, 0.0, -0.2), skin, Vector3(75, -45, 0))
	ProcMesh.cyl(root, 0.42, 0.4, Vector3(0, 0, 0.6), Color(0.3, 0.12, 0.45), Vector3(90, 0, 0), 0.5)
	ProcMesh.torus(root, 0.38, 0.52, Vector3(0, 0, 0.42), Color(1.0, 0.8, 0.25), Vector3(90, 0, 0), 0.6)


func _egg(root: Node3D) -> void:
	var tone: Color = user.stats.accent_color
	var body: MeshInstance3D = ProcMesh.sphere(root, 1.0, Vector3(0, 1.55, 0), Color(1.0, 0.95, 0.84), Vector3(1.4, 1.75, 1.45), 0.35)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in 13: # manchas em espiral pela casca
		var y: float = lerpf(-0.75, 0.85, float(i) / 12.0)
		var a: float = float(i) * 2.4
		var r: float = sqrt(1.0 - y * y)
		var dir := Vector3(cos(a) * r, y, sin(a) * r)
		var spot: MeshInstance3D = ProcMesh.sphere(root, 0.24 + 0.08 * float(i % 3), Vector3(0, 1.55, 0) + dir * Vector3(1.36, 1.7, 1.41),
			tone if i % 2 == 0 else tone.lerp(Color(0.4, 0.85, 0.35), 0.6), Vector3(1, 1, 0.22), 0.4)
		spot.basis = Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(1, 1, 0.22))
