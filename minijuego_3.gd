extends Node2D

const GOLPES_NECESARIOS = 6
const TIEMPO_LIMITE = 50.0
const VELOCIDAD_ATL = 250.0
const VELOCIDAD_MAPACHE = 215.0
const RANGO_GOLPE = 108.0
const COOLDOWN_GOLPE = 0.30
const LIMITE_MIN = Vector2(115.0, 275.0)
const LIMITE_MAX = Vector2(910.0, 415.0)

const PERDISTE_SCENE = preload("res://perdiste.tscn")
const SONIDOS_SCRIPT = preload("res://SonidosMinijuego.gd")
const RAMA_TEXTURE = preload("res://assets/Rama.svg")
const MAPACHE_GOLPEADO_TEXTURE = preload("res://assets/mapache_golpeado.png")
const FRAGMENTO_4_TEXTURE = preload("res://assets/estrella_fragmento4.png")
const FUENTE_HUD = preload("res://dialogues/PressStart2P-Regular.ttf")
const DIALOGO_REDENCION = preload("res://dialogues/redencion_mapache.tres")

const CHARRA_SCENE = preload("res://charra_pinta.tscn")
const ZORRO_SCENE = preload("res://zorro.tscn")
const TORTUGA_SCENE = preload("res://tortuga.tscn")
const ARDILLA_SCENE = preload("res://ardilla.tscn")
const VENADO_SCENE = preload("res://venado.tscn")

var sonidos
var jugador
var anim_atl
var mapache
var sprite_mapache_normal
var sprite_mapache_golpeado
var anim_mapache
var paquete_frutas
var capa_efectos
var capa_hud

var estado = "esperando" # esperando, jugando, cinematica, completado, perdido
var golpes = 0
var tiempo_restante = TIEMPO_LIMITE
var cooldown_golpe = 0.0
var tiempo_mapache_golpeado = 0.0
var direccion_atl = Vector2.RIGHT
var destino_mapache = Vector2(740, 340)
var tiempo_cambio_ruta = 0.0

var frutas_suelo = []
var frutas_volando = []
var textos_flotantes = []

var panel_inicio
var etiqueta_iniciar
var etiqueta_tiempo
var etiqueta_progreso
var barra_progreso
var panel_hud_izq
var panel_hud_der
var pantalla_perdiste

var rng = RandomNumberGenerator.new()


func _ready():
	rng.randomize()
	variables.ultimo_minijuego = "res://minijuego_3.tscn"

	sonidos = SONIDOS_SCRIPT.new()
	sonidos.name = "Sonidos"
	add_child(sonidos)

	capa_efectos = Node2D.new()
	capa_efectos.name = "CapaEfectos"
	capa_efectos.z_index = 40
	add_child(capa_efectos)

	_configurar_personajes()
	_construir_hud()
	_actualizar_hud()


