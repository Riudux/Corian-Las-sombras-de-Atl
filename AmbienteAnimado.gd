extends Node2D

# Efectos ambientales procedurales livianos (Godot 3.5 / HTML5) para dar vida a los escenarios.
# Presets disponibles: "lago_soleado", "lluvia_bosque", "templo_magico", "pueblo_soleado", "cocina_calida"

var preset: String = "lago_soleado"
var tiempo: float = 0.0
var _rng = RandomNumberGenerator.new()

var _gotas = []
var _salpicaduras = []
var _motas = []
var _mariposas = []
var _hojas = []
var _ondas_agua = []
var _brillos_agua = []
var _vapor = []

var _rect_lago = Rect2(445, 185, 165, 95)
var _pos_tamales = Vector2(205, 465)
var _pos_altar = Vector2(509, 300)


func configurar(tipo_preset: String):
	preset = tipo_preset
	z_index = 25


func _ready():
	_rng.randomize()
	match preset:
		"lago_soleado":
			_iniciar_lago()
			_iniciar_motas(22, Color(1.0, 0.96, 0.72, 0.55), 14.0)
			_iniciar_mariposas(3)
			_iniciar_hojas(7)
		"lluvia_bosque":
			_iniciar_lluvia(70)
		"templo_magico":
			_iniciar_motas(28, Color(0.55, 0.92, 1.0, 0.65), 18.0)
		"pueblo_soleado":
			_iniciar_motas(18, Color(1.0, 0.96, 0.78, 0.45), 12.0)
			_iniciar_mariposas(2)
			_iniciar_hojas(6)
		"cocina_calida":
			_iniciar_vapor(14)
			_iniciar_motas(12, Color(1.0, 0.95, 0.80, 0.35), 8.0)


func _iniciar_lago():
	_ondas_agua.clear()
	for i in range(6):
		_ondas_agua.append({
			"pos": Vector2(
				_rng.randf_range(_rect_lago.position.x + 18, _rect_lago.end.x - 18),
				_rng.randf_range(_rect_lago.position.y + 14, _rect_lago.end.y - 14)
			),
			"fase": _rng.randf_range(0.0, 1.0),
			"vel": _rng.randf_range(0.28, 0.45),
			"radio_max": _rng.randf_range(16.0, 30.0)
		})

	_brillos_agua.clear()
	for i in range(14):
		_brillos_agua.append({
			"pos": Vector2(
				_rng.randf_range(_rect_lago.position.x + 8, _rect_lago.end.x - 8),
				_rng.randf_range(_rect_lago.position.y + 8, _rect_lago.end.y - 8)
			),
			"ancho": _rng.randf_range(8.0, 20.0),
			"fase": _rng.randf_range(0.0, TAU),
			"vel": _rng.randf_range(1.6, 3.2)
		})


func _iniciar_lluvia(cantidad: int):
	_gotas.clear()
	for i in range(cantidad):
		_gotas.append({
			"pos": Vector2(_rng.randf_range(0, 1080), _rng.randf_range(-100, 620)),
			"vel": _rng.randf_range(420.0, 620.0),
			"largo": _rng.randf_range(12.0, 22.0),
			"alfa": _rng.randf_range(0.18, 0.38)
		})
	_salpicaduras.clear()
	for i in range(10):
		_salpicaduras.append({
			"pos": Vector2(_rng.randf_range(80, 940), _rng.randf_range(260, 560)),
			"fase": _rng.randf_range(0.0, 1.0),
			"vel": _rng.randf_range(1.4, 2.4)
		})


func _iniciar_motas(cantidad: int, color_base: Color, velocidad_y: float):
	_motas.clear()
	for i in range(cantidad):
		_motas.append({
			"pos": Vector2(_rng.randf_range(40, 980), _rng.randf_range(40, 560)),
			"radio": _rng.randf_range(1.5, 3.4),
			"vel_y": _rng.randf_range(velocidad_y * 0.5, velocidad_y * 1.2),
			"fase": _rng.randf_range(0.0, TAU),
			"amplitud": _rng.randf_range(8.0, 22.0),
			"color": color_base
		})


