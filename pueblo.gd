extends Node2D

const ESCENA_TEMPLO = "res://templo_en_ruinas_soleado.tscn"
const ESCENA_FRUTERIA = "res://fruteria.tscn"
const ESCENA_MINIJUEGO_3 = "res://minijuego_3.tscn"
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")
const ARDILLA_SCENE = preload("res://ardilla.tscn")
const TORTUGA_SCENE = preload("res://tortuga.tscn")
const ZORRO_SCENE = preload("res://zorro.tscn")
const CHARRA_SCENE = preload("res://charra_pinta.tscn")
const MAPACHE_SCENE = preload("res://mapache.tscn")
const DIALOGO_ARDILLA = preload("res://dialogues/ardilla_pueblo.tres")
const DIALOGO_TORTUGA = preload("res://dialogues/tortuga_pueblo.tres")
const DIALOGO_ZORRO = preload("res://dialogues/zorro_pueblo.tres")
const DIALOGO_EVENTO_M3 = preload("res://dialogues/evento_minijuego3.tres")

var puede_salir = false
var cambiando_escena = false
var hablando_con_vecino = false
var iniciar_minijuego_3 = false
var jugador = null
var indicador = null
var vecinos = []

func _ready():
	jugador = find_node("player_atl", true, false)
	if jugador and variables.posicion_entrada == "fruteria":
		jugador.position = Vector2(647, 290)
		variables.posicion_entrada = ""

	var salida = find_node("SalidaTemplo", true, false)
	if salida:
		salida.monitoring = true
		if not salida.is_connected("body_entered", self, "_on_salida_templo_body_entered"):
			salida.connect("body_entered", self, "_on_salida_templo_body_entered")
		print("OK: SalidaTemplo lista.")
	else:
		print("ERROR: No existe ningún nodo llamado SalidaTemplo en pueblo.tscn")

	var entrada_fruteria = find_node("entrada_fruteria", true, false)
	if not entrada_fruteria:
		entrada_fruteria = find_node("entrar_fruteria", true, false)
	if entrada_fruteria:
		entrada_fruteria.monitoring = true
		if not entrada_fruteria.is_connected("body_entered", self, "_on_entrada_fruteria_body_entered"):
			entrada_fruteria.connect("body_entered", self, "_on_entrada_fruteria_body_entered")
	else:
		print("ERROR: No existe el nodo entrada_fruteria / entrar_fruteria en pueblo.tscn")

	_crear_vecinos_pueblo()

	if _es_evento_minijuego_3():
		_preparar_evento_minijuego_3()

	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)

	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("pueblo_soleado")
	add_child(ambiente)

	if _es_evento_minijuego_3() and not variables.evento_minijuego_3_visto:
		yield(get_tree().create_timer(0.4), "timeout")
		yield(_lanzar_dialogo_evento_m3(), "completed")
		if cambiando_escena:
			return
	else:
		yield(get_tree().create_timer(0.5), "timeout")

	puede_salir = true

	if indicador:
		if variables.fragmentos_obtenidos > variables.fragmentos_colocados:
			indicador.senalar(Vector2(920, 320), "Templo")
		elif _es_evento_minijuego_3():
			indicador.senalar(Vector2(585, 315), "Mapache")
		elif not variables.minijuego_1_ganado and entrada_fruteria:
			var col = entrada_fruteria.get_node_or_null("colision_entrar_fruteria")
			var pos_f = col.global_position if col else entrada_fruteria.global_position
			indicador.senalar(pos_f + Vector2(115, -10), "Frutería")
		elif variables.fragmentos_colocados >= 1 and not variables.minijuego_2_ganado:
			indicador.senalar(Vector2(920, 320), "Templo")
		elif variables.fragmentos_obtenidos >= 3:
			indicador.senalar(Vector2(920, 320), "Templo")


func _es_evento_minijuego_3() -> bool:
	return variables.fragmentos_colocados >= 2 and not variables.minijuego_3_ganado


func _preparar_evento_minijuego_3():
	var casas = get_node_or_null("CasasPueblo")

	# Charra Pinta preocupada afuera de la frutería
	var charra_ev = CHARRA_SCENE.instance()
	charra_ev.name = "CharraEventoM3"
	charra_ev.position = Vector2(640, 295)
	charra_ev.scale = Vector2(0.36, 0.36)
	add_child(charra_ev)
	if casas:
		move_child(charra_ev, casas.get_index())
	charra_ev.set_process(false)
	for hijo in charra_ev.get_children():
		if hijo is Sprite:
			hijo.position = Vector2.ZERO
			hijo.frame = 0
		elif hijo is CollisionShape2D:
			hijo.disabled = true

	# Mapache escapando con fruta en el centro de la calle
	var mapache_ev = MAPACHE_SCENE.instance()
	mapache_ev.name = "MapacheEventoM3"
	mapache_ev.position = Vector2(470, 330)
	mapache_ev.scale = Vector2(0.38, 0.38)
	add_child(mapache_ev)
	if casas:
		move_child(mapache_ev, casas.get_index())
	var sp_m = mapache_ev.get_node_or_null("Mapache")
	if sp_m:
		sp_m.position = Vector2.ZERO
		sp_m.frame = 8
		var anim_m = sp_m.get_node_or_null("AnimationPlayer")
		if anim_m:
			anim_m.stop()
	var col_m = mapache_ev.get_node_or_null("CollisionShape2D")
	if col_m:
		col_m.position = Vector2.ZERO
		col_m.disabled = true

	# Zona clicable para iniciar la persecución si eligió "Dame un momento"
	var zona = Area2D.new()
	zona.name = "ZonaEventoM3"
	zona.position = Vector2(470, 330)
	zona.collision_layer = 4
	zona.collision_mask = 2
	zona.input_pickable = true
	var col = CollisionShape2D.new()
	var forma = CircleShape2D.new()
	forma.radius = 65.0
	col.shape = forma
	zona.add_child(col)
	add_child(zona)
	zona.connect("input_event", self, "_on_evento_m3_input_event")


