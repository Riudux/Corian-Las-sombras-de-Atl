extends Node2D

const LANE_X = [406.0, 512.0, 618.0]
const PLAYER_Y = 525.0
const RACCOON_Y = 205.0
const MAX_VIDAS = 5
const GOLPES_NECESARIOS = 10
const VELOCIDAD_ROTACION_MIN = 5.5
const VELOCIDAD_ROTACION_MAX = 9.5
const VELOCIDAD_ROTACION_RAMA_ATL = -10.5
const PERDISTE_SCENE = preload("res://perdiste.tscn")
const SONIDOS_SCRIPT = preload("res://SonidosMinijuego.gd")
const RAMA_TEXTURE = preload("res://assets/Rama.svg")
const PIEDRA_TEXTURE = preload("res://assets/Piedra.svg")
const VIDA_TEXTURE = preload("res://assets/vida.png")
const VIDA_PERDIDA_TEXTURE = preload("res://assets/vida_perdida.png")
const FUENTE_HUD = preload("res://dialogues/PressStart2P-Regular.ttf")

var sonidos
var jugador
var mapache
var carril_actual = 1
var vidas = MAX_VIDAS
var tiempo = 0.0
var tiempo_spawn = 0.0
var tiempo_cambio_mapache = 1.5
var tiempo_rama = 0.0
var carril_mapache = 1
var golpes_mapache = 0
var tiempo_mapache_golpeado = 0.0
var estado = "esperando" # esperando, ataque, golpe_final, lanzamiento_final, volando, completado, perdido
var proyectiles = []
var rama_final = null
var velocidad_vuelo_mapache = Vector2.ZERO
var capa_overlays
var panel_inicio
var etiqueta_iniciar
var alerta_golpe_final
var etiqueta_vidas_valor
var etiqueta_estado
var etiqueta_controles
var contenedor_vidas
var barra_vida_mapache
var estilo_barra_mapache
var etiqueta_vida_mapache
var tween_barra_mapache
var pantalla_perdiste
var sprite_mapache_normal
var sprite_mapache_golpeado
var aleatorio = RandomNumberGenerator.new()

func _ready():
	aleatorio.randomize()
	variables.ultimo_minijuego = "res://minijuego_2.tscn"

	sonidos = SONIDOS_SCRIPT.new()
	sonidos.name = "Sonidos"
	add_child(sonidos)

	jugador = get_node("player_atl")
	jugador.puedo_moverme = false
	jugador.position = Vector2(LANE_X[carril_actual], PLAYER_Y)
	mapache = get_node("Mapache")
	# mapache.tscn fue creado como escena independiente; se centra aquí para
	# que sus offsets de edición no desplacen el personaje fuera del carril.
	sprite_mapache_normal = mapache.get_node("Mapache")
	sprite_mapache_normal.position = Vector2.ZERO
	mapache.get_node("CollisionShape2D").position = Vector2.ZERO
	mapache.scale = Vector2(0.45, 0.45)
	mapache.position = Vector2(LANE_X[carril_mapache], RACCOON_Y)
	var anim_mapache = mapache.get_node("Mapache/AnimationPlayer")
	anim_mapache.play("mapache_abajo")
	anim_mapache.seek(0.0, true)
	anim_mapache.stop(false)
	sprite_mapache_golpeado = Sprite.new()
	sprite_mapache_golpeado.name = "MapacheGolpeado"
	sprite_mapache_golpeado.texture = load("res://assets/mapache_golpeado.png")
	sprite_mapache_golpeado.visible = false
	mapache.add_child(sprite_mapache_golpeado)

	_construir_interfaz()
	_actualizar_interfaz()
	_actualizar_barra_mapache(false)
	update()

func _crear_fuente(tamano):
	var fuente = DynamicFont.new()
	fuente.font_data = FUENTE_HUD
	fuente.size = tamano
	fuente.outline_size = 2
	fuente.outline_color = Color(0.05, 0.05, 0.08, 0.92)
	return fuente

func _crear_estilo_panel(color_fondo, color_borde, margen_x = 12, margen_y = 8):
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = color_fondo
	estilo.border_color = color_borde
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = margen_x
	estilo.content_margin_right = margen_x
	estilo.content_margin_top = margen_y
	estilo.content_margin_bottom = margen_y
	return estilo

