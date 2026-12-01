extends Node
## Carrega todas as cenas (.tscn) e recursos (.tres) do projeto e instancia
## as cenas, para achar referências quebradas.
## Uso: Godot --headless --path . res://tests/load_all_test.tscn

var failures: PackedStringArray = []
var count := 0


func _ready() -> void:
	_scan("res://")
	print("LOAD ALL: %s arquivos, %s falhas %s" % [count, failures.size(), failures])
	get_tree().quit()


func _scan(path: String) -> void:
	for dir_name in DirAccess.get_directories_at(path):
		if dir_name.begins_with(".") or dir_name == "addons":
			continue
		_scan(path.path_join(dir_name))
	for file in DirAccess.get_files_at(path):
		if not (file.ends_with(".tscn") or file.ends_with(".tres")):
			continue
		var full := path.path_join(file)
		if full.begins_with("res://tests/"):
			continue
		count += 1
		var res := ResourceLoader.load(full)
		if res == null:
			failures.append(full)
		elif res is PackedScene and full != "res://scenes/arena/arena.tscn" and full != "res://scenes/menu/menu_ide.tscn":
			var instance := (res as PackedScene).instantiate()
			if instance == null:
				failures.append(full + " (instanciar)")
			else:
				instance.free()