func _iniciar_mariposas(cantidad: int):
	var colores = [
		Color(1.0, 0.85, 0.25, 0.92),
		Color(0.45, 0.88, 1.0, 0.90),
		Color(1.0, 0.58, 0.32, 0.90)
	]
	_mariposas.clear()
	for i in range(cantidad):
		_mariposas.append({
			"centro": Vector2(_rng.randf_range(220, 820), _rng.randf_range(210, 440)),
			"radio_x": _rng.randf_range(38.0, 85.0),
			"radio_y": _rng.randf_range(18.0, 42.0),
			"fase": _rng.randf_range(0.0, TAU),
			"vel": _rng.randf_range(0.55, 0.95),
			"aleteo": _rng.randf_range(11.0, 16.0),
			"color": colores[i % colores.size()]
		})


func _iniciar_hojas(cantidad: int):
	var colores = [
		Color(0.32, 0.68, 0.28, 0.78),
		Color(0.48, 0.76, 0.30, 0.75),
		Color(0.84, 0.70, 0.26, 0.72)
	]
	_hojas.clear()
	for i in range(cantidad):
		_hojas.append({
			"pos": Vector2(_rng.randf_range(60, 960), _rng.randf_range(-40, 560)),
			"vel_y": _rng.randf_range(18.0, 34.0),
			"vel_x": _rng.randf_range(-16.0, 16.0),
			"fase": _rng.randf_range(0.0, TAU),
			"tam": _rng.randf_range(4.0, 6.5),
			"color": colores[i % colores.size()]
		})


func _iniciar_vapor(cantidad: int):
	_vapor.clear()
	for i in range(cantidad):
		_vapor.append({
			"x_base": _pos_tamales.x + _rng.randf_range(-58.0, 58.0),
			"fase": _rng.randf_range(0.0, 1.0),
			"vel": _rng.randf_range(0.28, 0.50),
			"radio": _rng.randf_range(5.0, 10.0)
		})


func _process(delta):
	tiempo += delta

	for o in _ondas_agua:
		o["fase"] += o["vel"] * delta
		if o["fase"] >= 1.0:
			o["fase"] = 0.0
			o["pos"] = Vector2(
				_rng.randf_range(_rect_lago.position.x + 18, _rect_lago.end.x - 18),
				_rng.randf_range(_rect_lago.position.y + 14, _rect_lago.end.y - 14)
			)

	for g in _gotas:
		g["pos"].x -= g["vel"] * 0.22 * delta
		g["pos"].y += g["vel"] * delta
		if g["pos"].y > 630.0 or g["pos"].x < -20.0:
			g["pos"] = Vector2(_rng.randf_range(0, 1140), _rng.randf_range(-60, -10))

	for s in _salpicaduras:
		s["fase"] += s["vel"] * delta
		if s["fase"] >= 1.0:
			s["fase"] = 0.0
			s["pos"] = Vector2(_rng.randf_range(80, 940), _rng.randf_range(260, 560))

	for m in _motas:
		m["pos"].y -= m["vel_y"] * delta
		if m["pos"].y < -10.0:
			m["pos"].y = 610.0
			m["pos"].x = _rng.randf_range(40, 980)

	for h in _hojas:
		h["pos"].y += h["vel_y"] * delta
		h["pos"].x += (h["vel_x"] + sin(tiempo * 2.0 + h["fase"]) * 18.0) * delta
		if h["pos"].y > 615.0:
			h["pos"] = Vector2(_rng.randf_range(60, 960), -15.0)

	for v in _vapor:
		v["fase"] += v["vel"] * delta
		if v["fase"] >= 1.0:
			v["fase"] = 0.0
			v["x_base"] = _pos_tamales.x + _rng.randf_range(-58.0, 58.0)

	update()


func _draw():
	if preset == "lago_soleado":
		_dibujar_lago()

	if preset == "templo_magico":
		_dibujar_aura_altar()

	if preset == "lluvia_bosque":
		_dibujar_lluvia()

	if preset == "cocina_calida":
		_dibujar_vapor()

	_dibujar_motas()
	_dibujar_hojas()
	_dibujar_mariposas()


