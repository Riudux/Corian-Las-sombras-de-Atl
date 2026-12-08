extends Node2D

const ESCENA_INTERIOR_TEMPLO = "res://interior_templo_final.tscn"
const ESCENA_MINIJUEGO_2 = "res://minijuego_2.tscn"
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const MAPACHE_SCENE = preload("res://mapache.tscn")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")
const DIALOGO_LLEGADA = preload("res://dialogues/llegada_templo_soleado.tres")
const DIALOGO_TEPACHE_INTRO = preload("res://dialogues/tepache_intro.tres")
const DIALOGO_TEPACHE_REPETIR = preload("res://dialogues/tepache_repetir.tres")
const DIALOGO_TEPACHE_M2 = preload("res://dialogues/tepache_minijuego2.tres")
const DIALOGO_TEPACHE_VICTORIA = preload("res://dialogues/tepache_victoria.tres")

var puede_cambiar = false
var cambiando_escena = false
var hablando_con_tepache = false
var iniciar_minijuego_2 = false
var jugador = null
var entrada_templo = null
var entrada_pueblo = null
var venado = null
var zona_tepache = null
var mapache_lago = null
var cartel_lago = null
var pos_venado = Vector2(532, 325)
var indicador = null

func _ready():
	jugador = find_node("player_atl", true, false)
	entrada_templo = find_node("EntradaTemplo", true, false)
	entrada_pueblo = find_node("entrada_pueblo", true, false)
	venado = find_node("venado", true, false)

	if jugador:
		if variables.posicion_entrada == "pueblo":
			jugador.position = Vector2(125, 405)
			variables.posicion_entrada = ""
		elif variables.posicion_entrada == "minijuego_2":
			jugador.position = Vector2(620, 385)
			variables.posicion_entrada = ""

	if entrada_templo and entrada_templo is Area2D:
		entrada_templo.monitoring = true
		if not entrada_templo.is_connected("body_entered", self, "_on_entrada_templo_body_entered"):
			entrada_templo.connect("body_entered", self, "_on_entrada_templo_body_entered")

	if entrada_pueblo and entrada_pueblo is Area2D:
		entrada_pueblo.monitoring = true
		if not entrada_pueblo.is_connected("body_entered", self, "_on_entrada_pueblo_body_entered"):
			entrada_pueblo.connect("body_entered", self, "_on_entrada_pueblo_body_entered")

	_configurar_zona_tepache()

	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("lago_soleado")
	add_child(ambiente)

	if _debe_mostrar_bloqueo_lago():
		_crear_bloqueo_lago()

	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)

	if not variables.dialogo_templo_soleado_visto:
		yield(get_tree(), "idle_frame")
		if jugador and "puedo_moverme" in jugador:
			jugador.puedo_moverme = false
		DialogueManager.show_example_dialogue_balloon("start", DIALOGO_LLEGADA)
		yield(DialogueManager, "dialogue_finished")
		variables.dialogo_templo_soleado_visto = true
		if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
			jugador.puedo_moverme = true
		yield(get_tree().create_timer(0.25), "timeout")
	elif variables.minijuego_2_ganado and not variables.dialogo_tepache_victoria_visto:
		yield(get_tree(), "idle_frame")
		yield(_mostrar_victoria_tepache(), "completed")
		yield(get_tree().create_timer(0.25), "timeout")
	elif _debe_mostrar_bloqueo_lago() and not variables.dialogo_tepache_lago_visto:
		yield(get_tree().create_timer(0.35), "timeout")
		yield(_hablar_sobre_lago(), "completed")
		if cambiando_escena:
			return
	else:
		# Espera 0.5s al cargar para evitar que Atl rebote al pueblo al regresar
		yield(get_tree().create_timer(0.5), "timeout")

	puede_cambiar = true
	_actualizar_indicador()


func _debe_mostrar_bloqueo_lago() -> bool:
	return variables.fragmentos_colocados >= 1 and not variables.minijuego_2_ganado