func _configurar_personajes():
	jugador = get_node("player_atl")
	jugador.puedo_moverme = false
	jugador.set_physics_process(false)
	jugador.set_process_unhandled_input(false)
	jugador.position = Vector2(220, 340)
	jugador.scale = Vector2(0.42, 0.42)
	jugador.z_index = 20
	anim_atl = jugador.get_node_or_null("Sprite/AnimationPlayer")
	if anim_atl and anim_atl.has_animation("derecha"):
		anim_atl.play("derecha")
		anim_atl.seek(0.0, true)
		anim_atl.stop(false)

	mapache = get_node("Mapache")
	mapache.position = Vector2(740, 340)
	mapache.scale = Vector2(0.38, 0.38)
	mapache.z_index = 20
	sprite_mapache_normal = mapache.get_node("Mapache")
	sprite_mapache_normal.position = Vector2.ZERO
	anim_mapache = sprite_mapache_normal.get_node_or_null("AnimationPlayer")
	if anim_mapache:
		anim_mapache.stop()
	var col_m = mapache.get_node_or_null("CollisionShape2D")
	if col_m:
		col_m.position = Vector2.ZERO
		col_m.disabled = true

	sprite_mapache_golpeado = Sprite.new()
	sprite_mapache_golpeado.name = "MapacheGolpeado"
	sprite_mapache_golpeado.texture = MAPACHE_GOLPEADO_TEXTURE
	sprite_mapache_golpeado.visible = false
	mapache.add_child(sprite_mapache_golpeado)

	# Montoncito de frutas que carga el mapache al correr
	paquete_frutas = Node2D.new()
	paquete_frutas.position = Vector2(0, -18)
	paquete_frutas.z_index = 5
	mapache.add_child(paquete_frutas)
	var colores = [Color(0.95, 0.25, 0.22), Color(0.98, 0.78, 0.18), Color(0.32, 0.82, 0.35), Color(0.96, 0.50, 0.16)]
	var offsets = [Vector2(-18, 0), Vector2(0, -10), Vector2(18, 0), Vector2(-9, 10), Vector2(10, 10)]
	for i in range(offsets.size()):
		var f = _crear_poligono_fruta(colores[i % colores.size()], 14.0)
		f.position = offsets[i]
		paquete_frutas.add_child(f)


func _crear_poligono_fruta(color_fruta: Color, radio: float = 9.0) -> Node2D:
	var n = Node2D.new()
	var cuerpo = Polygon2D.new()
	var pts = PoolVector2Array()
	for i in range(10):
		var a = (float(i) / 10.0) * TAU
		pts.append(Vector2(cos(a) * radio, sin(a) * radio))
	cuerpo.polygon = pts
	cuerpo.color = color_fruta
	n.add_child(cuerpo)

	var hoja = Polygon2D.new()
	hoja.polygon = PoolVector2Array([Vector2(0, -radio), Vector2(radio * 0.6, -radio * 1.4), Vector2(radio * 0.2, -radio * 0.7)])
	hoja.color = Color(0.24, 0.72, 0.26)
	n.add_child(hoja)
	return n


func _crear_fuente(tamano):
	var fuente = DynamicFont.new()
	fuente.font_data = FUENTE_HUD
	fuente.size = tamano
	fuente.outline_size = 2
	fuente.outline_color = Color(0.05, 0.05, 0.08, 0.92)
	return fuente


func _crear_estilo_panel(color_fondo, color_borde, mx = 14, my = 10):
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = color_fondo
	estilo.border_color = color_borde
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = mx
	estilo.content_margin_right = mx
	estilo.content_margin_top = my
	estilo.content_margin_bottom = my
	return estilo


