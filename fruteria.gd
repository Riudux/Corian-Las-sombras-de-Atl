extends Node2D

const ESCENA_PUEBLO = "res://pueblo.tscn"
const ESCENA_MINIJUEGO_1 = "res://minijuego_1.tscn"
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const TEXTURA_FRAGMENTO = preload("res://assets/estrella_fragmento1.png")
const DIALOGO_CHARRA_M1 = preload("res://dialogues/charra_minijuego1.tres")
const DIALOGO_CHARRA_VICTORIA = preload("res://dialogues/charra_victoria.tres")
const DIALOGO_CHARRA_POST = preload("res://dialogues/charra_post.tres")

var iniciar_minijuego_1: bool = false
var hablando_con_charra: bool = false
var puede_salir: bool = false
var cambiando_escena: bool = false

var jugador = null
var charra = null
var indicador = null
var fragmento_mostrador = null
var pos_charra = Vector2(539, 136)


func _ready():
	jugador = find_node("player_atl", true, false)
	charra = get_node_or_null("charra")

	var mapache = get_node_or_null("mapache")
	if mapache and variables.minijuego_1_ganado:
		mapache.queue_free()

	if charra and charra.has_method("obtener_posicion_visual"):
		pos_charra = charra.obtener_posicion_visual()

	_configurar_fragmento_mostrador()
	_configurar_zonas_interaccion()

	var salida = get_node_or_null("SalidaPueblo")
	if salida:
		salida.monitoring = true
		if not salida.is_connected("body_entered", self, "_on_salida_pueblo_body_entered"):
			salida.connect("body_entered", self, "_on_salida_pueblo_body_entered")

	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)

	if variables.minijuego_1_ganado and not variables.dialogo_charra_victoria_visto:
		yield(get_tree(), "idle_frame")
		_mostrar_dialogo_victoria()
	else:
		yield(get_tree().create_timer(0.35), "timeout")
		puede_salir = true
		_actualizar_indicador()


func _configurar_fragmento_mostrador():
	if variables.dialogo_charra_victoria_visto:
		return
	fragmento_mostrador = Sprite.new()
	fragmento_mostrador.name = "FragmentoMostrador"
	fragmento_mostrador.texture = TEXTURA_FRAGMENTO
	fragmento_mostrador.position = Vector2(598, 178)
	fragmento_mostrador.scale = Vector2(0.38, 0.38)
	fragmento_mostrador.z_index = 5
	add_child(fragmento_mostrador)

	# Brillo y flotación suave sobre el mostrador
	var tween_flote = get_tree().create_tween().set_loops()
	tween_flote.tween_property(fragmento_mostrador, "position:y", 173.0, 0.9)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_flote.tween_property(fragmento_mostrador, "position:y", 178.0, 0.9)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _entregar_fragmento_mostrador():
	if not fragmento_mostrador or not is_instance_valid(fragmento_mostrador):
		return
	var nodo = fragmento_mostrador
	fragmento_mostrador = null
	var tween = get_tree().create_tween().set_parallel(true)
	tween.tween_property(nodo, "position:y", nodo.position.y - 36.0, 0.45)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(nodo, "modulate:a", 0.0, 0.45)
	tween.tween_property(nodo, "scale", Vector2(0.55, 0.55), 0.45)
	yield(tween, "finished")
	if is_instance_valid(nodo):
		nodo.queue_free()


func _configurar_zonas_interaccion():
	# 1. Zona clicable sobre la Charra Pinta
	var zona_clic = Area2D.new()
	zona_clic.name = "ZonaClicCharra"
	zona_clic.global_position = pos_charra
	zona_clic.collision_layer = 4
	zona_clic.collision_mask = 2
	zona_clic.input_pickable = true

	var col_clic = CollisionShape2D.new()
	var forma_clic = CircleShape2D.new()
	forma_clic.radius = 85.0
	col_clic.shape = forma_clic
	zona_clic.add_child(col_clic)
	add_child(zona_clic)
	zona_clic.connect("input_event", self, "_on_charra_input_event")

	# 2. Zona al frente del mostrador para iniciar diálogo al acercarse
	var zona_mostrador = Area2D.new()
	zona_mostrador.name = "ZonaMostrador"
	zona_mostrador.global_position = Vector2(532, 290)
	zona_mostrador.collision_layer = 4
	zona_mostrador.collision_mask = 2

	var col_mostrador = CollisionShape2D.new()
	var forma_mostrador = RectangleShape2D.new()
	forma_mostrador.extents = Vector2(90, 26)
	col_mostrador.shape = forma_mostrador
	zona_mostrador.add_child(col_mostrador)
	add_child(zona_mostrador)
	zona_mostrador.connect("body_entered", self, "_on_mostrador_body_entered")


func _actualizar_indicador():
	if not indicador:
		return
	if not variables.minijuego_1_ganado:
		indicador.senalar(pos_charra + Vector2(115, -15), "Charra Pinta")
	else:
		indicador.senalar(Vector2(635, 560), "Salida")


func _on_charra_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		_hablar_con_charra()


func _on_mostrador_body_entered(body):
	if body.name == "player_atl" or body == jugador:
		if not variables.minijuego_1_ganado:
			_hablar_con_charra()


func _mostrar_dialogo_victoria():
	if hablando_con_charra:
		return
	hablando_con_charra = true

	if indicador:
		indicador.ocultar()
	if charra and charra.has_method("iniciar_conversacion"):
		charra.iniciar_conversacion()
	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_CHARRA_VICTORIA)
	yield(DialogueManager, "dialogue_finished")

	variables.dialogo_charra_victoria_visto = true
	_entregar_fragmento_mostrador()

	if charra and is_instance_valid(charra) and charra.has_method("terminar_conversacion"):
		charra.terminar_conversacion()
	if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
		jugador.puedo_moverme = true

	hablando_con_charra = false
	puede_salir = true
	_actualizar_indicador()


func _hablar_con_charra():
	if hablando_con_charra or cambiando_escena or DialogueManager.is_dialogue_running:
		return
	hablando_con_charra = true
	iniciar_minijuego_1 = false

	if indicador:
		indicador.ocultar()
	if charra and charra.has_method("iniciar_conversacion"):
		charra.iniciar_conversacion()
	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	var dialogo = DIALOGO_CHARRA_POST if variables.minijuego_1_ganado else DIALOGO_CHARRA_M1
	DialogueManager.show_example_dialogue_balloon("start", dialogo)
	yield(DialogueManager, "dialogue_finished")

	if iniciar_minijuego_1 and not variables.minijuego_1_ganado:
		cambiando_escena = true
		get_tree().change_scene(ESCENA_MINIJUEGO_1)
		return

	if charra and is_instance_valid(charra) and charra.has_method("terminar_conversacion"):
		charra.terminar_conversacion()
	if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
		jugador.puedo_moverme = true

	hablando_con_charra = false
	_actualizar_indicador()


func _on_salida_pueblo_body_entered(body):
	if not puede_salir or cambiando_escena or hablando_con_charra:
		return
	if body.name == "player_atl" or body == jugador:
		cambiando_escena = true
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "fruteria"
		get_tree().change_scene(ESCENA_PUEBLO)