func _crear_bloqueo_lago():
	# 1. Mapache bloqueando el acceso al lago
	mapache_lago = MAPACHE_SCENE.instance()
	mapache_lago.name = "MapacheLago"
	mapache_lago.position = Vector2(468, 358)
	mapache_lago.scale = Vector2(0.36, 0.36)
	var sprite_m = mapache_lago.get_node_or_null("Mapache")
	if sprite_m:
		sprite_m.position = Vector2.ZERO
		sprite_m.frame = 0
		var anim_m = sprite_m.get_node_or_null("AnimationPlayer")
		if anim_m:
			anim_m.stop()
	var col_m = mapache_lago.get_node_or_null("CollisionShape2D")
	if col_m:
		col_m.position = Vector2.ZERO
	add_child(mapache_lago)

	# 2. Cartel de madera: "2 frutas = agua"
	cartel_lago = Node2D.new()
	cartel_lago.name = "CartelLago"
	cartel_lago.position = Vector2(548, 355)
	cartel_lago.z_index = 15
	add_child(cartel_lago)

	var poste = ColorRect.new()
	poste.rect_position = Vector2(-4, -2)
	poste.rect_size = Vector2(8, 28)
	poste.color = Color(0.36, 0.22, 0.10, 1.0)
	poste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartel_lago.add_child(poste)

	var tabla = PanelContainer.new()
	tabla.rect_position = Vector2(-62, -32)
	tabla.rect_min_size = Vector2(124, 30)
	tabla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = Color(0.55, 0.36, 0.19, 0.98)
	estilo.border_color = Color(0.28, 0.16, 0.07, 1.0)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(4)
	estilo.content_margin_left = 8
	estilo.content_margin_right = 8
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	tabla.add_stylebox_override("panel", estilo)
	cartel_lago.add_child(tabla)

	var texto = Label.new()
	texto.text = "2 frutas = agua"
	texto.align = Label.ALIGN_CENTER
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.add_color_override("font_color", Color(1.0, 0.96, 0.85))
	tabla.add_child(texto)

	# 3. Área interactiva sobre el mapache y el cartel para iniciar el minijuego 2
	var zona_lago = Area2D.new()
	zona_lago.name = "ZonaMapacheLago"
	zona_lago.position = Vector2(500, 356)
	zona_lago.collision_layer = 4
	zona_lago.collision_mask = 2
	zona_lago.input_pickable = true
	var col = CollisionShape2D.new()
	var forma = CircleShape2D.new()
	forma.radius = 70.0
	col.shape = forma
	zona_lago.add_child(col)
	add_child(zona_lago)
	zona_lago.connect("input_event", self, "_on_mapache_lago_input_event")


func _on_mapache_lago_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		_hablar_sobre_lago()


func _configurar_zona_tepache():
	if not venado:
		return
	var sprite_venado = venado.get_node_or_null("Venado")
	if sprite_venado:
		pos_venado = sprite_venado.global_position
	else:
		pos_venado = venado.global_position

	var zona = Area2D.new()
	zona.name = "ZonaTepache"
	zona.global_position = pos_venado
	zona.collision_layer = 4
	zona.collision_mask = 2
	zona.input_pickable = true

	var col = CollisionShape2D.new()
	var forma = CircleShape2D.new()
	forma.radius = 65.0
	col.shape = forma
	zona.add_child(col)
	add_child(zona)

	zona.connect("input_event", self, "_on_tepache_input_event")
	zona.connect("body_entered", self, "_on_tepache_body_entered")
	zona_tepache = zona


func _actualizar_indicador():
	if not indicador:
		return
	if not variables.hablo_con_tepache:
		indicador.senalar(pos_venado + Vector2(115, -20), "Venado")
	elif variables.fragmentos_obtenidos > variables.fragmentos_colocados:
		indicador.senalar(Vector2(930, 340), "Templo")
	elif _debe_mostrar_bloqueo_lago():
		indicador.senalar(Vector2(583, 330), "Mapache")
	elif variables.fragmentos_colocados < 3:
		indicador.senalar(Vector2(135, 395), "Pueblo")
	else:
		indicador.senalar(Vector2(930, 340), "Templo")


func _on_tepache_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		if _debe_mostrar_bloqueo_lago():
			_hablar_sobre_lago()
		else:
			_hablar_con_tepache()


func _on_tepache_body_entered(body):
	if body.name == "player_atl" or body == jugador:
		if not variables.hablo_con_tepache:
			_hablar_con_tepache()


func _hablar_sobre_lago():
	if hablando_con_tepache or cambiando_escena or DialogueManager.is_dialogue_running:
		return
	hablando_con_tepache = true
	iniciar_minijuego_2 = false

	if indicador:
		indicador.ocultar()
	if venado and venado.has_method("iniciar_conversacion"):
		venado.iniciar_conversacion()
	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_TEPACHE_M2)
	yield(DialogueManager, "dialogue_finished")

	variables.dialogo_tepache_lago_visto = true

	if iniciar_minijuego_2:
		cambiando_escena = true
		get_tree().change_scene(ESCENA_MINIJUEGO_2)
		return

	if venado and is_instance_valid(venado) and venado.has_method("terminar_conversacion"):
		venado.terminar_conversacion()
	if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
		jugador.puedo_moverme = true

	hablando_con_tepache = false
	_actualizar_indicador()


