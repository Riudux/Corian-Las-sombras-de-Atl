extends Node2D

const ESCENA_TEMPLO = "res://templo_en_ruinas_soleado.tscn"
const ESCENA_FRUTERIA = "res://fruteria.tscn"
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")

var puede_salir = false
var cambiando_escena = false
var indicador = null

func _ready():
	var jugador = find_node("player_atl", true, false)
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

	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)

	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("pueblo_soleado")
	add_child(ambiente)

	yield(get_tree().create_timer(0.5), "timeout")
	puede_salir = true

	if indicador:
		if variables.fragmentos_obtenidos > variables.fragmentos_colocados:
			indicador.senalar(Vector2(920, 320), "Templo")
		elif not variables.minijuego_1_ganado and entrada_fruteria:
			var col = entrada_fruteria.get_node_or_null("colision_entrar_fruteria")
			var pos_f = col.global_position if col else entrada_fruteria.global_position
			indicador.senalar(pos_f + Vector2(115, -10), "Frutería")
		elif variables.fragmentos_colocados >= 1 and not variables.minijuego_2_ganado:
			indicador.senalar(Vector2(920, 320), "Templo")
		elif variables.fragmentos_obtenidos >= 3:
			indicador.senalar(Vector2(920, 320), "Templo")


func _on_salida_templo_body_entered(body):
	print("Tocó la salida: ", body.name)
	if not puede_salir or cambiando_escena:
		return
	if body is KinematicBody2D or "player" in body.name.to_lower() or "atl" in body.name.to_lower():
		cambiando_escena = true
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "pueblo"
		get_tree().change_scene(ESCENA_TEMPLO)


func _on_entrada_fruteria_body_entered(body):
	if not puede_salir or cambiando_escena:
		return
	if body is KinematicBody2D or "player" in body.name.to_lower() or "atl" in body.name.to_lower():
		cambiando_escena = true
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "pueblo"
		get_tree().change_scene(ESCENA_FRUTERIA)
