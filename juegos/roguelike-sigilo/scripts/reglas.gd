class_name Reglas
extends RefCounted

# Toda la logica del juego vive aca y no sabe nada de nodos ni de dibujo.
# Asi se puede probar sin abrir el juego.

const MAPA := [
	"####################",
	"#..................#",
	"#..####......####..#",
	"#..#..#......#..#..#",
	"#..#..#......#..#..#",
	"#..####......####..#",
	"#..................#",
	"#....######........#",
	"#....#....#........#",
	"#....#....#........#",
	"#..................#",
	"####################",
]

# x, y, energia, radio
const LUCES := [
	[9, 1, 1.0, 6.0],
	[4, 3, 1.0, 4.0],
	[14, 3, 1.0, 4.0],
	[9, 5, 0.8, 5.0],
	[7, 8, 1.0, 4.0],
]

const RANGO_VISTA := 6.0
const COS_CONO := 0.82       # ~35 grados a cada lado
const UMBRAL_SOMBRA := 0.30  # debajo de esto la trama es cobertura
const DECAIMIENTO := 0.8     # sospecha que se pierde por segundo

var ancho := 0
var alto := 0
var celdas : Array[PackedInt32Array] = []
var luz : Array[PackedFloat32Array] = []

func cargar() -> void:
	alto = MAPA.size()
	ancho = MAPA[0].length()
	celdas.clear()
	for y in alto:
		var fila := PackedInt32Array()
		for x in ancho:
			fila.append(1 if MAPA[y][x] == "#" else 0)
		celdas.append(fila)
	calcular_luz()

func es_piso(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= ancho or c.y >= alto:
		return false
	return celdas[c.y][c.x] == 0

func calcular_luz() -> void:
	luz.clear()
	for y in alto:
		var fila := PackedFloat32Array()
		for x in ancho:
			var v := 0.0
			var celda := Vector2i(x, y)
			if es_piso(celda):
				for l in LUCES:
					var origen := Vector2i(l[0], l[1])
					var radio: float = l[3]
					var dist := Vector2(celda - origen).length()
					if dist <= radio and los(origen, celda):
						v = maxf(v, float(l[2]) * (1.0 - dist / radio))
			fila.append(v)
		luz.append(fila)

func luz_en(c: Vector2i) -> float:
	if c.x < 0 or c.y < 0 or c.x >= ancho or c.y >= alto:
		return 0.0
	return luz[c.y][c.x]

# Bresenham: true si no hay muro entre a y b
func los(a: Vector2i, b: Vector2i) -> bool:
	var dx := absi(b.x - a.x)
	var dy := absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var err := dx - dy
	var p := a
	while p != b:
		var e2 := 2 * err
		if e2 > -dy:
			err -= dy
			p.x += sx
		if e2 < dx:
			err += dx
			p.y += sy
		if p != b and not es_piso(p):
			return false
	return true

# Regla central: la luz del grabado define la visibilidad.
# Poca luz = la trama te tapa, aunque estes dentro del cono.
func ve_jugador(celda: Vector2i, dir: Vector2i, jugador: Vector2i) -> bool:
	var delta := Vector2(jugador - celda)
	var dist := delta.length()
	if dist < 0.5:
		return true
	if dist > RANGO_VISTA:
		return false
	if luz_en(jugador) < UMBRAL_SOMBRA and dist > 1.5:
		return false
	if not los(celda, jugador):
		return false
	var frente := Vector2(dir)
	if frente.length() < 0.5:
		return true
	return delta.normalized().dot(frente.normalized()) >= COS_CONO

# En tiempo real no hay deteccion instantanea: la sospecha se llena por segundo.
# Cerca y bien iluminado llena casi de golpe; lejos y en penumbra, lento.
func tasa_sospecha(dist: float, luz: float) -> float:
	var f_dist := clampf(1.0 - dist / RANGO_VISTA, 0.0, 1.0)
	var f_luz := clampf((luz - UMBRAL_SOMBRA) / 0.7, 0.0, 1.0)
	return 0.30 + 0.90 * f_dist + 0.80 * f_luz
