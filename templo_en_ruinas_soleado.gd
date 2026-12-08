extends Node2D

const ESCENA_INTERIOR_TEMPLO = "res://interior_templo_final.tscn"
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const DIALOGO_LLEGADA = preload("res://dialogues/llegada_templo_soleado.tres")
const DIALOGO_TEPACHE_INTRO = preload("res://dialogues/tepache_intro.tres")
const DIALOGO_TEPACHE_REPETIR = preload("res://dialogues/tepache_repetir.tres")

var puede_cambiar = false
var cambiando_escena = false
var hablando_con_tepache = false
var jugador = null
var entrada_templo = null
var venado = null
var pos_venado = Vector2(532, 325)
var indicador = null

func _ready():
	jugador = find_node("player_atl", true, false)
	entrada_templo = find_node("EntradaTemplo", true, false)
	venado = find_node("venado", true, false)

	if entrada_templo and entrada_templo is Area2D:
		entrada_templo.monitoring = true
		if not entrada_templo.is_connected("body_entered", self, "_on_entrada_templo_body_entered"):
			entrada_templo.connect("body_entered", self, "_on_entrada_templo_body_entered")

	_configurar_zona_tepache()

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
	else:
		# Espera 0.5s al cargar para evitar que Atl rebote al pueblo al regresar
		yield(get_tree().create_timer(0.5), "timeout")

	puede_cambiar = true
	_actualizar_indicador()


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


func _actualizar_indicador():
	if not indicador:
		return
	if not variables.hablo_con_tepache:
		indicador.senalar(pos_venado + Vector2(115, -20), "Venado")
	elif variables.fragmentos_obtenidos < 3:
		indicador.senalar(Vector2(135, 395), "Pueblo")
	else:
		indicador.senalar(Vector2(930, 340), "Templo")


func _on_tepache_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		_hablar_con_tepache()


func _on_tepache_body_entered(body):
	if body.name == "player_atl" or body == jugador:
		if not variables.hablo_con_tepache:
			_hablar_con_tepache()


func _hablar_con_tepache():
	if hablando_con_tepache or cambiando_escena or DialogueManager.is_dialogue_running:
		return
	hablando_con_tepache = true

	if indicador:
		indicador.ocultar()

	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	var dialogo = DIALOGO_TEPACHE_REPETIR if variables.hablo_con_tepache else DIALOGO_TEPACHE_INTRO
	DialogueManager.show_example_dialogue_balloon("start", dialogo)
	yield(DialogueManager, "dialogue_finished")

	variables.hablo_con_tepache = true

	if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
		jugador.puedo_moverme = true

	hablando_con_tepache = false
	_actualizar_indicador()


func _process(_delta):
	if not puede_cambiar or cambiando_escena or hablando_con_tepache or DialogueManager.is_dialogue_running:
		return
	# Respaldo por distancia por si fallan las capas de colisión
	if jugador and entrada_templo:
		if jugador.global_position.distance_to(entrada_templo.global_position) < 60.0:
			_ir_a_interior_templo()


func _on_entrada_pueblo_body_entered(body):
	if not puede_cambiar or cambiando_escena or hablando_con_tepache:
		return
	if body.name == "player_atl":
		cambiando_escena = true
		if indicador:
			indicador.ocultar()
		get_tree().change_scene("res://pueblo.tscn")


func _on_entrada_templo_body_entered(body):
	if not puede_cambiar or cambiando_escena or hablando_con_tepache:
		return
	if body.name == "player_atl" or body == jugador:
		_ir_a_interior_templo()


func _ir_a_interior_templo():
	cambiando_escena = true
	if indicador:
		indicador.ocultar()
	if "posicion_entrada" in variables:
		variables.posicion_entrada = "exterior_templo"
	get_tree().change_scene(ESCENA_INTERIOR_TEMPLO)