func _construir_interfaz():
	var fuente_titulo = _crear_fuente(11)
	var fuente_estado = _crear_fuente(11)
	var fuente_pequena = _crear_fuente(9)

	# Panel superior izquierdo: corazones de Atl (el jugador)
	var panel_atl = PanelContainer.new()
	panel_atl.rect_position = Vector2(18, 14)
	panel_atl.rect_min_size = Vector2(226, 0)
	panel_atl.add_stylebox_override(
		"panel",
		_crear_estilo_panel(Color(0.07, 0.11, 0.17, 0.84), Color(0.38, 0.74, 0.96, 0.92))
	)
	add_child(panel_atl)

	var vbox_atl = VBoxContainer.new()
	vbox_atl.add_constant_override("separation", 6)
	panel_atl.add_child(vbox_atl)

	var cabecera_atl = HBoxContainer.new()
	vbox_atl.add_child(cabecera_atl)

	var titulo_atl = Label.new()
	titulo_atl.text = "ATL (TÚ)"
	titulo_atl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo_atl.add_font_override("font", fuente_titulo)
	titulo_atl.add_color_override("font_color", Color(0.62, 0.90, 1.0))
	cabecera_atl.add_child(titulo_atl)

	etiqueta_vidas_valor = Label.new()
	etiqueta_vidas_valor.align = Label.ALIGN_RIGHT
	etiqueta_vidas_valor.add_font_override("font", fuente_titulo)
	etiqueta_vidas_valor.add_color_override("font_color", Color(1, 1, 1))
	cabecera_atl.add_child(etiqueta_vidas_valor)

	contenedor_vidas = HBoxContainer.new()
	contenedor_vidas.add_constant_override("separation", 6)
	vbox_atl.add_child(contenedor_vidas)

	# Panel superior derecho: barra de vida del Mapache
	var panel_mapache = PanelContainer.new()
	panel_mapache.rect_position = Vector2(746, 14)
	panel_mapache.rect_min_size = Vector2(260, 0)
	panel_mapache.add_stylebox_override(
		"panel",
		_crear_estilo_panel(Color(0.16, 0.08, 0.08, 0.84), Color(0.92, 0.38, 0.28, 0.92))
	)
	add_child(panel_mapache)

	var vbox_mapache = VBoxContainer.new()
	vbox_mapache.add_constant_override("separation", 8)
	panel_mapache.add_child(vbox_mapache)

	var cabecera_mapache = HBoxContainer.new()
	vbox_mapache.add_child(cabecera_mapache)

	var titulo_mapache = Label.new()
	titulo_mapache.text = "MAPACHE"
	titulo_mapache.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo_mapache.add_font_override("font", fuente_titulo)
	titulo_mapache.add_color_override("font_color", Color(1.0, 0.72, 0.60))
	cabecera_mapache.add_child(titulo_mapache)

	etiqueta_vida_mapache = Label.new()
	etiqueta_vida_mapache.align = Label.ALIGN_RIGHT
	etiqueta_vida_mapache.add_font_override("font", fuente_titulo)
	etiqueta_vida_mapache.add_color_override("font_color", Color(1, 1, 1))
	cabecera_mapache.add_child(etiqueta_vida_mapache)

	barra_vida_mapache = ProgressBar.new()
	barra_vida_mapache.min_value = 0
	barra_vida_mapache.max_value = GOLPES_NECESARIOS
	barra_vida_mapache.value = GOLPES_NECESARIOS
	barra_vida_mapache.step = 0.01
	barra_vida_mapache.percent_visible = false
	barra_vida_mapache.rect_min_size = Vector2(236, 22)

	var estilo_fondo_barra = StyleBoxFlat.new()
	estilo_fondo_barra.bg_color = Color(0.12, 0.08, 0.10, 0.95)
	estilo_fondo_barra.border_color = Color(0.48, 0.30, 0.28, 0.95)
	estilo_fondo_barra.set_border_width_all(2)
	estilo_fondo_barra.set_corner_radius_all(6)
	barra_vida_mapache.add_stylebox_override("bg", estilo_fondo_barra)

	estilo_barra_mapache = StyleBoxFlat.new()
	estilo_barra_mapache.bg_color = Color(0.90, 0.28, 0.22)
	estilo_barra_mapache.set_corner_radius_all(4)
	estilo_barra_mapache.border_color = Color(1.0, 0.78, 0.62, 0.45)
	estilo_barra_mapache.border_width_top = 2
	barra_vida_mapache.add_stylebox_override("fg", estilo_barra_mapache)
	vbox_mapache.add_child(barra_vida_mapache)

	# Banner superior central: mensaje de estado
	var panel_estado = PanelContainer.new()
	panel_estado.rect_position = Vector2(292, 16)
	panel_estado.rect_min_size = Vector2(440, 38)
	panel_estado.add_stylebox_override(
		"panel",
		_crear_estilo_panel(Color(0.06, 0.06, 0.10, 0.76), Color(0.85, 0.78, 0.58, 0.75), 10, 6)
	)
	add_child(panel_estado)

	etiqueta_estado = Label.new()
	etiqueta_estado.align = Label.ALIGN_CENTER
	etiqueta_estado.valign = Label.VALIGN_CENTER
	etiqueta_estado.add_font_override("font", fuente_estado)
	etiqueta_estado.add_color_override("font_color", Color(1, 1, 1))
	panel_estado.add_child(etiqueta_estado)

	# Panel inferior izquierdo: controles (fuera de los carriles)
	var panel_controles = PanelContainer.new()
	panel_controles.rect_position = Vector2(18, 534)
	panel_controles.add_stylebox_override(
		"panel",
		_crear_estilo_panel(Color(0.06, 0.06, 0.10, 0.76), Color(0.75, 0.75, 0.80, 0.55), 10, 7)
	)
	add_child(panel_controles)

	etiqueta_controles = Label.new()
	etiqueta_controles.text = "← / → Moverse\nEspacio: Lanzar rama"
	etiqueta_controles.add_font_override("font", fuente_pequena)
	etiqueta_controles.add_color_override("font_color", Color(0.95, 0.95, 0.95))
	panel_controles.add_child(etiqueta_controles)

	# Capa superior para cartel de inicio y alerta de golpe final
	capa_overlays = CanvasLayer.new()
	capa_overlays.layer = 20
	add_child(capa_overlays)

	alerta_golpe_final = Label.new()
	alerta_golpe_final.text = "¡GOLPE FINAL!"
	alerta_golpe_final.align = Label.ALIGN_CENTER
	alerta_golpe_final.rect_position = Vector2(LANE_X[1] - 110, RACCOON_Y - 102)
	alerta_golpe_final.rect_size = Vector2(220, 28)
	alerta_golpe_final.add_font_override("font", _crear_fuente(15))
	alerta_golpe_final.add_color_override("font_color", Color(1.0, 0.92, 0.32))
	alerta_golpe_final.visible = false
	capa_overlays.add_child(alerta_golpe_final)

	panel_inicio = PanelContainer.new()
	panel_inicio.rect_position = Vector2(182, 168)
	panel_inicio.rect_min_size = Vector2(660, 0)
	panel_inicio.add_stylebox_override(
		"panel",
		_crear_estilo_panel(Color(0.06, 0.09, 0.14, 0.92), Color(1.0, 0.84, 0.34, 0.95), 22, 18)
	)
	capa_overlays.add_child(panel_inicio)

	var vbox_inicio = VBoxContainer.new()
	vbox_inicio.add_constant_override("separation", 14)
	panel_inicio.add_child(vbox_inicio)

	var titulo_inicio = Label.new()
	titulo_inicio.text = "¡DESPEJA EL MANANTIAL!"
	titulo_inicio.align = Label.ALIGN_CENTER
	titulo_inicio.add_font_override("font", _crear_fuente(15))
	titulo_inicio.add_color_override("font_color", Color(1.0, 0.90, 0.42))
	vbox_inicio.add_child(titulo_inicio)

	var texto_reglas = Label.new()
	texto_reglas.text = "El mapache bloquea el lago lanzando piedras y ramas.\nMuévete entre los 3 carriles con ← / → (o A / D)\npara esquivar y presiona ESPACIO para responder\ncon tus ramas hasta ahuyentarlo."
	texto_reglas.align = Label.ALIGN_CENTER
	texto_reglas.autowrap = true
	texto_reglas.add_font_override("font", _crear_fuente(10))
	texto_reglas.add_color_override("font_color", Color(0.94, 0.96, 1.0))
	vbox_inicio.add_child(texto_reglas)

	etiqueta_iniciar = Label.new()
	etiqueta_iniciar.text = "[ Presiona cualquier tecla o clic para empezar ]"
	etiqueta_iniciar.align = Label.ALIGN_CENTER
	etiqueta_iniciar.add_font_override("font", _crear_fuente(11))
	etiqueta_iniciar.add_color_override("font_color", Color(0.55, 0.95, 0.68))
	vbox_inicio.add_child(etiqueta_iniciar)

