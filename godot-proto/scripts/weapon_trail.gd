extends MeshInstance3D
class_name WeaponTrail
## Rastro da lâmina no golpe: fita entre a base e a ponta da arma, guardada nos últimos quadros e apagando
## com a idade (aditivo, sem luz). Fica no mundo (top_level); liga/desliga com `ativo`.

const VIDA := 0.16               # s que cada pedaço do rastro dura
const MAX_PONTOS := 24

var base_local := Vector3.ZERO   # no espaço do modelo da arma (pai do WeaponInstance)
var ponta_local := Vector3.UP
var arma: Node3D
var cor := Color(1.0, 0.92, 0.7)
var ativo := false
var _pts: Array = []             # [base, ponta, idade]
var _im := ImmediateMesh.new()
var _mat: StandardMaterial3D

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.disable_fog = true   # aditivo: a neblina somada deixava o brilho leitoso de dia
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material_override = _mat

func _process(delta: float) -> void:
	for p: Array in _pts:
		p[2] += delta
	while not _pts.is_empty() and float(_pts[0][2]) > VIDA:
		_pts.pop_front()
	if ativo and is_instance_valid(arma):
		var t := arma.global_transform
		_pts.append([t * base_local, t * ponta_local, 0.0])
		if _pts.size() > MAX_PONTOS:
			_pts.pop_front()
	_im.clear_surfaces()
	if _pts.size() < 2:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p: Array in _pts:
		var a := 1.0 - float(p[2]) / VIDA
		_im.surface_set_color(Color(cor.r, cor.g, cor.b, 0.0))
		_im.surface_add_vertex(p[0])
		_im.surface_set_color(Color(cor.r * a * 0.75, cor.g * a * 0.75, cor.b * a * 0.75, a * 0.7))
		_im.surface_add_vertex(p[1])
	_im.surface_end()
