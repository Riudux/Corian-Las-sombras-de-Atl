extends Node2D

const DIALOGO_NO_SALIR = preload("res://dialogues/no_salir.tres")
const DIALOGO_MAMA_TAMALES = preload("res://dialogues/mama_tamales.tres")
const DIALOGO_TENTACION_TAMAL = preload("res://dialogues/tentacion_tamal.tres")
const DIALOGO_DECISION_TAMAL = preload("res://dialogues/decision_tamal.tres")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")
const MAMA_SCENE = preload("res://mama.tscn")

onready var indicador = get_node_or_null("IndicadorObjetivo")
onready var punto_tamal = get_node_or_null("PuntoTamal")
onready var punto_salida = get_node_or_null("PuntoSalida")

var procesando_evento: bool = false
var procesando_tamal: bool = false
var quiere_comer_tamal: bool = false
var tamales_comidos_en_esta_visita: int = 0
var puede_salir: bool = false


func _ready():
	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("cocina_calida")
	add_child(ambiente)

	for tamal in get_tree().get_nodes_in_group("tamales_cocina"):
		if not tamal.is_connected("solicitada", self, "_on_tamal_solicitado"):
			tamal.connect("solicitada", self, "_on_tamal_solicitado")

	if not variables.dialogo_cocina_visto:
		yield(get_tree(), "idle_frame")
		mostrar_dialogo_inicial()
	elif not variables.comio_tamal:
		yield(get_tree().create_timer(0.25), "timeout")
		puede_salir = true
		if indicador and punto_tamal:
			indicador.senalar(punto_tamal.global_position, "Tamales")
	else:
		yield(get_tree().create_timer(0.25), "timeout")
		puede_salir = true
		if indicador and punto_salida:
			indicador.senalar(punto_salida.global_position, "Salida")


func mostrar_dialogo_inicial():
	var jugador = get_node_or_null("YSort/player_atl")
	if jugador:
		jugador.puedo_moverme = false

	# Mamá aparece junto a los tamales mientras le da las indicaciones a Atl
	var mama = MAMA_SCENE.instance()
	mama.name = "MamaCocina"
	mama.position = Vector2(355, 420)
	mama.scale = Vector2(0.7, 0.7)
	var ysort = get_node_or_null("YSort")
	if ysort:
		ysort.add_child(mama)
	else:
		add_child(mama)
	mama.desactivar_colision()
	mama.mirar("arriba")

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_MAMA_TAMALES)
	yield(DialogueManager, "dialogue_finished")

	# Al terminar el diálogo, mamá sale caminando hacia la parte de abajo de la cocina y se desvanece
	if is_instance_valid(mama):
		mama.caminar_hasta(Vector2(514, 420), 155.0)
		yield(mama, "llego_destino")
	if is_instance_valid(mama):
		mama.caminar_hasta(Vector2(514, 585), 165.0)
		yield(mama, "llego_destino")
	if is_instance_valid(mama):
		var tw = get_tree().create_tween()
		tw.tween_property(mama, "modulate:a", 0.0, 0.3)
		yield(tw, "finished")
		if is_instance_valid(mama):
			mama.queue_free()

	variables.dialogo_cocina_visto = true
	puede_salir = true
	if jugador and is_instance_valid(jugador):
		jugador.puedo_moverme = true

	if indicador and punto_tamal and not variables.comio_tamal:
		indicador.senalar(punto_tamal.global_position, "Tamales")


func _on_tamal_solicitado(tamal):
	if procesando_tamal:
		return
	procesando_tamal = true

	if indicador:
		indicador.ocultar()

	var jugador = get_node_or_null("YSort/player_atl")
	if jugador:
		jugador.puedo_moverme = false

	if not variables.tentacion_tamal_vista:
		DialogueManager.show_example_dialogue_balloon("start", DIALOGO_TENTACION_TAMAL)
		yield(DialogueManager, "dialogue_finished")
		variables.tentacion_tamal_vista = true

	quiere_comer_tamal = false
	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_DECISION_TAMAL)
	yield(DialogueManager, "dialogue_finished")

	if quiere_comer_tamal:
		_on_tamal_comido(tamal)
	elif not variables.comio_tamal:
		if indicador and punto_tamal:
			indicador.senalar(punto_tamal.global_position, "Tamales")

	if jugador and is_instance_valid(jugador):
		jugador.puedo_moverme = true
	procesando_tamal = false


func _on_tamal_comido(tamal):
	if is_instance_valid(tamal) and tamal.has_method("consumir"):
		tamal.consumir()
	tamales_comidos_en_esta_visita += 1
	variables.tamales_comidos += 1
	variables.tamales_disponibles = max(0, variables.tamales_disponibles - 1)
	variables.comio_tamal = true

	# La madre debe reaccionar cuando Atl vuelva a la habitación.
	if variables.tamales_disponibles == 0:
		variables.madre_llamo = false

	if indicador and punto_salida:
		indicador.senalar(punto_salida.global_position, "Salida")


func _on_Area2D_body_entered(body):
	if not puede_salir:
		return
	if body.name == "player_atl":
		puede_salir = false
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "abajo1"
		get_tree().change_scene("res://sala_atl1.tscn")


func _on_salida_body_entered(body):
	if body.name == "player_atl" and not procesando_evento:
		procesando_evento = true
		
		if "puedo_moverme" in body:
			body.puedo_moverme = false

		DialogueManager.show_example_dialogue_balloon("start", DIALOGO_NO_SALIR)
		yield(DialogueManager, "dialogue_finished")

		if "puedo_moverme" in body:
			body.puedo_moverme = true


func _on_salida_body_exited(body):
	if body.name == "player_atl":
		procesando_evento = false
