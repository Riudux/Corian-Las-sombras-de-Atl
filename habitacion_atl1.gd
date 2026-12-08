extends Node2D

const DIALOGO_INICIO = preload("res://dialogues/inicio_habitacion.tres")
const DIALOGO_MAMA_RECLAMO = preload("res://dialogues/mama_reclamo.tres")
const DIALOGO_VENTANA_ESCAPE = preload("res://dialogues/ventana_escape.tres")

onready var indicador = get_node_or_null("IndicadorObjetivo")
onready var punto_ventana = get_node_or_null("PuntoVentana")

func _ready():
	var barrera = get_node_or_null("PuertaBloqueada/CollisionShape2D")
	if barrera:
		# La puerta funciona normalmente al inicio. Se bloquea al volver después de comer.
		barrera.disabled = not (variables.comio_tamal and variables.dialogo_reclamo_visto)

	if variables.comio_tamal and not variables.dialogo_reclamo_visto:
		yield(get_tree(), "idle_frame")
		mostrar_reclamo_mama()
	elif not variables.dialogo_inicio_visto:
		yield(get_tree(), "idle_frame")
		mostrar_dialogo_inicio()
	elif variables.escape_desbloqueado:
		yield(get_tree().create_timer(0.3), "timeout")
		if indicador and punto_ventana:
			indicador.senalar(punto_ventana.global_position, "Salida")

func mostrar_dialogo_inicio():
	var jugador = get_node_or_null("player_atl")
	if jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_INICIO)
	yield(DialogueManager, "dialogue_finished")

	variables.dialogo_inicio_visto = true
	if jugador and is_instance_valid(jugador):
		jugador.puedo_moverme = true

func mostrar_reclamo_mama():
	var jugador = get_node_or_null("player_atl")
	var barrera = get_node_or_null("PuertaBloqueada/CollisionShape2D")
	if barrera:
		barrera.disabled = false
	if jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_MAMA_RECLAMO)
	yield(DialogueManager, "dialogue_finished")

	variables.dialogo_reclamo_visto = true
	variables.madre_llamo = true
	variables.escape_desbloqueado = true
	
	if jugador and is_instance_valid(jugador):
		jugador.puedo_moverme = true

	if indicador and punto_ventana:
		indicador.senalar(punto_ventana.global_position, "Salida")

func _on_puerta_habitacion_atl_body_entered(body):
	if body.name == "player_atl":
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "arriba1"
		get_tree().change_scene("res://sala_atl1.tscn")

func _on_dialVentana_body_entered(body):
	if body.name == "player_atl":
		if variables.escape_desbloqueado:
			if indicador:
				indicador.ocultar()
			DialogueManager.show_example_dialogue_balloon("start", DIALOGO_VENTANA_ESCAPE)
			yield(DialogueManager, "dialogue_finished")
			
			variables.posicion_entrada = "ventana1"
			get_tree().call_deferred("change_scene", "res://parte_trasera.tscn")
