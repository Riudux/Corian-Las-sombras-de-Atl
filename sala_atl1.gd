extends Node2D

onready var indicador = get_node_or_null("IndicadorObjetivo")
onready var punto_cocina = get_node_or_null("PuntoCocina")
onready var punto_habitacion = get_node_or_null("PuntoHabitacion")

var puede_cambiar: bool = false


func _ready():
	if variables.posicion_entrada == "arriba1":
		$YSort/player_atl.position = Vector2(0, -200)
	elif variables.posicion_entrada == "abajo1":
		# Posición segura dentro de la sala para no superponer los pies de player_atl con el área de la cocina
		$YSort/player_atl.position = Vector2(0, 115)

	yield(get_tree().create_timer(0.25), "timeout")
	puede_cambiar = true

	if not variables.comio_tamal:
		if indicador and punto_cocina:
			indicador.senalar(punto_cocina.global_position, "Cocina")
	elif not variables.dialogo_reclamo_visto:
		if indicador and punto_habitacion:
			indicador.senalar(punto_habitacion.global_position, "Habitación")


func _on_Area2D_body_entered(body):
	if not puede_cambiar:
		return
	if body.name == "player_atl":
		puede_cambiar = false
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "arriba1"
		get_tree().change_scene("res://cocina_atl1.tscn")


func _on_Area2D2_body_entered(body):
	if not puede_cambiar:
		return
	if body.name == "player_atl":
		puede_cambiar = false
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "abajo1"
		get_tree().change_scene("res://habitacion_atl1.tscn")