func _construir_hud():
	capa_hud = CanvasLayer.new()
	capa_hud.layer = 50
	add_child(capa_hud)

	# Panel izquierdo: tiempo restante
	panel_hud_izq = PanelContainer.new()
	panel_hud_izq.rect_position = Vector2(18, 16)
	panel_hud_izq.rect_min_size = Vector2(210, 0)
	panel_hud_izq.add_stylebox_override("panel", _crear_estilo_panel(Color(0.08, 0.11, 0.17, 0.86), Color(0.45, 0.82, 1.0, 0.92)))
	capa_hud.add_child(panel_hud_izq)

	etiqueta_tiempo = Label.new()
	etiqueta_tiempo.add_font_override("font", _crear_fuente(11))
	etiqueta_tiempo.add_color_override("font_color", Color(1, 1, 1))
	panel_hud_izq.add_child(etiqueta_tiempo)

	# Panel derecho: golpes / fruta recuperada
	panel_hud_der = PanelContainer.new()
	panel_hud_der.rect_position = Vector2(736, 16)
	panel_hud_der.rect_min_size = Vector2(270, 0)
	panel_hud_der.add_stylebox_override("panel", _crear_estilo_panel(Color(0.08, 0.11, 0.17, 0.86), Color(0.98, 0.78, 0.30, 0.92)))
	capa_hud.add_child(panel_hud_der)

	var vbox_der = VBoxContainer.new()
	vbox_der.add_constant_override("separation", 6)
	panel_hud_der.add_child(vbox_der)

	etiqueta_progreso = Label.new()
	etiqueta_progreso.add_font_override("font", _crear_fuente(10))
	etiqueta_progreso.add_color_override("font_color", Color(1.0, 0.90, 0.45))
	vbox_der.add_child(etiqueta_progreso)

	barra_progreso = ProgressBar.new()
	barra_progreso.max_value = GOLPES_NECESARIOS
	barra_progreso.value = 0
	barra_progreso.percent_visible = false
	barra_progreso.rect_min_size = Vector2(0, 14)
	var estilo_bg = StyleBoxFlat.new()
	estilo_bg.bg_color = Color(0.16, 0.18, 0.24, 0.9)
	estilo_bg.set_corner_radius_all(6)
	var estilo_fill = StyleBoxFlat.new()
	estilo_fill.bg_color = Color(0.32, 0.85, 0.45, 1.0)
	estilo_fill.set_corner_radius_all(6)
	barra_progreso.add_stylebox_override("bg", estilo_bg)
	barra_progreso.add_stylebox_override("fg", estilo_fill)
	vbox_der.add_child(barra_progreso)

	# Panel de inicio
	panel_inicio = PanelContainer.new()
	panel_inicio.rect_position = Vector2(212, 175)
	panel_inicio.rect_min_size = Vector2(600, 220)
	panel_inicio.add_stylebox_override("panel", _crear_estilo_panel(Color(0.07, 0.09, 0.14, 0.92), Color(0.98, 0.84, 0.42, 0.95), 26, 20))
	capa_hud.add_child(panel_inicio)

	var vbox_in = VBoxContainer.new()
	vbox_in.add_constant_override("separation", 14)
	vbox_in.alignment = BoxContainer.ALIGN_CENTER
	panel_inicio.add_child(vbox_in)

	var titulo = Label.new()
	titulo.text = "¡ALCANZA AL MAPACHE!"
	titulo.align = Label.ALIGN_CENTER
	titulo.add_font_override("font", _crear_fuente(15))
	titulo.add_color_override("font_color", Color(1.0, 0.88, 0.38))
	vbox_in.add_child(titulo)

	var desc = Label.new()
	desc.text = "Muévete con Flechas o WASD.\nAcércate al mapache y presiona Espacio o Clic\npara darle con la rama y recuperar la fruta."
	desc.align = Label.ALIGN_CENTER
	desc.autowrap = true
	desc.add_font_override("font", _crear_fuente(9))
	desc.add_color_override("font_color", Color(0.95, 0.96, 1.0))
	vbox_in.add_child(desc)

	etiqueta_iniciar = Label.new()
	etiqueta_iniciar.text = "Presiona cualquier tecla o Clic para empezar"
	etiqueta_iniciar.align = Label.ALIGN_CENTER
	etiqueta_iniciar.add_font_override("font", _crear_fuente(9))
	etiqueta_iniciar.add_color_override("font_color", Color(0.55, 0.95, 0.72))
	vbox_in.add_child(etiqueta_iniciar)


func _actualizar_hud():
	if etiqueta_tiempo:
		etiqueta_tiempo.text = "TIEMPO: %ds" % int(ceil(max(0.0, tiempo_restante)))
	if etiqueta_progreso:
		etiqueta_progreso.text = "FRUTA: %d / %d" % [golpes, GOLPES_NECESARIOS]
	if barra_progreso:
		barra_progreso.value = golpes


