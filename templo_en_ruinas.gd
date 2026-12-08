extends Node2D

const DIALOGO_TEMPLO = preload("res://dialogues/atl_templo_ruinas.tres")
const DIALOGO_REGRESO = preload("res://dialogues/regreso_templo_lluvioso.tres")
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")

var indicador = null
var jugador = null
var salida_bosque = null
var puede_salir = false
var cambiando_escena = false


func _ready():
	jugador = find_node("player_atl", true, false)

	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)
	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("lluvia_bosque")
	add_child(ambiente)

	if variables.portal_completado:
		# Atl regresó a su tiempo saliendo del templo en ruinas bajo la lluvia
		if jugador:
			jugador.position = Vector2(839, 430)
			if "puedo_moverme" in jugador:
				jugador.puedo_moverme = false

		_crear_salida_bosque()

		yield(get_tree(), "idle_frame")
		DialogueManager.show_example_dialogue_balloon("start", DIALOGO_REGRESO)
		yield(DialogueManager, "dialogue_finished")

		if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
			jugador.puedo_moverme = true
		yield(get_tree().create_timer(0.25), "timeout")
		puede_salir = true
		if indicador:
			indicador.senalar(Vector2(635, 565), "Bosque")
	else:
		yield(get_tree(), "idle_frame")
		DialogueManager.show_example_dialogue_balloon("start", DIALOGO_TEMPLO)
		yield(DialogueManager, "dialogue_finished")
		puede_salir = true
		if indicador:
			indicador.senalar(Vector2(925, 360), "Entrada")


func _crear_salida_bosque():
	# Abre la salida inferior hacia el bosque desactivando el bloqueo inferior
	var pared_inf = get_node_or_null("StaticBody2D/CollisionShape2D")
	if pared_inf:
		pared_inf.disabled = true

	salida_bosque = Area2D.new()
	salida_bosque.name = "SalidaBosque"
	salida_bosque.position = Vector2(525, 588)
	salida_bosque.collision_mask = 2
	var col = CollisionShape2D.new()
	var forma = RectangleShape2D.new()
	forma.extents = Vector2(140, 22)
	col.shape = forma
	salida_bosque.add_child(col)
	add_child(salida_bosque)
	salida_bosque.connect("body_entered", self, "_on_salida_bosque_body_entered")


func _process(_delta):
	if not variables.portal_completado or not puede_salir or cambiando_escena or not jugador:
		return
	var pos_pies = jugador.global_position + Vector2(0, 28)
	if pos_pies.y >= 565.0 and pos_pies.x >= 380.0 and pos_pies.x <= 680.0:
		_ir_al_bosque()


func _on_salida_bosque_body_entered(body):
	if not puede_salir or cambiando_escena:
		return
	if body.name == "player_atl" or body == jugador:
		_ir_al_bosque()


func _ir_al_bosque():
	cambiando_escena = true
	if indicador:
		indicador.ocultar()
	get_tree().call_deferred("change_scene", "res://bosque.tscn")


func _on_entrada_templo_body_entered(body):
	if variables.portal_completado or not puede_salir or cambiando_escena:
		return
	if body.name == "player_atl":
		cambiando_escena = true
		if indicador:
			indicador.ocultar()
		get_tree().change_scene("res://interior_templo.tscn")
