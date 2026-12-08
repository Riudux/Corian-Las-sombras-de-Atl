extends Node2D

# Si asignas una textura en el Inspector, reemplaza el fondo ilustrado del manantial.
export(Texture) var textura_fondo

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
var anim_atl
var tiempo_anim_lateral = 0.0
var mapache
var carril_actual = 1
var vidas = MAX_VIDAS
var tiempo = 0.0
var tiempo_visual = 0.0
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
	jugador.set_physics_process(false)
	jugador.set_process_unhandled_input(false)
	jugador.position = Vector2(LANE_X[carril_actual], PLAYER_Y)
	jugador.scale = Vector2(0.5, 0.5)
	anim_atl = jugador.get_node_or_null("Sprite/AnimationPlayer")
	_posar_atl_arriba()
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

	var fondo_viejo = get_node_or_null("FondoMinijuego2")
	if fondo_viejo:
		fondo_viejo.visible = false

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
	etiqueta_controles.text = "← / → o Clic: Carril\nEspacio o Clic: Rama"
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
	texto_reglas.text = "El mapache bloquea el lago lanzando piedras y ramas.\nMuévete entre los 3 carriles del puente con ← / →, A / D\no haciendo CLIC en un carril para moverte y lanzar ramas\n(también puedes lanzar con ESPACIO) hasta ahuyentarlo."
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
	tiempo_visual += delta
	update()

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
	if tiempo_anim_lateral > 0.0:
		tiempo_anim_lateral = max(0.0, tiempo_anim_lateral - delta)
		if tiempo_anim_lateral == 0.0:
			_posar_atl_arriba()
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
	if estado == "ataque" and (Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(BUTTON_LEFT)) and tiempo_rama <= 0.0:
		if Input.is_mouse_button_pressed(BUTTON_LEFT):
			_seleccionar_carril_por_x(get_global_mouse_position().x)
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
	elif event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		_seleccionar_carril_por_x(get_global_mouse_position().x)
		if tiempo_rama <= 0.0:
			_lanzar_rama()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(BUTTON_LEFT):
		_seleccionar_carril_por_x(get_global_mouse_position().x)

func _posar_atl_arriba():
	if anim_atl and anim_atl.has_animation("arriba"):
		anim_atl.play("arriba")
		anim_atl.seek(0.0, true)
		anim_atl.stop(false)

func _animar_paso_lateral(delta_carril):
	if not anim_atl or delta_carril == 0:
		return
	var anim_nombre = "derecha" if delta_carril > 0 else "izquierda"
	if anim_atl.has_animation(anim_nombre):
		anim_atl.play(anim_nombre)
		tiempo_anim_lateral = 0.14

func _mover_carril(direccion):
	var anterior = carril_actual
	carril_actual = clamp(carril_actual + direccion, 0, LANE_X.size() - 1)
	jugador.position.x = LANE_X[carril_actual]
	_animar_paso_lateral(carril_actual - anterior)