func _iniciar_juego():
	estado = "ataque"
	tiempo_rama = 0.25
	if panel_inicio:
		panel_inicio.visible = false
	mapache.get_node("Mapache/AnimationPlayer").play("mapache_abajo")
	sonidos.reproducir_entrega_ok()
	_actualizar_interfaz()

func _process(delta):
	if estado == "esperando":
		if etiqueta_iniciar:
			etiqueta_iniciar.modulate.a = 0.55 + 0.45 * abs(sin(OS.get_ticks_msec() * 0.005))
		return

	if estado == "golpe_final":
		if alerta_golpe_final:
			alerta_golpe_final.visible = true
			alerta_golpe_final.rect_position = Vector2(
				LANE_X[1] - 110,
				RACCOON_Y - 104 + sin(OS.get_ticks_msec() * 0.015) * 6.0
			)
		return

	if estado == "lanzamiento_final":
		_actualizar_rama_final(delta)
		return

	if estado == "volando":
		_actualizar_vuelo_mapache(delta)
		return

	if estado == "perdido" or estado == "completado":
		return

	tiempo_rama = max(0.0, tiempo_rama - delta)
	if tiempo_mapache_golpeado > 0.0:
		tiempo_mapache_golpeado -= delta
		if tiempo_mapache_golpeado <= 0.0 and estado == "ataque":
			_restaurar_mapache_atacando()
	if estado == "ataque":
		tiempo_cambio_mapache -= delta
		if tiempo_cambio_mapache <= 0.0:
			var nuevo_carril = aleatorio.randi_range(0, 2)
			if nuevo_carril == carril_mapache:
				nuevo_carril = (carril_mapache + aleatorio.randi_range(1, 2)) % 3
			carril_mapache = nuevo_carril
			var tween = create_tween()
			tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tween.tween_property(mapache, "position:x", LANE_X[carril_mapache], 0.35)
			tiempo_cambio_mapache = aleatorio.randf_range(0.75, 1.45)
	if estado == "ataque":
		tiempo += delta
		tiempo_spawn -= delta
		if tiempo_spawn <= 0.0:
			_crear_proyectil()
			tiempo_spawn = aleatorio.randf_range(0.65, 1.15)
	if estado == "ataque" and Input.is_key_pressed(KEY_SPACE) and tiempo_rama <= 0.0:
		_lanzar_rama()
	_actualizar_proyectiles(delta)