func _mostrar_victoria_tepache():
	hablando_con_tepache = true

	if indicador:
		indicador.ocultar()
	if venado and venado.has_method("iniciar_conversacion"):
		venado.iniciar_conversacion()
	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_TEPACHE_VICTORIA)
	yield(DialogueManager, "dialogue_finished")

	variables.dialogo_tepache_victoria_visto = true
	variables.fragmentos_obtenidos = max(2, variables.fragmentos_obtenidos)

	if venado and is_instance_valid(venado) and venado.has_method("terminar_conversacion"):
		venado.terminar_conversacion()
	if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
		jugador.puedo_moverme = true

	hablando_con_tepache = false


func _hablar_con_tepache():
	if hablando_con_tepache or cambiando_escena or DialogueManager.is_dialogue_running:
		return
	hablando_con_tepache = true

	if indicador:
		indicador.ocultar()

	if venado and venado.has_method("iniciar_conversacion"):
		venado.iniciar_conversacion()

	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	var dialogo = DIALOGO_TEPACHE_REPETIR if variables.hablo_con_tepache else DIALOGO_TEPACHE_INTRO
	DialogueManager.show_example_dialogue_balloon("start", dialogo)
	yield(DialogueManager, "dialogue_finished")

	variables.hablo_con_tepache = true

	if venado and is_instance_valid(venado) and venado.has_method("terminar_conversacion"):
		venado.terminar_conversacion()
	if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
		jugador.puedo_moverme = true

	hablando_con_tepache = false
	_actualizar_indicador()


func _process(_delta):
	if venado and is_instance_valid(venado):
		if venado.has_method("obtener_posicion_visual"):
			pos_venado = venado.obtener_posicion_visual()
		if zona_tepache and is_instance_valid(zona_tepache):
			zona_tepache.global_position = pos_venado

	if not puede_cambiar or cambiando_escena or hablando_con_tepache or DialogueManager.is_dialogue_running:
		return
	# Respaldo por distancia/solapamiento usando la posición real de cada Area2D
	if jugador:
		var pos_pies = jugador.global_position + Vector2(0, 28)
		if entrada_pueblo:
			if entrada_pueblo.overlaps_body(jugador) or (pos_pies.x <= 60.0 and pos_pies.y >= 320.0 and pos_pies.y <= 480.0):
				_ir_a_pueblo()
				return
		if entrada_templo:
			var col_entrada = entrada_templo.get_node_or_null("colision_templo_soleado")
			var pos_entrada = col_entrada.global_position if col_entrada else entrada_templo.global_position
			if entrada_templo.overlaps_body(jugador) or pos_pies.distance_to(pos_entrada) < 48.0:
				print("ENTRADA TEMPLO: CONTACTO CON EL JUGADOR DETECTADO (PROCESS)")
				_ir_a_interior_templo()


func _on_entrada_pueblo_body_entered(body):
	if not puede_cambiar or cambiando_escena or hablando_con_tepache:
		return
	if body.name == "player_atl" or body == jugador:
		_ir_a_pueblo()


func _ir_a_pueblo():
	cambiando_escena = true
	if indicador:
		indicador.ocultar()
	get_tree().call_deferred("change_scene", "res://pueblo.tscn")


func _on_entrada_templo_body_entered(body):
	print("ENTRADA TEMPLO: BODY_ENTERED DETECTADO CON -> ", body.name.to_upper())
	if not puede_cambiar or cambiando_escena or hablando_con_tepache:
		return
	if body.name == "player_atl" or body == jugador:
		print("ENTRADA TEMPLO: CONTACTO CON EL JUGADOR DETECTADO (BODY_ENTERED)")
		_ir_a_interior_templo()


func _ir_a_interior_templo():
	cambiando_escena = true
	if indicador:
		indicador.ocultar()
	if "posicion_entrada" in variables:
		variables.posicion_entrada = "exterior_templo"
	print("ENTRADA TEMPLO: CAMBIANDO ESCENA A ", ESCENA_INTERIOR_TEMPLO.to_upper())
	var err = get_tree().change_scene(ESCENA_INTERIOR_TEMPLO)
	if err != OK:
		print("ERROR AL CAMBIAR A INTERIOR_TEMPLO_FINAL: CODIGO ", err)
		cambiando_escena = false
