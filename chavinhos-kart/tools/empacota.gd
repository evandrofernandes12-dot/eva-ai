extends SceneTree
## Junta os arquivos de cada pista secreta em um pacote separado, que o navegador só baixa quando precisa.
## Uso: godot --headless --path . --script tools/empacota.gd -- build/web

const DIR: String = "res://assets/secretas/"
const EXTRAS: Dictionary = {"brinquedos": "brinq_", "videogame": "video_"}


func _init() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var files: PackedStringArray = DirAccess.get_files_at(DIR)
	var problems: int = 0
	for id in ["naves", "dinos", "castelo", "submersa", "doces", "brinquedos", "vulcao", "videogame"]:
		var packer := PCKPacker.new()
		packer.pck_start(ProjectSettings.globalize_path("res://") + out + "/secreta-%s.pck" % id)
		var count: int = 0
		for f in files:
			if not f.ends_with(".import"):
				continue
			var name: String = f.trim_suffix(".import")
			var mine: bool = name.begins_with(id) or name == "piso_%s.jpg" % id or name.begins_with(str(EXTRAS.get(id, "?")))
			if not mine:
				continue
			var cfg := ConfigFile.new()
			cfg.load(DIR + f)
			var target: String = str(cfg.get_value("remap", "path", ""))
			if target == "" or not FileAccess.file_exists(target):
				push_error("Sem importação: " + name)
				problems += 1
				continue
			packer.add_file(DIR + f, DIR + f)
			packer.add_file(target, target)
			count += 1
		packer.flush()
		print("PACOTE %s: %d arquivos" % [id, count])
		if count < 4:
			problems += 1
	quit(1 if problems > 0 else 0)
