extends Node3D

# Capa de presentacion + loop en tiempo real. La logica pura esta en scripts/reglas.gd.

const TAM := 1.0
const ALTO_MURO := 1.6
const CONO_ANGULO := 35.0

const VEL_SIGILO := 2.2    # celdas por segundo
const VEL_CORRER := 4.2
const VEL_GUARDIA := 1.5
const VEL_ALERTA := 3.0
const DIST_ATAJO := 0.75   # mas cerca que esto, te borra

const RUTAS := [
	[[9, 1], [17, 1], [17, 6], [13, 6]],
	[[17, 10], [6, 10], [6, 6]],
]

var reglas := Reglas.new()
var inicio_jugador := Vector2(3, 10)
var pos_jugador := Vector2(3, 10)
var borrones := 0
var bloqueado := false
var corriendo := false
var sospecha := 0.0

var guardias : Array[Dictionary] = []
var nodo_jugador : MeshInstance3D
var hud : Label

var mat_piso_cache := {}
var mat_muro : StandardMaterial3D
var mat_jugador : StandardMaterial3D
var malla_piso : PlaneMesh
var malla_muro : BoxMesh

func _ready() -> void:
	reglas.cargar()
	_registrar_acciones()
	_crear_materiales()
	_crear_piso()
	_crear_reticula()
	_crear_muros()
	_crear_jugador()
	_crear_guardias()
	_crear_hud()
	$Camara.look_at_from_position(Vector3(9.5, 16.0, 19.0), Vector3(9.5, 0.0, 5.5), Vector3.UP)
	_actualizar_hud()
	if "--captura" in OS.get_cmdline_user_args():
		_captura()
	if "--demo" in OS.get_cmdline_user_args():
		_demo()

func _physics_process(delta: float) -> void:
	if bloqueado:
		return
	_actualizar_jugador(delta)
	_actualizar_guardias(delta)
	_actualizar_hud()

# --- construccion de la escena ---