func _unhandled_input(event):
	if estado == "esperando":
		var iniciar = false
		if event is InputEventKey and event.pressed and not event.echo:
			iniciar = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
			iniciar = true
		if iniciar:
			get_tree().set_input_as_handled()
			estado = "jugando"
			if panel_inicio:
				panel_inicio.visible = false
			sonidos.reproducir_entrega_ok()
		return

	if estado != "jugando":
		return

	var atacar = false
	if event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_SPACE:
		atacar = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		atacar = true

	if atacar and cooldown_golpe <= 0.0:
		get_tree().set_input_as_handled()
		_intentar_golpe()


func _process(delta):
	_actualizar_frutas_volando(delta)
	_actualizar_textos_flotantes(delta)

	if estado == "esperando":
		if etiqueta_iniciar:
			etiqueta_iniciar.modulate.a = 0.55 + 0.45 * abs(sin(OS.get_ticks_msec() * 0.005))
		return

	if estado != "jugando":
		return

	cooldown_golpe = max(0.0, cooldown_golpe - delta)
	tiempo_restante -= delta
	_actualizar_hud()

	if tiempo_restante <= 0.0:
		estado = "perdido"
		sonidos.reproducir_derrota()
		_mostrar_pantalla_perdiste()
		return

	_mover_atl(delta)
	_mover_mapache(delta)


func _mover_atl(delta):
	var mov = Vector2.ZERO
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		mov.x += 1
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		mov.x -= 1
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		mov.y += 1
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		mov.y -= 1

	if mov != Vector2.ZERO:
		mov = mov.normalized()
		direccion_atl = mov
		jugador.position += mov * VELOCIDAD_ATL * delta
		jugador.position.x = clamp(jugador.position.x, LIMITE_MIN.x, LIMITE_MAX.x)
		jugador.position.y = clamp(jugador.position.y, LIMITE_MIN.y, LIMITE_MAX.y)
		_animar_atl(mov)
	else:
		if anim_atl:
			anim_atl.stop()


func _animar_atl(dir: Vector2):
	if not anim_atl:
		return
	var nombre = "abajo"
	if abs(dir.x) > abs(dir.y):
		nombre = "derecha" if dir.x > 0.0 else "izquierda"
	else:
		nombre = "abajo" if dir.y > 0.0 else "arriba"
	if anim_atl.has_animation(nombre):
		if anim_atl.current_animation != nombre or not anim_atl.is_playing():
			anim_atl.play(nombre)


func _mover_mapache(delta):
	if tiempo_mapache_golpeado > 0.0:
		tiempo_mapache_golpeado = max(0.0, tiempo_mapache_golpeado - delta)
		if tiempo_mapache_golpeado == 0.0:
			sprite_mapache_golpeado.visible = false
			sprite_mapache_normal.visible = true
		return

	tiempo_cambio_ruta -= delta
	var dist_atl = mapache.position.distance_to(jugador.position)
	if tiempo_cambio_ruta <= 0.0 or mapache.position.distance_to(destino_mapache) < 28.0 or dist_atl < 145.0:
		_elegir_destino_escape()
		tiempo_cambio_ruta = rng.randf_range(0.85, 1.55)

	var dir = (destino_mapache - mapache.position).normalized()
	var vel = VELOCIDAD_MAPACHE + golpes * 6.0
	mapache.position += dir * vel * delta
	mapache.position.x = clamp(mapache.position.x, LIMITE_MIN.x, LIMITE_MAX.x)
	mapache.position.y = clamp(mapache.position.y, LIMITE_MIN.y, LIMITE_MAX.y)
	_animar_mapache(dir)


func _elegir_destino_escape():
	var mejor = destino_mapache
	var mejor_dist = -1.0
	for _i in range(8):
		var candidato = Vector2(
			rng.randf_range(LIMITE_MIN.x + 25.0, LIMITE_MAX.x - 25.0),
			rng.randf_range(LIMITE_MIN.y + 10.0, LIMITE_MAX.y - 10.0)
		)
		var d = candidato.distance_to(jugador.position)
		if d > mejor_dist:
			mejor_dist = d
			mejor = candidato
	destino_mapache = mejor


