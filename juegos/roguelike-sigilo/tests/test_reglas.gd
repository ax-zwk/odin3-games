extends SceneTree

# Pruebas de la logica, sin abrir el juego:
#   godot --headless --path /home/wsalex/roguelike-sigilo --script res://tests/test_reglas.gd

var fallos := 0

func _ok(nombre: String, cond: bool) -> void:
	if cond:
		print("  ok    ", nombre)
	else:
		print("  FALLA ", nombre)
		fallos += 1

func _init() -> void:
	var ReglasScript = load("res://scripts/reglas.gd")
	var r = ReglasScript.new()
	r.cargar()

	print("mapa")
	_ok("20x12", r.ancho == 20 and r.alto == 12)
	var uniforme := true
	for fila in ReglasScript.MAPA:
		if fila.length() != 20:
			uniforme = false
	_ok("todas las filas de 20", uniforme)

	print("colisiones")
	_ok("borde es muro", not r.es_piso(Vector2i(0, 0)))
	_ok("pasillo es piso", r.es_piso(Vector2i(9, 1)))
	_ok("fuera del mapa no es piso", not r.es_piso(Vector2i(-1, 5)))

	print("linea de vision")
	_ok("pasillo despejado", r.los(Vector2i(1, 1), Vector2i(18, 1)))
	_ok("muro bloquea", not r.los(Vector2i(4, 3), Vector2i(7, 3)))

	print("luz")
	var lit: float = r.luz_en(Vector2i(9, 4))
	var oscuro: float = r.luz_en(Vector2i(3, 10))
	print("  luz(9,4)=%.2f  luz(3,10)=%.2f" % [lit, oscuro])
	_ok("centro iluminado", lit > 0.3)
	_ok("esquina a oscuras", oscuro < 0.05)

	print("deteccion")
	_ok("ve en pasillo iluminado", r.ve_jugador(Vector2i(9, 1), Vector2i(1, 0), Vector2i(13, 1)))
	_ok("no ve en la oscuridad", not r.ve_jugador(Vector2i(9, 1), Vector2i(-1, 1), Vector2i(2, 10)))
	_ok("no ve de espaldas", not r.ve_jugador(Vector2i(9, 1), Vector2i(-1, 0), Vector2i(13, 1)))
	_ok("ve a un paso de distancia", r.ve_jugador(Vector2i(3, 9), Vector2i(0, 1), Vector2i(3, 10)))
	_ok("no ve detras de un muro", not r.ve_jugador(Vector2i(2, 3), Vector2i(1, 0), Vector2i(7, 3)))

	print("sospecha (tiempo real)")
	var cerca: float = r.tasa_sospecha(1.0, 0.8)
	var lejos: float = r.tasa_sospecha(5.0, 0.8)
	var penumbra: float = r.tasa_sospecha(3.0, 0.35)
	var luz_alta: float = r.tasa_sospecha(3.0, 0.9)
	print("  cerca=%.2f/s  lejos=%.2f/s  penumbra=%.2f/s  iluminado=%.2f/s" % [cerca, lejos, penumbra, luz_alta])
	_ok("cerca llena mas rapido que lejos", cerca > lejos)
	_ok("iluminado llena mas rapido que en penumbra", luz_alta > penumbra)
	_ok("nunca detecta instantaneo", cerca < 10.0)

	if fallos == 0:
		print("\nTODAS LAS PRUEBAS PASARON")
	quit(1 if fallos > 0 else 0)