func _mat(c: Color, sin_sombra := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if sin_sombra:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _crear_materiales() -> void:
	mat_muro = _mat(Color(0.66, 0.63, 0.57), false)
	mat_jugador = _mat(Color(0.88, 0.22, 0.18))

func _crear_piso() -> void:
	malla_piso = PlaneMesh.new()
	malla_piso.size = Vector2(TAM, TAM)
	var contenedor := Node3D.new()
	contenedor.name = "Piso"
	add_child(contenedor)
	for y in reglas.alto:
		for x in reglas.ancho:
			var celda := Vector2i(x, y)
			if not reglas.es_piso(celda):
				continue
			# la luz del grabado se cuantiza en 6 bandas: de ahi sale la trama
			var nivel := roundi(reglas.luz_en(celda) * 5.0)
			if not mat_piso_cache.has(nivel):
				var c := Color(0.82, 0.80, 0.74) * (0.48 + 0.52 * (nivel / 5.0))
				mat_piso_cache[nivel] = _mat(c)
			var m := MeshInstance3D.new()
			m.mesh = malla_piso
			m.material_override = mat_piso_cache[nivel]
			m.position = Vector3(x * TAM, 0.0, y * TAM)
			contenedor.add_child(m)

func _crear_reticula() -> void:
	# la reticula del grabado: lineas finas entre celdas
	var contenedor := Node3D.new()
	contenedor.name = "Reticula"
	add_child(contenedor)
	var mat := _mat(Color(0.16, 0.15, 0.16))
	var vertical := BoxMesh.new()
	vertical.size = Vector3(0.03, 0.02, reglas.alto)
	var horizontal := BoxMesh.new()
	horizontal.size = Vector3(reglas.ancho, 0.02, 0.03)
	for i in reglas.ancho + 1:
		var m := MeshInstance3D.new()
		m.mesh = vertical
		m.material_override = mat
		m.position = Vector3(i - 0.5, 0.012, (reglas.alto - 1) * 0.5)
		contenedor.add_child(m)
	for j in reglas.alto + 1:
		var m := MeshInstance3D.new()
		m.mesh = horizontal
		m.material_override = mat
		m.position = Vector3((reglas.ancho - 1) * 0.5, 0.012, j - 0.5)
		contenedor.add_child(m)

func _crear_muros() -> void:
	malla_muro = BoxMesh.new()
	malla_muro.size = Vector3(TAM, ALTO_MURO, TAM)
	var contenedor := Node3D.new()
	contenedor.name = "Muros"
	add_child(contenedor)
	for y in reglas.alto:
		for x in reglas.ancho:
			if reglas.es_piso(Vector2i(x, y)):
				continue
			var m := MeshInstance3D.new()
			m.mesh = malla_muro
			m.material_override = mat_muro
			m.position = Vector3(x * TAM, ALTO_MURO * 0.5, y * TAM)
			contenedor.add_child(m)

func _crear_jugador() -> void:
	nodo_jugador = MeshInstance3D.new()
	nodo_jugador.name = "Jugador"
	var caja := BoxMesh.new()
	caja.size = Vector3(0.55, 1.1, 0.55)
	nodo_jugador.mesh = caja
	nodo_jugador.material_override = mat_jugador
	add_child(nodo_jugador)
	_ubicar_jugador()

func _crear_guardias() -> void:
	guardias.clear()
	for i in RUTAS.size():
		var ruta: Array = RUTAS[i]
		var inicio := Vector2(ruta[0][0], ruta[0][1])
		var g := {
			"ruta": ruta,
			"idx": 1,
			"pos": inicio,
			"dir": _dir_celda(Vector2(ruta[1][0], ruta[1][1]) - inicio),
			"sospecha": 0.0,
			"estado": "patrulla",
			"t_cono": 0.0,
		}
		var nodo := MeshInstance3D.new()
		nodo.name = "Guardia%d" % i
		var caja := BoxMesh.new()
		caja.size = Vector3(0.55, 1.3, 0.55)
		nodo.mesh = caja
		g["mat_cuerpo"] = _mat(Color(0.90, 0.62, 0.12))
		nodo.material_override = g["mat_cuerpo"]
		add_child(nodo)
		var cono := MeshInstance3D.new()
		cono.name = "Cono"
		var mat_cono := _mat(Color(1.0, 0.80, 0.30, 0.32))
		mat_cono.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_cono.cull_mode = BaseMaterial3D.CULL_DISABLED
		cono.material_override = mat_cono
		nodo.add_child(cono)
		g["nodo"] = nodo
		g["cono"] = cono
		guardias.append(g)
		_ubicar_guardia(g)

func _crear_hud() -> void:
	hud = Label.new()
	hud.position = Vector2(8, 6)
	hud.add_theme_font_size_override("font_size", 10)
	hud.add_theme_color_override("font_color", Color(0.96, 0.93, 0.83))
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	hud.add_theme_constant_override("shadow_offset_x", 1)
	hud.add_theme_constant_override("shadow_offset_y", 1)
	$HUD.add_child(hud)

# --- loop en tiempo real ---

func _registrar_acciones() -> void:
	_crear_accion("mover_arriba", [KEY_W, KEY_UP])
	_crear_accion("mover_abajo", [KEY_S, KEY_DOWN])
	_crear_accion("mover_izquierda", [KEY_A, KEY_LEFT])
	_crear_accion("mover_derecha", [KEY_D, KEY_RIGHT])
	_crear_accion("correr", [KEY_SHIFT])
	# mando (Odin 3 / gamepad): stick izquierdo para moverse, LB o RB para correr
	_crear_eje_mando("mover_izquierda", JOY_AXIS_LEFT_X, -1.0)
	_crear_eje_mando("mover_derecha", JOY_AXIS_LEFT_X, 1.0)
	_crear_eje_mando("mover_arriba", JOY_AXIS_LEFT_Y, -1.0)
	_crear_eje_mando("mover_abajo", JOY_AXIS_LEFT_Y, 1.0)
	_crear_boton_mando("correr", JOY_BUTTON_LEFT_SHOULDER)
	_crear_boton_mando("correr", JOY_BUTTON_RIGHT_SHOULDER)

func _crear_accion(nombre: String, teclas: Array) -> void:
	if not InputMap.has_action(nombre):
		InputMap.add_action(nombre, 0.2)
	else:
		InputMap.action_set_deadzone(nombre, 0.2)
	for k in teclas:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(nombre, ev)

func _crear_eje_mando(nombre: String, eje: JoyAxis, valor: float) -> void:
	if not InputMap.has_action(nombre):
		InputMap.add_action(nombre, 0.2)
	var ev := InputEventJoypadMotion.new()
	ev.axis = eje
	ev.axis_value = valor
	InputMap.action_add_event(nombre, ev)

func _crear_boton_mando(nombre: String, boton: JoyButton) -> void:
	if not InputMap.has_action(nombre):
		InputMap.add_action(nombre, 0.2)
	var ev := InputEventJoypadButton.new()
	ev.button_index = boton
	InputMap.action_add_event(nombre, ev)

func _actualizar_jugador(delta: float) -> void:
	corriendo = Input.is_action_pressed("correr")
	var dir := Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo")
	var vel := VEL_CORRER if corriendo else VEL_SIGILO
	_mover_jugador(dir * vel * delta)

# mueve por eje separado para poder deslizarse contra las paredes
func _mover_jugador(desplazamiento: Vector2) -> void:
	var nx := pos_jugador.x + desplazamiento.x
	if _piso(nx, pos_jugador.y):
		pos_jugador.x = nx
	var nz := pos_jugador.y + desplazamiento.y
	if _piso(pos_jugador.x, nz):
		pos_jugador.y = nz
	_ubicar_jugador()

func _actualizar_guardias(delta: float) -> void:
	sospecha = 0.0
	for g in guardias:
		_detectar(g, delta)
		_mover_guardia(g, delta)
		_dibujar_estado(g, delta)
		sospecha = maxf(sospecha, g.sospecha)

# sin deteccion instantanea: la sospecha se llena por segundo y se enfría sola
func _detectar(g: Dictionary, delta: float) -> void:
	var pos_g: Vector2 = g["pos"]
	var celda_j := Vector2i(roundi(pos_jugador.x), roundi(pos_jugador.y))
	var dist: float = pos_g.distance_to(pos_jugador)
	var sos: float = g["sospecha"]
	if reglas.ve_jugador(Vector2i(roundi(pos_g.x), roundi(pos_g.y)), g["dir"], celda_j):
		sos = minf(1.0, sos + reglas.tasa_sospecha(dist, reglas.luz_en(celda_j)) * delta)
	else:
		sos = maxf(0.0, sos - Reglas.DECAIMIENTO * delta)
	g["sospecha"] = sos

	if sos >= 1.0:
		g["estado"] = "alerta"
	elif sos <= 0.02 and g["estado"] == "alerta":
		g["estado"] = "patrulla"

	if g["estado"] == "alerta" and dist < DIST_ATAJO:
		_borrar()

func _mover_guardia(g: Dictionary, delta: float) -> void:
	var pos_g: Vector2 = g["pos"]
	var objetivo: Vector2
	var vel: float = VEL_ALERTA if g["estado"] == "alerta" else VEL_GUARDIA
	if g["estado"] == "alerta":
		objetivo = pos_jugador
	else:
		var meta: Array = g["ruta"][g["idx"]]
		objetivo = Vector2(meta[0], meta[1])
	var d: Vector2 = objetivo - pos_g
	if d.length() < 0.04:
		if g["estado"] != "alerta":
			g["idx"] = (g["idx"] + 1) % g["ruta"].size()
		return
	g["dir"] = _dir_celda(d)
	var paso: Vector2 = d.normalized() * minf(vel * delta, d.length())
	var pos_nueva := pos_g
	if _piso(pos_g.x + paso.x, pos_g.y):
		pos_nueva.x = pos_g.x + paso.x
	if _piso(pos_nueva.x, pos_g.y + paso.y):
		pos_nueva.y = pos_g.y + paso.y
	g["pos"] = pos_nueva
	_ubicar_guardia(g)

# el cuerpo y el cono se calientan con la sospecha: naranja -> rojo
func _dibujar_estado(g: Dictionary, delta: float) -> void:
	var t: float = clampf(g.sospecha, 0.0, 1.0)
	var mat_c: StandardMaterial3D = g["mat_cuerpo"]
	mat_c.albedo_color = Color(0.90, 0.62 - 0.40 * t, 0.12 + 0.02 * t)
	var mat_k: StandardMaterial3D = g["cono"].material_override
	mat_k.albedo_color = Color(1.0, 0.80 - 0.55 * t, 0.30 - 0.20 * t, 0.30 + 0.25 * t)

	g["t_cono"] = g["t_cono"] + delta
	if g["t_cono"] > 0.08:
		g["t_cono"] = 0.0
		_actualizar_cono(g)

func _borrar() -> void:
	if bloqueado:
		return
	bloqueado = true
	borrones += 1
	hud.text = "EL BORRADOR TE BORRO   ·   x%d" % borrones
	await get_tree().create_timer(0.9).timeout
	_reiniciar()

func _reiniciar() -> void:
	pos_jugador = inicio_jugador
	_ubicar_jugador()
	for g in guardias:
		var ruta: Array = g["ruta"]
		var origen := Vector2(ruta[0][0], ruta[0][1])
		g["pos"] = origen
		g["idx"] = 1
		g["dir"] = _dir_celda(Vector2(ruta[1][0], ruta[1][1]) - origen)
		g["sospecha"] = 0.0
		g["estado"] = "patrulla"
		_ubicar_guardia(g)
	bloqueado = false
	sospecha = 0.0
	_actualizar_hud()

# --- utilidades ---

func _piso(px: float, pz: float) -> bool:
	return reglas.es_piso(Vector2i(roundi(px), roundi(pz)))

func _dir_celda(v: Vector2) -> Vector2i:
	if v.length() < 0.001:
		return Vector2i.ZERO
	if absf(v.x) >= absf(v.y):
		return Vector2i(signi(roundi(v.x)), 0)
	return Vector2i(0, signi(roundi(v.y)))

func _ubicar_jugador() -> void:
	nodo_jugador.position = Vector3(pos_jugador.x * TAM, 0.55, pos_jugador.y * TAM)

func _ubicar_guardia(g: Dictionary) -> void:
	var nodo: MeshInstance3D = g["nodo"]
	nodo.position = Vector3(g["pos"].x * TAM, 0.65, g["pos"].y * TAM)
	if g["dir"] != Vector2i.ZERO:
		nodo.rotation.y = atan2(float(g["dir"].x), float(g["dir"].y))
	_actualizar_cono(g)

# El cono se recalcula por raycast contra la grilla: se corta donde hay muro,
# asi lo que se dibuja es exactamente lo que el guardia puede ver.
func _actualizar_cono(g: Dictionary) -> void:
	var cono: MeshInstance3D = g["cono"]
	var base := atan2(float(g["dir"].x), float(g["dir"].y))
	var n := 12
	var verts := PackedVector3Array()
	verts.append(Vector3(0, 0.05, 0))
	for i in n + 1:
		var a := deg_to_rad(-CONO_ANGULO + 2.0 * CONO_ANGULO * float(i) / float(n))
		var dirw := Vector2(sin(base + a), cos(base + a))
		var d := _distancia_libre(Vector2i(roundi(g["pos"].x), roundi(g["pos"].y)), dirw, Reglas.RANGO_VISTA)
		verts.append(Vector3(sin(a) * d, 0.05, cos(a) * d))
	var indices := PackedInt32Array()
	for i in range(1, n + 1):
		indices.append(0)
		indices.append(i)
		indices.append(i + 1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	cono.mesh = malla

func _distancia_libre(origen: Vector2i, dir: Vector2, max_d: float) -> float:
	var p := Vector2(origen)
	var d := 0.0
	while d < max_d:
		d += 0.08
		var q := p + dir * d
		if not reglas.es_piso(Vector2i(roundi(q.x), roundi(q.y))):
			return maxf(d - 0.08, 0.2)
	return max_d

func _actualizar_hud() -> void:
	hud.text = "BORRONES %d    SOSPECHA %d%%\nSTICK mover  ·  LB correr  ·  START salir  ·  lo rayado te esconde" % [borrones, roundi(sospecha * 100.0)]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().quit()
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		get_tree().quit()

func _captura() -> void:
	var nombre := "juego"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nombre="):
			nombre = a.split("=")[1]
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png("/home/wsalex/.hermes/profiles/game-engineer-local/cache/scratch/%s.png" % nombre)
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

# Verificacion del loop en tiempo real sin tocar el teclado:
#   godot --headless --path ... res://escenas/juego.tscn -- --demo
func _demo() -> void:
	await get_tree().process_frame
	var dt := 1.0 / 60.0
	print("DEMO inicio  jugador=(%.1f, %.1f)" % [pos_jugador.x, pos_jugador.y])
	for f in 240:
		_mover_jugador(Vector2(VEL_SIGILO * dt, 0))
		_actualizar_guardias(dt)
		if f % 30 == 0:
			print("t=%.1fs  jugador=(%.1f, %.1f)  luz=%.2f  g0=%s sos=%.2f  g1=%s sos=%.2f  borrones=%d" % [
				float(f) * dt, pos_jugador.x, pos_jugador.y,
				reglas.luz_en(Vector2i(roundi(pos_jugador.x), roundi(pos_jugador.y))),
				guardias[0]["estado"], guardias[0]["sospecha"],
				guardias[1]["estado"], guardias[1]["sospecha"],
				borrones])
		await get_tree().process_frame
	get_tree().quit()