func _animar_mapache(dir: Vector2):
	if not anim_mapache:
		return
	var nombre = "mapache_abajo"
	if abs(dir.x) > abs(dir.y):
		nombre = "mapache_derecha" if dir.x > 0.0 else "mapache_izquierda"
	else:
		nombre = "mapache_abajo" if dir.y > 0.0 else "mapache_arriba"
	if anim_mapache.has_animation(nombre):
		if anim_mapache.current_animation != nombre or not anim_mapache.is_playing():
			anim_mapache.play(nombre)


func _intentar_golpe():
	cooldown_golpe = COOLDOWN_GOLPE
	_mostrar_ramazo()

	var dist = jugador.position.distance_to(mapache.position)
	if dist <= RANGO_GOLPE and tiempo_mapache_golpeado <= 0.0:
		golpes += 1
		sonidos.reproducir_golpe()
		sonidos.reproducir_acierto()
		_actualizar_hud()

		sprite_mapache_normal.visible = false
		sprite_mapache_golpeado.visible = true
		tiempo_mapache_golpeado = 0.45

		# Empujón ligero al mapache y suelta frutas
		var empuje = (mapache.position - jugador.position).normalized()
		mapache.position += empuje * 26.0
		mapache.position.x = clamp(mapache.position.x, LIMITE_MIN.x, LIMITE_MAX.x)
		mapache.position.y = clamp(mapache.position.y, LIMITE_MIN.y, LIMITE_MAX.y)

		_soltar_frutas(mapache.position, 4)
		_crear_texto_flotante("¡SOLTÓ FRUTA!", mapache.position + Vector2(-55, -55), Color(1.0, 0.92, 0.35))

		if golpes >= GOLPES_NECESARIOS:
			_iniciar_cinematica_redencion()
	else:
		sonidos.reproducir_golpe()


func _mostrar_ramazo():
	var rama = Sprite.new()
	rama.texture = RAMA_TEXTURE
	rama.position = jugador.position + direccion_atl * 34.0
	rama.scale = Vector2(1.5, 1.5)
	rama.rotation = direccion_atl.angle() - 0.8
	capa_efectos.add_child(rama)

	var tw = get_tree().create_tween().set_parallel(true)
	tw.tween_property(rama, "rotation", rama.rotation + 1.9, 0.16)
	tw.tween_property(rama, "modulate:a", 0.0, 0.22)
	yield(tw, "finished")
	if is_instance_valid(rama):
		rama.queue_free()


func _soltar_frutas(origen: Vector2, cantidad: int):
	var colores = [Color(0.95, 0.25, 0.22), Color(0.98, 0.78, 0.18), Color(0.32, 0.82, 0.35), Color(0.96, 0.50, 0.16)]
	for _i in range(cantidad):
		var fruta = _crear_poligono_fruta(colores[rng.randi() % colores.size()], 8.5)
		fruta.position = origen
		capa_efectos.add_child(fruta)
		var destino = origen + Vector2(rng.randf_range(-75.0, 75.0), rng.randf_range(-30.0, 45.0))
		destino.x = clamp(destino.x, LIMITE_MIN.x, LIMITE_MAX.x)
		destino.y = clamp(destino.y, LIMITE_MIN.y, LIMITE_MAX.y)
		frutas_volando.append({
			"nodo": fruta,
			"origen": origen,
			"destino": destino,
			"t": 0.0,
			"dur": 0.42,
			"borrar_al_llegar": false
		})
		frutas_suelo.append(fruta)


