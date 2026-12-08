extends Node2D

const DIALOGO_INICIO = preload("res://dialogues/inicio_interior_templo.tres")
const DIALOGO_FRAGMENTO = preload("res://dialogues/fragmento_templo.tres")
const DIALOGO_CENTRO = preload("res://dialogues/insertar_fragmento.tres")
const DIALOGO_SALIDA_BLOQUEADA = preload("res://dialogues/salida_templo_bloqueada.tres")
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")

var procesando_fragmento: bool = false
var procesando_salida: bool = false
var indicador = null
var jugador = null
onready var salida_bloqueada = $SalidaBloqueada/CollisionShape2D
onready var fragmento = $FragmentoTemplo
onready var centro = $CentroTemplo
onready var fondo = $InteriorTemplo


func _ready():
	jugador = get_node_or_null("player_atl")

	if variables.fragmento_incrustado:
		salida_bloqueada.disabled = true
		fragmento.global_position = centro.global_position
		fragmento.modulate = Color(1.25, 1.25, 1.0, 1.0)
		fragmento.input_pickable = false
		fragmento.monitoring = false
	else:
		salida_bloqueada.disabled = false

	$salida_interior_templo.connect("body_entered", self, "_on_salida_body_entered")
	$FragmentoTemplo.connect("input_event", self, "_on_fragmento_input_event")
	$FragmentoTemplo.connect("body_entered", self, "_on_fragmento_body_entered")

	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)

	if not variables.dialogo_interior_templo_visto:
		yield(get_tree(), "idle_frame")
		if jugador and "puedo_moverme" in jugador:
			jugador.puedo_moverme = false
		DialogueManager.show_example_dialogue_balloon("start", DIALOGO_INICIO)
		yield(DialogueManager, "dialogue_finished")
		variables.dialogo_interior_templo_visto = true
		if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
			jugador.puedo_moverme = true
	else:
		yield(get_tree().create_timer(0.3), "timeout")

	_actualizar_indicador()


func _actualizar_indicador():
	if not indicador:
		return
	if variables.fragmento_incrustado:
		indicador.senalar($salida_interior_templo/colision_salida_interior_templo.global_position + Vector2(115, -10), "Salida")
	else:
		indicador.senalar(fragmento.global_position + Vector2(115, -10), "Fragmento")


func _on_fragmento_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		_activar_fragmento_magico()


func _on_fragmento_body_entered(body):
	if body.name == "player_atl":
		_activar_fragmento_magico()


func _activar_fragmento_magico():
	if procesando_fragmento or variables.fragmento_incrustado:
		return
	procesando_fragmento = true
	fragmento.input_pickable = false
	fragmento.monitoring = false

	if indicador:
		indicador.ocultar()

	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_FRAGMENTO)
	yield(DialogueManager, "dialogue_finished")

	yield(_animar_fragmento_al_centro(), "completed")

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_CENTRO)
	yield(DialogueManager, "dialogue_finished")

	variables.tiene_fragmento_templo = false
	variables.fragmento_incrustado = true
	salida_bloqueada.disabled = true

	if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
		jugador.puedo_moverme = true

	procesando_fragmento = false
	_actualizar_indicador()


func _animar_fragmento_al_centro():
	var pos_elevada = fragmento.global_position + Vector2(0, -45)
	var pos_destino = centro.global_position

	# 1. El fragmento se eleva brillando como si cobrara vida
	var tween_subir = get_tree().create_tween().set_parallel(true)
	tween_subir.tween_property(fragmento, "global_position", pos_elevada, 0.45)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween_subir.tween_property(fragmento, "modulate", Color(1.8, 1.8, 1.35, 1.0), 0.45)
	tween_subir.tween_property(fragmento, "scale", Vector2(1.2, 1.2), 0.45)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	yield(tween_subir, "finished")

	# 2. Vuela mágicamente hacia el centro girando
	var tween_vuelo = get_tree().create_tween().set_parallel(true)
	tween_vuelo.tween_property(fragmento, "global_position", pos_destino, 0.85)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween_vuelo.tween_property(fragmento, "rotation_degrees", 360.0, 0.85)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_vuelo.tween_property(fragmento, "scale", Vector2(0.85, 0.85), 0.85)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	yield(tween_vuelo, "finished")

	# 3. Encaja en el altar con destello mágico
	fragmento.rotation_degrees = 0.0
	fragmento.modulate = Color(1.25, 1.25, 1.0, 1.0)
	_crear_destello_magico(pos_destino)
	yield(_animar_activacion(), "completed")


func _crear_destello_magico(posicion):
	var onda = Polygon2D.new()
	onda.polygon = PoolVector2Array([
		Vector2(0, -28), Vector2(10, -10), Vector2(28, 0), Vector2(10, 10),
		Vector2(0, 28), Vector2(-10, 10), Vector2(-28, 0), Vector2(-10, -10)
	])
	onda.color = Color(0.75, 0.95, 1.0, 0.9)
	onda.global_position = posicion
	onda.scale = Vector2(0.3, 0.3)
	onda.z_index = 40
	add_child(onda)

	var tween = get_tree().create_tween().set_parallel(true)
	tween.tween_property(onda, "scale", Vector2(3.8, 3.8), 0.65)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(onda, "modulate:a", 0.0, 0.65)
	tween.tween_property(onda, "rotation_degrees", 90.0, 0.65)
	yield(tween, "finished")
	if is_instance_valid(onda):
		onda.queue_free()


func _on_salida_body_entered(body):
	if body.name != "player_atl" or procesando_salida:
		return
	if not variables.fragmento_incrustado:
		procesando_salida = true
		if "puedo_moverme" in body:
			body.puedo_moverme = false
		DialogueManager.show_example_dialogue_balloon("start", DIALOGO_SALIDA_BLOQUEADA)
		yield(DialogueManager, "dialogue_finished")
		if is_instance_valid(body) and "puedo_moverme" in body:
			body.puedo_moverme = true
		procesando_salida = false
	elif variables.fragmento_incrustado:
		if indicador:
			indicador.ocultar()
		get_tree().change_scene("res://templo_en_ruinas_soleado.tscn")


func _animar_activacion():
	var tween = Tween.new()
	add_child(tween)
	tween.interpolate_property(fondo, "modulate", Color(1, 1, 1, 1), Color(1.6, 1.6, 1.35, 1), 0.35, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	tween.interpolate_property(fondo, "modulate", Color(1.6, 1.6, 1.35, 1), Color(1, 1, 1, 1), 0.7, Tween.TRANS_SINE, Tween.EASE_IN_OUT, 0.35)
	tween.start()
	yield(tween, "tween_all_completed")
	tween.queue_free()


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#	pass