func _unhandled_input(event):
	if estado == "esperando":
		var iniciar = false
		if event is InputEventKey and event.pressed and not event.echo:
			iniciar = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
			iniciar = true
		if iniciar:
			get_tree().set_input_as_handled()
			_iniciar_juego()
		return

	if estado == "golpe_final":
		var golpe = false
		if event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_SPACE:
			golpe = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
			golpe = true
		if golpe:
			get_tree().set_input_as_handled()
			_lanzar_golpe_final()
		return

	if estado == "perdido" and event is InputEventKey and event.pressed and event.scancode == KEY_R:
		get_tree().reload_current_scene()
		return
	if estado != "ataque":
		return
	if event.is_action_pressed("ui_left") or (event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_A):
		_mover_carril(-1)
	elif event.is_action_pressed("ui_right") or (event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_D):
		_mover_carril(1)

func _mover_carril(direccion):
	carril_actual = clamp(carril_actual + direccion, 0, LANE_X.size() - 1)
	jugador.position.x = LANE_X[carril_actual]

func _crear_proyectil():
	var proyectil = Node2D.new()
	proyectil.position = Vector2(LANE_X[carril_mapache], RACCOON_Y + 55)
	proyectil.rotation = aleatorio.randf_range(0.0, TAU)
	proyectil.set_meta("velocidad", aleatorio.randf_range(170.0, 240.0))
	proyectil.set_meta("direccion", 1)
	proyectil.set_meta("tipo", aleatorio.randi_range(0, 1))
	var sentido_rotacion = -1.0 if aleatorio.randi() % 2 == 0 else 1.0
	proyectil.set_meta(
		"velocidad_rotacion",
		aleatorio.randf_range(VELOCIDAD_ROTACION_MIN, VELOCIDAD_ROTACION_MAX) * sentido_rotacion
	)
	var sprite = Sprite.new()
	sprite.texture = PIEDRA_TEXTURE if proyectil.get_meta("tipo") == 0 else RAMA_TEXTURE
	sprite.scale = Vector2(1.8, 1.8)
	proyectil.add_child(sprite)
	add_child(proyectil)
	proyectiles.append(proyectil)