func _seleccionar_carril_por_x(pos_x):
	var anterior = carril_actual
	var mejor_carril = 0
	var menor_dist = abs(pos_x - LANE_X[0])
	for i in range(1, LANE_X.size()):
		var dist = abs(pos_x - LANE_X[i])
		if dist < menor_dist:
			menor_dist = dist
			mejor_carril = i
	carril_actual = mejor_carril
	jugador.position.x = LANE_X[carril_actual]
	_animar_paso_lateral(carril_actual - anterior)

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
	tiempo_anim_lateral = 0.0
	_posar_atl_arriba()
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
	etiqueta_controles.text = "¡Manantial despejado!\nRegresando con Tepache..."
	variables.minijuego_2_ganado = true
	variables.fragmentos_obtenidos = max(2, variables.fragmentos_obtenidos)
	variables.posicion_entrada = "minijuego_2"

	yield(get_tree().create_timer(2.5), "timeout")
	if is_inside_tree():
		estado = "completado"
		get_tree().change_scene("res://templo_en_ruinas_soleado.tscn")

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
	if textura_fondo:
		draw_texture_rect(textura_fondo, Rect2(0, 0, 1024, 600), false)
		for x in LANE_X:
			draw_line(Vector2(x, 165), Vector2(x, 565), Color(1, 1, 1, 0.22), 2.0)
		return

	# 1. Pradera base de Corian
	draw_rect(Rect2(0, 0, 1024, 600), Color(0.35, 0.65, 0.32))
	# Franjas sutiles de pasto más claro
	draw_rect(Rect2(0, 210, 325, 390), Color(0.38, 0.68, 0.34))
	draw_rect(Rect2(700, 210, 324, 390), Color(0.38, 0.68, 0.34))

	# 2. Orilla de arena y manantial / lago en la parte superior (detrás del mapache)
	draw_rect(Rect2(0, 0, 1024, 178), Color(0.74, 0.62, 0.44)) # Orilla arenosa
	draw_rect(Rect2(0, 0, 1024, 152), Color(0.42, 0.83, 0.90)) # Agua somera
	draw_rect(Rect2(0, 0, 1024, 134), Color(0.22, 0.68, 0.82)) # Agua profunda del manantial

	# Pequeña cascada / nacimiento de agua al centro superior
	draw_polygon(
		PoolVector2Array([Vector2(438, 0), Vector2(586, 0), Vector2(610, 42), Vector2(414, 42)]),
		PoolColorArray([Color(0.46, 0.48, 0.50)])
	)
	draw_rect(Rect2(474, 0, 76, 52), Color(0.62, 0.92, 0.98))
	draw_rect(Rect2(488, 0, 16, 48), Color(0.86, 0.98, 1.0))
	draw_rect(Rect2(520, 0, 14, 46), Color(0.86, 0.98, 1.0))
	# Espuma animada en la base de la cascada
	var pulso_espuma = sin(tiempo_visual * 4.5) * 4.0
	draw_circle(Vector2(484, 52), 14.0 + pulso_espuma * 0.4, Color(0.88, 0.98, 1.0, 0.85))
	draw_circle(Vector2(512, 56), 17.0 - pulso_espuma * 0.3, Color(0.92, 0.99, 1.0, 0.9))
	draw_circle(Vector2(540, 52), 14.0 + pulso_espuma * 0.4, Color(0.88, 0.98, 1.0, 0.85))

	# Ondas suaves del agua
	for i in range(6):
		var ox = 75.0 + i * 165.0 + sin(tiempo_visual * 1.8 + i) * 14.0
		var oy = 84.0 + (i % 2) * 28.0
		draw_rect(Rect2(ox, oy, 56, 4), Color(0.68, 0.94, 0.99, 0.65))

	# Piedritas en la orilla del manantial
	var piedras_orilla = [
		Vector2(288, 162), Vector2(316, 170), Vector2(708, 166),
		Vector2(742, 158), Vector2(180, 168), Vector2(856, 168)
	]
	for p in piedras_orilla:
		draw_circle(p, 11.0, Color(0.56, 0.54, 0.50))
		draw_circle(p + Vector2(-2, -2), 7.0, Color(0.68, 0.66, 0.61))

	# 3. Puente de madera oscura con los 3 carriles bien definidos (X = 406, 512, 618)
	# Sombra del puente a los costados
	draw_rect(Rect2(326, 168, 372, 432), Color(0.14, 0.08, 0.04, 0.45))
	# Vigas/barandales exteriores de madera oscura
	draw_rect(Rect2(332, 166, 360, 434), Color(0.24, 0.13, 0.06))
	# Tablero base del puente (marrón madera oscuro)
	draw_rect(Rect2(346, 170, 332, 430), Color(0.34, 0.19, 0.09))

	# 3 carriles de tablones ligeramente más cálidos para buena lectura
	for x in LANE_X:
		draw_rect(Rect2(x - 40, 174, 80, 426), Color(0.41, 0.24, 0.12))

	# Uniones verticales entre carriles
	draw_line(Vector2(459, 170), Vector2(459, 600), Color(0.23, 0.13, 0.06), 3.0)
	draw_line(Vector2(565, 170), Vector2(565, 600), Color(0.23, 0.13, 0.06), 3.0)

	# Tablones horizontales de madera a lo largo del puente
	var y_tabla = 186.0
	while y_tabla < 600.0:
		draw_line(Vector2(346, y_tabla), Vector2(678, y_tabla), Color(0.24, 0.13, 0.06, 0.85), 2.0)
		draw_line(Vector2(346, y_tabla + 2.0), Vector2(678, y_tabla + 2.0), Color(0.50, 0.31, 0.17, 0.25), 1.0)
		y_tabla += 26.0

	# Guías sutiles al centro de cada carril
	for x in LANE_X:
		draw_line(Vector2(x, 186), Vector2(x, 584), Color(0.95, 0.85, 0.68, 0.18), 2.0)

	# Postes y remaches de los barandales laterales del puente
	var y_poste = 182.0
	while y_poste < 595.0:
		draw_rect(Rect2(330, y_poste, 18, 14), Color(0.32, 0.18, 0.09))
		draw_rect(Rect2(333, y_poste + 2, 12, 6), Color(0.46, 0.28, 0.14))
		draw_rect(Rect2(676, y_poste, 18, 14), Color(0.32, 0.18, 0.09))
		draw_rect(Rect2(679, y_poste + 2, 12, 6), Color(0.46, 0.28, 0.14))
		y_poste += 76.0

	# 4. Letrerito rústico del mapache junto al lago (referencia del PDF: 3 frutas -> agua)
	var sx = 698.0
	var sy = 152.0
	draw_rect(Rect2(sx + 26, sy + 28, 8, 32), Color(0.42, 0.25, 0.13))
	draw_rect(Rect2(sx, sy, 62, 32), Color(0.58, 0.38, 0.20))
	draw_rect(Rect2(sx + 3, sy + 3, 56, 26), Color(0.86, 0.74, 0.54))
	# Frutitas y gota dibujadas en el letrero
	draw_circle(Vector2(sx + 13, sy + 16), 4.0, Color(0.90, 0.24, 0.20))
	draw_circle(Vector2(sx + 23, sy + 16), 4.0, Color(0.90, 0.24, 0.20))
	draw_line(Vector2(sx + 31, sy + 16), Vector2(sx + 41, sy + 16), Color(0.32, 0.20, 0.10), 2.0)
	draw_circle(Vector2(sx + 50, sy + 16), 5.0, Color(0.22, 0.70, 0.88))

	# 5. Decoración lateral estilo Corian (casitas de adobe, pinos de Durango y flores)
	_dibujar_casa_adobe(Vector2(38, 255))
	_dibujar_casa_adobe(Vector2(852, 265))

	var pinos = [
		Vector2(240, 265), Vector2(96, 430), Vector2(265, 485),
		Vector2(768, 275), Vector2(935, 440), Vector2(760, 495)
	]
	for pos_p in pinos:
		_dibujar_pino(pos_p)

	# Flores silvestres a los costados
	var flores = [
		[Vector2(175, 360), Color(1.0, 0.86, 0.25)],
		[Vector2(290, 385), Color(0.96, 0.42, 0.42)],
		[Vector2(150, 490), Color(1.0, 0.98, 0.90)],
		[Vector2(825, 380), Color(1.0, 0.86, 0.25)],
		[Vector2(730, 415), Color(0.96, 0.42, 0.42)],
		[Vector2(880, 520), Color(1.0, 0.98, 0.90)]
	]
	for f in flores:
		var fp = f[0]
		draw_circle(fp, 5.0, f[1])
		draw_circle(fp, 2.0, Color(0.98, 0.64, 0.14))