func _dibujar_lago():
	# Reflejos horizontales de luz bailando sobre el agua
	for b in _brillos_agua:
		var pulso = 0.5 + 0.5 * sin(tiempo * b["vel"] + b["fase"])
		var dx = sin(tiempo * 1.1 + b["fase"]) * 6.0
		var p = b["pos"] + Vector2(dx, 0)
		var col = Color(0.85, 0.97, 1.0, 0.16 + 0.34 * pulso)
		draw_line(p - Vector2(b["ancho"] * 0.5, 0), p + Vector2(b["ancho"] * 0.5, 0), col, 2.0)

	# Ondas expansivas suaves sobre la superficie del lago
	for o in _ondas_agua:
		var f = o["fase"]
		var rx = lerp(4.0, o["radio_max"], f)
		var ry = rx * 0.45
		var alfa = sin(f * PI) * 0.42
		var col = Color(0.88, 0.98, 1.0, alfa)
		_dibujar_elipse(o["pos"], rx, ry, col, 1.6)


func _dibujar_elipse(centro: Vector2, rx: float, ry: float, color: Color, grosor: float):
	var pasos = 18
	var prev = centro + Vector2(rx, 0)
	for i in range(1, pasos + 1):
		var ang = (float(i) / float(pasos)) * TAU
		var actual = centro + Vector2(cos(ang) * rx, sin(ang) * ry)
		draw_line(prev, actual, color, grosor)
		prev = actual


func _dibujar_aura_altar():
	var pulso = 0.5 + 0.5 * sin(tiempo * 2.2)
	var radio = 42.0 + pulso * 10.0
	draw_arc(_pos_altar, radio, 0, TAU, 32, Color(0.45, 0.90, 1.0, 0.12 + pulso * 0.14), 2.0)


func _dibujar_lluvia():
	for g in _gotas:
		var fin = g["pos"] + Vector2(-g["largo"] * 0.22, g["largo"])
		draw_line(g["pos"], fin, Color(0.76, 0.88, 1.0, g["alfa"]), 1.3)

	for s in _salpicaduras:
		var f = s["fase"]
		var r = lerp(2.0, 9.0, f)
		var alfa = (1.0 - f) * 0.28
		_dibujar_elipse(s["pos"], r, r * 0.45, Color(0.80, 0.92, 1.0, alfa), 1.1)


func _dibujar_vapor():
	for v in _vapor:
		var f = v["fase"]
		var pos = Vector2(
			v["x_base"] + sin(tiempo * 2.2 + f * 5.0) * 8.0,
			_pos_tamales.y - f * 58.0
		)
		var alfa = sin(f * PI) * 0.28
		var r = lerp(v["radio"] * 0.6, v["radio"] * 1.4, f)
		draw_circle(pos, r, Color(1.0, 0.98, 0.94, alfa))


func _dibujar_motas():
	for m in _motas:
		var x = m["pos"].x + sin(tiempo * 1.3 + m["fase"]) * m["amplitud"]
		var pulso = 0.55 + 0.45 * sin(tiempo * 2.8 + m["fase"])
		var col = m["color"]
		col.a *= pulso
		draw_circle(Vector2(x, m["pos"].y), m["radio"], col)


func _dibujar_hojas():
	for h in _hojas:
		var ang = tiempo * 2.5 + h["fase"]
		var tam = h["tam"]
		var dir = Vector2(cos(ang), sin(ang)) * tam
		var perp = Vector2(-dir.y, dir.x) * 0.55
		var p = h["pos"]
		var pts = PoolVector2Array([p - dir, p + perp, p + dir, p - perp])
		draw_colored_polygon(pts, h["color"])


func _dibujar_mariposas():
	for b in _mariposas:
		var a = tiempo * b["vel"] + b["fase"]
		var pos = b["centro"] + Vector2(sin(a) * b["radio_x"], sin(a * 2.0) * b["radio_y"])
		var ala = 3.0 + abs(sin(tiempo * b["aleteo"] + b["fase"])) * 5.5
		var col = b["color"]
		draw_circle(pos + Vector2(-ala * 0.7, -2.0), ala * 0.55, col)
		draw_circle(pos + Vector2(ala * 0.7, -2.0), ala * 0.55, col)
		draw_line(pos + Vector2(0, -4), pos + Vector2(0, 4), Color(0.15, 0.12, 0.10, 0.85), 1.5)