func _actualizar_proyectiles(delta):
	for proyectil in proyectiles.duplicate():
		if not is_instance_valid(proyectil):
			proyectiles.erase(proyectil)
			continue
		proyectil.position.y += float(proyectil.get_meta("velocidad")) * delta * float(proyectil.get_meta("direccion"))
		proyectil.rotation += float(proyectil.get_meta("velocidad_rotacion")) * delta
		if proyectil.get_meta("direccion") > 0 and estado == "ataque" and proyectil.position.y >= PLAYER_Y - 28:
			if abs(proyectil.position.x - jugador.position.x) < 38:
				_recibir_impacto(proyectil)
			else:
				proyectil.queue_free()
				proyectiles.erase(proyectil)
		elif proyectil.get_meta("direccion") < 0 and estado == "ataque" and proyectil.position.y <= RACCOON_Y + 45:
			if abs(proyectil.position.x - mapache.position.x) < 42:
				_recibir_golpe_mapache(proyectil)
			else:
				proyectil.queue_free()
				proyectiles.erase(proyectil)
		elif proyectil.position.y > 650 or proyectil.position.y < -60:
			proyectil.queue_free()
			proyectiles.erase(proyectil)

func _recibir_impacto(proyectil):
	proyectil.queue_free()
	proyectiles.erase(proyectil)
	vidas = max(0, vidas - 1)
	_actualizar_interfaz()
	if vidas <= 0:
		estado = "perdido"
		sonidos.reproducir_derrota()
		etiqueta_estado.text = "Atl se quedó sin vidas..."
		etiqueta_estado.add_color_override("font_color", Color(1.0, 0.55, 0.55))
		_mostrar_pantalla_perdiste()
	else:
		sonidos.reproducir_error()

func _lanzar_rama():
	tiempo_rama = 0.45
	sonidos.reproducir_golpe()
	var rama = Node2D.new()
	rama.position = Vector2(jugador.position.x, PLAYER_Y - 42)
	rama.set_meta("velocidad", 260.0)
	rama.set_meta("direccion", -1)
	rama.set_meta("velocidad_rotacion", VELOCIDAD_ROTACION_RAMA_ATL)
	var sprite = Sprite.new()
	sprite.texture = RAMA_TEXTURE
	sprite.scale = Vector2(1.8, 1.8)
	rama.add_child(sprite)
	add_child(rama)
	proyectiles.append(rama)

func _recibir_golpe_mapache(proyectil):
	proyectil.queue_free()
	proyectiles.erase(proyectil)
	golpes_mapache = min(GOLPES_NECESARIOS, golpes_mapache + 1)
	sonidos.reproducir_acierto()
	sprite_mapache_normal.visible = false
	sprite_mapache_golpeado.visible = true
	tiempo_mapache_golpeado = 0.35
	_actualizar_barra_mapache(true)
	if golpes_mapache >= GOLPES_NECESARIOS:
		_iniciar_golpe_final()
	else:
		etiqueta_estado.text = "¡Buen tiro!"
		etiqueta_estado.add_color_override("font_color", Color(1.0, 0.92, 0.55))

func _restaurar_mapache_atacando():
	if estado != "ataque":
		return
	sprite_mapache_golpeado.visible = false
	sprite_mapache_normal.visible = true
	etiqueta_estado.text = "¡Esquiva y lanza ramas!"
	etiqueta_estado.add_color_override("font_color", Color(1, 1, 1))

func _limpiar_proyectiles():
	for p in proyectiles:
		if is_instance_valid(p):
			p.queue_free()
	proyectiles.clear()

