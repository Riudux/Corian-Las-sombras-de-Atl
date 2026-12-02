extends Node2D

const DIALOGO_NO_SALIR = preload("res://dialogues/no_salir.tres")
const DIALOGO_MAMA_CONCHAS = preload("res://dialogues/mama_conchas.tres")
const DIALOGO_TENTACION_CONCHA = preload("res://dialogues/tentacion_concha.tres")
const DIALOGO_DECISION_CONCHA = preload("res://dialogues/decision_concha.tres")

onready var indicador = get_node_or_null("IndicadorObjetivo")
onready var punto_concha = get_node_or_null("PuntoConcha")
onready var punto_salida = get_node_or_null("PuntoSalida")

var procesando_evento: bool = false
var procesando_concha: bool = false
var quiere_comer_concha: bool = false
var conchas_comidas_en_esta_visita: int = 0


func _ready():
	for concha in get_tree().get_nodes_in_group("conchas_cocina"):
		if not concha.is_connected("solicitada", self, "_on_concha_solicitada"):
			concha.connect("solicitada", self, "_on_concha_solicitada")

	if not variables.dialogo_cocina_visto:
		yield(get_tree(), "idle_frame")
		mostrar_dialogo_inicial()
	elif not variables.comio_concha:
		yield(get_tree().create_timer(0.3), "timeout")
		if indicador and punto_concha:
			indicador.senalar(punto_concha.global_position, "Haz clic en una conchita")
	else:
		# Si vuelve a entrar a la cocina después de ya haber comido, le recuerda salir
		yield(get_tree().create_timer(0.3), "timeout")
		if indicador and punto_salida:
			indicador.senalar(punto_salida.global_position, "Sal de la cocina")


func mostrar_dialogo_inicial():
	var jugador = get_node_or_null("YSort/player_atl")
	if jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_MAMA_CONCHAS)
	yield(DialogueManager, "dialogue_finished")

	variables.dialogo_cocina_visto = true
	if jugador and is_instance_valid(jugador):
		jugador.puedo_moverme = true

	if indicador and punto_concha and not variables.comio_concha:
		indicador.senalar(punto_concha.global_position, "Haz clic en una conchita")


func _on_concha_solicitada(concha):
	if procesando_concha:
		return
	procesando_concha = true

	if indicador:
		indicador.ocultar()

	var jugador = get_node_or_null("YSort/player_atl")
	if jugador:
		jugador.puedo_moverme = false

	if not variables.tentacion_concha_vista:
		DialogueManager.show_example_dialogue_balloon("start", DIALOGO_TENTACION_CONCHA)
		yield(DialogueManager, "dialogue_finished")
		variables.tentacion_concha_vista = true

	quiere_comer_concha = false
	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_DECISION_CONCHA)
	yield(DialogueManager, "dialogue_finished")

	if quiere_comer_concha:
		_on_concha_comida(concha)
	elif not variables.comio_concha:
		if indicador and punto_concha:
			indicador.senalar(punto_concha.global_position, "Haz clic en una conchita")

	if jugador and is_instance_valid(jugador):
		jugador.puedo_moverme = true
	procesando_concha = false


func _on_concha_comida(concha):
	if is_instance_valid(concha) and concha.has_method("consumir"):
		concha.consumir()
	conchas_comidas_en_esta_visita += 1
	variables.conchas_comidas += 1
	variables.conchas_disponibles = max(0, variables.conchas_disponibles - 1)
	variables.comio_concha = true

	# La madre debe reaccionar cuando Atl vuelva a la habitación.
	if variables.conchas_disponibles == 0:
		variables.madre_llamo = false

	if indicador and punto_salida:
		indicador.senalar(punto_salida.global_position, "Sal de la cocina")


func _on_Area2D_body_entered(body):
	if body.name == "player_atl":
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
