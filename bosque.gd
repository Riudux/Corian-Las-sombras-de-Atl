extends Node2D

const DIALOGO_MAMA_REGRESA = preload("res://dialogues/mama_regresa.tres")
const DIALOGO_REENCUENTRO = preload("res://dialogues/final_reencuentro.tres")
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")
const MAMA_SCENE = preload("res://mama.tscn")

var indicador = null
var jugador = null
var mama = null
var reencuentro_iniciado = false


func _ready():
	jugador = get_node_or_null("player_atl")

	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)
	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("lluvia_bosque")
	add_child(ambiente)

	if variables.portal_completado:
		_configurar_reencuentro_final()
	else:
		yield(get_tree(), "idle_frame")
		DialogueManager.show_example_dialogue_balloon("start", DIALOGO_MAMA_REGRESA)
		yield(DialogueManager, "dialogue_finished")
		if indicador:
			indicador.senalar(Vector2(639, 78), "Salida")


func _configurar_reencuentro_final():
	if jugador:
		jugador.position = Vector2(520, 95)

	# Mamá sigue buscando a Atl en el bosque bajo la lluvia
	mama = MAMA_SCENE.instance()
	mama.name = "MamaReencuentro"
	mama.position = Vector2(505, 365)
	mama.scale = Vector2(0.56, 0.56)
	add_child(mama)
	mama.desactivar_colision()
	mama.mirar("arriba")

	# Zona clicable por si el jugador hace clic directo en mamá
	var zona = Area2D.new()
	zona.position = mama.position
	zona.collision_layer = 4
	zona.collision_mask = 2
	zona.input_pickable = true
	var col = CollisionShape2D.new()
	var forma = CircleShape2D.new()
	forma.radius = 65.0
	col.shape = forma
	zona.add_child(col)
	add_child(zona)
	zona.connect("input_event", self, "_on_mama_input_event")

	yield(get_tree().create_timer(0.3), "timeout")
	if indicador and is_instance_valid(mama):
		indicador.senalar(mama.position + Vector2(115, -20), "Mamá")


func _process(_delta):
	if not variables.portal_completado or reencuentro_iniciado or not jugador or not is_instance_valid(mama):
		return
	if jugador.global_position.distance_to(mama.global_position) < 105.0:
		_iniciar_reencuentro_final()


func _on_mama_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		_iniciar_reencuentro_final()


func _iniciar_reencuentro_final():
	if reencuentro_iniciado:
		return
	reencuentro_iniciado = true

	if indicador:
		indicador.ocultar()
	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	# Mamá se acerca a abrazar/recibir a Atl
	if is_instance_valid(mama) and jugador:
		mama.caminar_hasta(jugador.global_position + Vector2(0, 62), 130.0)
		yield(mama, "llego_destino")
		mama.mirar("arriba")

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_REENCUENTRO)
	yield(DialogueManager, "dialogue_finished")

	# Regresan juntos a casa caminando hacia abajo mientras la pantalla se funde al final
	if jugador and is_instance_valid(jugador):
		jugador.set_physics_process(false)
		var anim_atl = jugador.get_node_or_null("Sprite/AnimationPlayer")
		if anim_atl and anim_atl.has_animation("abajo"):
			anim_atl.play("abajo")
		var tw_atl = get_tree().create_tween()
		tw_atl.tween_property(jugador, "position", Vector2(495, 620), 2.1).set_trans(Tween.TRANS_SINE)

	if is_instance_valid(mama):
		mama.caminar_hasta(Vector2(545, 620), 120.0)

	var capa = CanvasLayer.new()
	capa.layer = 130
	var negro = ColorRect.new()
	negro.anchor_right = 1.0
	negro.anchor_bottom = 1.0
	negro.color = Color(0.04, 0.05, 0.08, 0.0)
	capa.add_child(negro)
	add_child(capa)

	yield(get_tree().create_timer(1.1), "timeout")
	var tw_fade = get_tree().create_tween()
	tw_fade.tween_property(negro, "color:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	yield(tw_fade, "finished")

	get_tree().change_scene("res://pantalla_final.tscn")


func _on_entrada_templo_en_ruinas_body_entered(body):
	if variables.portal_completado:
		return
	if body.name == "player_atl":
		if indicador:
			indicador.ocultar()
		get_tree().change_scene("res://templo_en_ruinas.tscn")