func _iniciar_golpe_final():
	estado = "golpe_final"
	_limpiar_proyectiles()
	sprite_mapache_normal.visible = false
	sprite_mapache_golpeado.visible = true
	mapache.get_node("Mapache/AnimationPlayer").stop()

	# Alinea a Atl y al mapache en el carril central para el golpe final (según el PDF)
	carril_actual = 1
	carril_mapache = 1
	var tween_pos = create_tween()
	tween_pos.set_parallel(true)
	tween_pos.tween_property(jugador, "position:x", LANE_X[1], 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween_pos.tween_property(mapache, "position:x", LANE_X[1], 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	etiqueta_estado.text = "¡Último golpe! Espacio o Clic"
	etiqueta_estado.add_color_override("font_color", Color(1.0, 0.92, 0.35))
	etiqueta_controles.text = "Espacio o Clic:\n¡Lanzar al mapache!"

func _lanzar_golpe_final():
	estado = "lanzamiento_final"
	if alerta_golpe_final:
		alerta_golpe_final.visible = false
	sonidos.reproducir_golpe()

	rama_final = Node2D.new()
	rama_final.position = Vector2(LANE_X[1], PLAYER_Y - 42)
	var sprite = Sprite.new()
	sprite.texture = RAMA_TEXTURE
	sprite.scale = Vector2(2.3, 2.3)
	rama_final.add_child(sprite)
	add_child(rama_final)

func _actualizar_rama_final(delta):
	if not is_instance_valid(rama_final):
		_ejecutar_vuelo_mapache()
		return
	rama_final.position.y -= 520.0 * delta
	rama_final.rotation -= 22.0 * delta
	if rama_final.position.y <= RACCOON_Y + 36:
		rama_final.queue_free()
		rama_final = null
		_ejecutar_vuelo_mapache()

func _ejecutar_vuelo_mapache():
	estado = "volando"
	sonidos.reproducir_golpe()
	sonidos.reproducir_victoria()
	velocidad_vuelo_mapache = Vector2(360.0, -620.0)
	etiqueta_estado.text = "¡El mapache salió volando! ¡Lago libre!"
	etiqueta_estado.add_color_override("font_color", Color(1.0, 0.92, 0.45))
	etiqueta_controles.text = "¡Manantial despejado!\nRegresando al pueblo..."
	variables.minijuego_2_ganado = true

	yield(get_tree().create_timer(2.5), "timeout")
	if is_inside_tree():
		estado = "completado"
		get_tree().change_scene("res://pueblo.tscn")

func _actualizar_vuelo_mapache(delta):
	mapache.position += velocidad_vuelo_mapache * delta
	mapache.rotation += 14.0 * delta
	mapache.scale = mapache.scale.linear_interpolate(Vector2(0.05, 0.05), delta * 1.4)

func _actualizar_interfaz():
	etiqueta_vidas_valor.text = "%d/%d" % [vidas, MAX_VIDAS]
	if contenedor_vidas:
		for hijo in contenedor_vidas.get_children():
			hijo.queue_free()
		for i in range(MAX_VIDAS):
			var corazon = TextureRect.new()
			corazon.texture = VIDA_TEXTURE if i < vidas else VIDA_PERDIDA_TEXTURE
			corazon.rect_min_size = Vector2(28, 28)
			corazon.expand = true
			corazon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			contenedor_vidas.add_child(corazon)
	if estado == "esperando":
		etiqueta_estado.text = "¡Prepárate para esquivar!"
		etiqueta_estado.add_color_override("font_color", Color(1.0, 0.92, 0.55))
	elif estado == "ataque":
		etiqueta_estado.text = "¡Esquiva y lanza ramas!"
		etiqueta_estado.add_color_override("font_color", Color(1, 1, 1))

func _actualizar_barra_mapache(animar):
	var vida_restante = max(0, GOLPES_NECESARIOS - golpes_mapache)
	etiqueta_vida_mapache.text = "%d/%d" % [vida_restante, GOLPES_NECESARIOS]

	var porcentaje = float(vida_restante) / float(GOLPES_NECESARIOS)
	if porcentaje > 0.6:
		estilo_barra_mapache.bg_color = Color(0.30, 0.78, 0.38)
	elif porcentaje > 0.3:
		estilo_barra_mapache.bg_color = Color(0.96, 0.68, 0.18)
	else:
		estilo_barra_mapache.bg_color = Color(0.92, 0.22, 0.20)

	if animar:
		if tween_barra_mapache and tween_barra_mapache.is_valid():
			tween_barra_mapache.kill()
		tween_barra_mapache = create_tween()
		tween_barra_mapache.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween_barra_mapache.tween_property(barra_vida_mapache, "value", float(vida_restante), 0.18)
	else:
		barra_vida_mapache.value = float(vida_restante)

func _mostrar_pantalla_perdiste():
	if pantalla_perdiste:
		return
	pantalla_perdiste = PERDISTE_SCENE.instance()
	add_child(pantalla_perdiste)
	var boton = pantalla_perdiste.get_node_or_null("ColorRect/VBoxContainer/btn_retry")
	if boton:
		boton.connect("pressed", self, "_reintentar_desde_pantalla")

func _reintentar_desde_pantalla():
	get_tree().reload_current_scene()

func _draw():
	for x in LANE_X:
		draw_line(Vector2(x, 145), Vector2(x, 565), Color(1, 1, 1, 0.18), 2.0)