func _on_evento_m3_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		_lanzar_dialogo_evento_m3()


func _lanzar_dialogo_evento_m3():
	if hablando_con_vecino or cambiando_escena or DialogueManager.is_dialogue_running:
		return
	hablando_con_vecino = true
	iniciar_minijuego_3 = false

	if indicador:
		indicador.ocultar()
	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_EVENTO_M3)
	yield(DialogueManager, "dialogue_finished")

	variables.evento_minijuego_3_visto = true

	if iniciar_minijuego_3:
		cambiando_escena = true
		get_tree().change_scene(ESCENA_MINIJUEGO_3)
		return

	if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
		jugador.puedo_moverme = true
	hablando_con_vecino = false
	if indicador:
		indicador.senalar(Vector2(585, 315), "Mapache")


func _crear_vecinos_pueblo():
	var casas = get_node_or_null("CasasPueblo")
	var configs = [
		{"nombre": "ZorroPueblo", "escena": ZORRO_SCENE, "pos": Vector2(290, 325), "escala": 0.36, "vel": 36.0, "radio": 42.0, "dialogo": DIALOGO_ZORRO},
		{"nombre": "TortugaPueblo", "escena": TORTUGA_SCENE, "pos": Vector2(520, 335), "escala": 0.34, "vel": 22.0, "radio": 38.0, "dialogo": DIALOGO_TORTUGA},
		{"nombre": "ArdillaPueblo", "escena": ARDILLA_SCENE, "pos": Vector2(770, 330), "escala": 0.30, "vel": 48.0, "radio": 45.0, "dialogo": DIALOGO_ARDILLA}
	]

	for cfg in configs:
		var npc = cfg["escena"].instance()
		npc.name = cfg["nombre"]
		npc.position = cfg["pos"]
		npc.scale = Vector2(cfg["escala"], cfg["escala"])
		npc.velocidad = cfg["vel"]
		npc.radio_movimiento = cfg["radio"]
		add_child(npc)
		if casas:
			move_child(npc, casas.get_index())
		if npc.has_method("centrar_sprite"):
			npc.centrar_sprite()

		var zona = Area2D.new()
		zona.name = "Zona_" + cfg["nombre"]
		zona.global_position = npc.global_position
		zona.collision_layer = 4
		zona.collision_mask = 2
		zona.input_pickable = true

		var col = CollisionShape2D.new()
		var forma = CircleShape2D.new()
		forma.radius = 45.0
		col.shape = forma
		zona.add_child(col)
		add_child(zona)
		zona.connect("input_event", self, "_on_vecino_input_event", [npc, cfg["dialogo"]])

		vecinos.append({"npc": npc, "zona": zona})


func _process(_delta):
	for v in vecinos:
		if is_instance_valid(v["npc"]) and is_instance_valid(v["zona"]):
			if v["npc"].has_method("obtener_posicion_visual"):
				v["zona"].global_position = v["npc"].obtener_posicion_visual()
			else:
				v["zona"].global_position = v["npc"].global_position


func _on_vecino_input_event(_viewport, event, _shape_idx, npc, dialogo):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		_hablar_con_vecino(npc, dialogo)


func _hablar_con_vecino(npc, dialogo):
	if hablando_con_vecino or cambiando_escena or DialogueManager.is_dialogue_running:
		return
	hablando_con_vecino = true

	if is_instance_valid(npc) and npc.has_method("iniciar_conversacion"):
		npc.iniciar_conversacion()
	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	DialogueManager.show_example_dialogue_balloon("start", dialogo)
	yield(DialogueManager, "dialogue_finished")

	if is_instance_valid(npc) and npc.has_method("terminar_conversacion"):
		npc.terminar_conversacion()
	if jugador and is_instance_valid(jugador) and "puedo_moverme" in jugador:
		jugador.puedo_moverme = true

	hablando_con_vecino = false


func _on_salida_templo_body_entered(body):
	print("Tocó la salida: ", body.name)
	if not puede_salir or cambiando_escena or hablando_con_vecino:
		return
	if body == jugador or body.name == "player_atl":
		cambiando_escena = true
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "pueblo"
		get_tree().change_scene(ESCENA_TEMPLO)


func _on_entrada_fruteria_body_entered(body):
	if not puede_salir or cambiando_escena or hablando_con_vecino:
		return
	if body == jugador or body.name == "player_atl":
		cambiando_escena = true
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "pueblo"
		get_tree().change_scene(ESCENA_FRUTERIA)
