extends Node3D

# Probe temporal: guarda un PNG de la estetica y cierra.
# Uso: godot res://escenas/prueba_estetica.tscn -- --modo=1 --nombre=grabado_1
func _ready() -> void:
	var nombre := "estetica"
	var modo := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--modo="):
			modo = int(a.split("=")[1])
		elif a.begins_with("--nombre="):
			nombre = a.split("=")[1]

	if modo >= 0:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/grabado.gdshader")
		mat.set_shader_parameter("modo", modo)
		$PostProceso/Dither.material = mat

	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png("/home/wsalex/.hermes/profiles/game-engineer-local/cache/scratch/%s.png" % nombre)
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()