func _iniciar_cinematica_redencion():
	estado = "cinematica"
	if panel_hud_izq:
		panel_hud_izq.visible = false
	if panel_hud_der:
		panel_hud_der.visible = false
	if paquete_frutas:
		paquete_frutas.visible = false
	if anim_atl:
		anim_atl.stop()
	if anim_mapache:
		anim_mapache.stop()

	sonidos.reproducir_victoria()

	# Mapache derrotado con cara de sorpresa/golpeado en el centro
	sprite_mapache_normal.visible = false
	sprite_mapache_golpeado.visible = true

	var tw_pos = get_tree().create_tween().set_parallel(true)
	tw_pos.tween_property(jugador, "position", Vector2(455, 345), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_pos.tween_property(mapache, "position", Vector2(585, 345), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	yield(tw_pos, "finished")

	if anim_atl and anim_atl.has_animation("derecha"):
		anim_atl.play("derecha")
		anim_atl.seek(0.0, true)
		anim_atl.stop(false)

	# 1. Círculo de habitantes alrededor de Atl y el mapache
	var habitantes = _crear_circulo_habitantes()
	yield(get_tree().create_timer(0.7), "timeout")

	# 2. Atl reparte la fruta a todos los habitantes
	for h in habitantes:
		_lanzar_fruta_regalo(jugador.position + Vector2(0, -10), h.position + Vector2(0, -12))
		sonidos.reproducir_entrega_ok()
		yield(get_tree().create_timer(0.28), "timeout")

	yield(get_tree().create_timer(0.65), "timeout")

	# 3. Atl también comparte la misma cantidad de fruta con el mapache
	_lanzar_fruta_regalo(jugador.position + Vector2(0, -10), mapache.position + Vector2(0, -12))
	sonidos.reproducir_entrega_ok()
	yield(get_tree().create_timer(0.55), "timeout")

	# 4. El mapache se redime: vuelve a su cara amable y muestra un corazón
	sprite_mapache_golpeado.visible = false
	sprite_mapache_normal.visible = true
	sprite_mapache_normal.frame = 0
	_mostrar_corazon(mapache.position + Vector2(0, -52))
	sonidos.reproducir_acierto()
	yield(get_tree().create_timer(1.1), "timeout")

	# 5. Todos agradecen y celebran
	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_REDENCION)
	yield(DialogueManager, "dialogue_finished")

	# 6. El mapache en silencio se acerca un poco y le regala el último fragmento
	var tw_acercar = get_tree().create_tween()
	tw_acercar.tween_property(mapache, "position:x", 545.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	yield(tw_acercar, "finished")

	_animar_regalo_fragmento(mapache.position + Vector2(-10, -18), jugador.position + Vector2(10, -18))
	if variables and variables.sonidos_ui:
		variables.sonidos_ui.reproducir_fragmento_encajado()
	yield(get_tree().create_timer(1.0), "timeout")

	DialogueManager.show_example_dialogue_balloon("regalo", DIALOGO_REDENCION)
	yield(DialogueManager, "dialogue_finished")

	variables.minijuego_3_ganado = true
	variables.fragmentos_obtenidos = 3
	estado = "completado"
	get_tree().change_scene("res://pueblo.tscn")


func _crear_circulo_habitantes() -> Array:
	var lista = []
	var defs = [
		{"escena": CHARRA_SCENE, "pos": Vector2(315, 295), "escala": 0.36},
		{"escena": ZORRO_SCENE, "pos": Vector2(375, 420), "escala": 0.34},
		{"escena": TORTUGA_SCENE, "pos": Vector2(520, 440), "escala": 0.34},
		{"escena": ARDILLA_SCENE, "pos": Vector2(675, 415), "escala": 0.30},
		{"escena": VENADO_SCENE, "pos": Vector2(705, 295), "escala": 0.34}
	]
	for d in defs:
		var npc = d["escena"].instance()
		npc.position = d["pos"]
		npc.scale = Vector2(d["escala"], d["escala"])
		npc.z_index = 18
		npc.modulate.a = 0.0
		add_child(npc)
		npc.set_physics_process(false)
		npc.set_process(false)
		for hijo in npc.get_children():
			if hijo is Sprite:
				hijo.position = Vector2.ZERO
				hijo.frame = 0
			elif hijo is CollisionShape2D:
				hijo.disabled = true
		var tw = get_tree().create_tween()
		tw.tween_property(npc, "modulate:a", 1.0, 0.45)
		lista.append(npc)
	return lista


func _lanzar_fruta_regalo(origen: Vector2, destino: Vector2):
	var f = _crear_poligono_fruta(Color(0.98, 0.45, 0.18), 9.5)
	f.position = origen
	capa_efectos.add_child(f)
	frutas_volando.append({
		"nodo": f,
		"origen": origen,
		"destino": destino,
		"t": 0.0,
		"dur": 0.45,
		"borrar_al_llegar": true
	})


func _mostrar_corazon(pos: Vector2):
	var corazon = Polygon2D.new()
	corazon.polygon = PoolVector2Array([
		Vector2(0, 14), Vector2(-14, 0), Vector2(-14, -10), Vector2(-7, -15),
		Vector2(0, -8), Vector2(7, -15), Vector2(14, -10), Vector2(14, 0)
	])
	corazon.color = Color(0.98, 0.24, 0.42, 1.0)
	corazon.position = pos
	corazon.scale = Vector2(0.2, 0.2)
	capa_efectos.add_child(corazon)

	var tw = get_tree().create_tween().set_parallel(true)
	tw.tween_property(corazon, "scale", Vector2(1.15, 1.15), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(corazon, "position:y", pos.y - 26.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _animar_regalo_fragmento(origen: Vector2, destino: Vector2):
	var frag = Sprite.new()
	frag.texture = FRAGMENTO_4_TEXTURE
	frag.position = origen
	frag.scale = Vector2(0.55, 0.55)
	frag.modulate = Color(1.4, 1.5, 1.2, 1.0)
	capa_efectos.add_child(frag)

	var tw = get_tree().create_tween().set_parallel(true)
	tw.tween_property(frag, "position", destino, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(frag, "scale", Vector2(0.95, 0.95), 0.45)
	yield(tw, "finished")
	var tw2 = get_tree().create_tween()
	tw2.tween_property(frag, "modulate:a", 0.0, 0.35)
	yield(tw2, "finished")
	if is_instance_valid(frag):
		frag.queue_free()


func _actualizar_frutas_volando(delta):
	var i = frutas_volando.size() - 1
	while i >= 0:
		var f = frutas_volando[i]
		f["t"] += delta
		var p = clamp(f["t"] / f["dur"], 0.0, 1.0)
		var pos = f["origen"].linear_interpolate(f["destino"], p)
		pos.y -= sin(p * PI) * 42.0
		if is_instance_valid(f["nodo"]):
			f["nodo"].position = pos
		if p >= 1.0:
			if f["borrar_al_llegar"] and is_instance_valid(f["nodo"]):
				f["nodo"].queue_free()
			frutas_volando.remove(i)
		i -= 1


func _crear_texto_flotante(texto, pos, color):
	var lbl = Label.new()
	lbl.text = texto
	lbl.rect_position = pos
	lbl.add_font_override("font", _crear_fuente(10))
	lbl.add_color_override("font_color", color)
	capa_efectos.add_child(lbl)
	textos_flotantes.append({"nodo": lbl, "vida": 0.8})


func _actualizar_textos_flotantes(delta):
	var i = textos_flotantes.size() - 1
	while i >= 0:
		var item = textos_flotantes[i]
		item["vida"] -= delta
		item["nodo"].rect_position.y -= 34.0 * delta
		item["nodo"].modulate.a = clamp(item["vida"] / 0.8, 0.0, 1.0)
		if item["vida"] <= 0.0:
			item["nodo"].queue_free()
			textos_flotantes.remove(i)
		i -= 1


func _mostrar_pantalla_perdiste():
	if pantalla_perdiste:
		return
	pantalla_perdiste = PERDISTE_SCENE.instance()
	var capa = CanvasLayer.new()
	capa.layer = 100
	capa.add_child(pantalla_perdiste)
	add_child(capa)
