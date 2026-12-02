extends Node2D

onready var indicador = get_node_or_null("IndicadorObjetivo")
onready var punto_puerta = get_node_or_null("PuntoPuerta")
onready var punto_ventana = get_node_or_null("PuntoVentana")

func _ready():
	var barrera = get_node_or_null("PuertaBloqueada/CollisionShape2D")
	if barrera:
		# La puerta funciona normalmente al inicio. Se bloquea al volver después de comer.
		barrera.disabled = not (variables.comio_concha and variables.dialogo_reclamo_visto)

	if variables.comio_concha and not variables.dialogo_reclamo_visto:
		yield(get_tree(), "idle_frame")
		mostrar_reclamo_mama()
	elif not variables.comio_concha:
		# 1. Al iniciar por primera vez, señala la puerta hacia la sala
		yield(get_tree().create_timer(0.3), "timeout")
		if indicador and punto_puerta:
			indicador.senalar(punto_puerta.global_position, "Ve a la sala por esta puerta")
	elif variables.escape_desbloqueado:
		# Por si vuelve a cargar la escena cuando ya toca escapar
		yield(get_tree().create_timer(0.3), "timeout")
		if indicador and punto_ventana:
			indicador.senalar(punto_ventana.global_position, "Sal por la ventana")

func mostrar_reclamo_mama():
	var jugador = get_node_or_null("player_atl")
	var barrera = get_node_or_null("PuertaBloqueada/CollisionShape2D")
	if barrera:
		barrera.disabled = false
	if jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon(
		"start",
		preload("res://dialogues/mama_reclamo.tres")
	)
	yield(DialogueManager, "dialogue_finished")

	variables.dialogo_reclamo_visto = true
	variables.madre_llamo = true
	variables.escape_desbloqueado = true
	
	if jugador and is_instance_valid(jugador):
		jugador.puedo_moverme = true

	# 2. Justo después de terminar el reclamo de la mamá, señala la ventana
	if indicador and punto_ventana:
		indicador.senalar(punto_ventana.global_position, "Sal por la ventana")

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
			print("3. Arrancando diálogo...")
			DialogueManager.show_example_dialogue_balloon(
				"start",
				preload("res://dialogues/ventana_escape.tres")
			)
			yield(DialogueManager, "dialogue_finished")
			
			variables.posicion_entrada = "ventana1"
			get_tree().call_deferred("change_scene", "res://parte_trasera.tscn")