func _dibujar_pino(base):
	draw_rect(Rect2(base.x - 7, base.y - 24, 14, 30), Color(0.45, 0.28, 0.16))
	draw_polygon(
		PoolVector2Array([Vector2(base.x, base.y - 96), Vector2(base.x - 32, base.y - 18), Vector2(base.x + 32, base.y - 18)]),
		PoolColorArray([Color(0.18, 0.46, 0.24)])
	)
	draw_polygon(
		PoolVector2Array([Vector2(base.x, base.y - 112), Vector2(base.x - 24, base.y - 48), Vector2(base.x + 24, base.y - 48)]),
		PoolColorArray([Color(0.22, 0.54, 0.28)])
	)


func _dibujar_casa_adobe(pos):
	draw_rect(Rect2(pos.x, pos.y, 126, 82), Color(0.84, 0.69, 0.52))
	draw_rect(Rect2(pos.x + 48, pos.y + 38, 28, 44), Color(0.42, 0.25, 0.14)) # Puerta
	draw_rect(Rect2(pos.x + 14, pos.y + 22, 22, 20), Color(0.28, 0.42, 0.52)) # Ventana
	draw_polygon(
		PoolVector2Array([Vector2(pos.x - 12, pos.y + 4), Vector2(pos.x + 63, pos.y - 42), Vector2(pos.x + 138, pos.y + 4)]),
		PoolColorArray([Color(0.76, 0.58, 0.26)])
	)
