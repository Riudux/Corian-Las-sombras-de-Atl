extends Node2D

onready var indicador = get_node_or_null("IndicadorObjetivo")
onready var punto_cocina = get_node_or_null("PuntoCocina")
onready var punto_habitacion = get_node_or_null("PuntoHabitacion")


func _ready():
	if variables.posicion_entrada == "arriba1":
		$YSort/player_atl.position = Vector2(0, -200)
	elif variables.posicion_entrada == "abajo1":
		$YSort/player_atl.position = Vector2(0, 170)
	
	yield(get_tree().create_timer(0.3), "timeout")
	if not variables.comio_concha:
		# Primera pasada: solo señala hacia la cocina
		if indicador and punto_cocina:
			indicador.senalar(punto_cocina.global_position, "Ve a la cocina por aquí")
	elif not variables.dialogo_reclamo_visto:
		# Ya se comió la concha: cambia a la urgencia de volver al cuarto
		if indicador and punto_habitacion:
			indicador.senalar(punto_habitacion.global_position, "¡Corre a tu habitación para esconderte de mamá!!")


func _on_Area2D_body_entered(body):
	if body.name == "player_atl":
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "arriba1"
		get_tree().change_scene("res://cocina_atl1.tscn")


func _on_Area2D2_body_entered(body):
	if body.name == "player_atl":
		if indicador:
			indicador.ocultar()
		variables.posicion_entrada = "abajo1"
		get_tree().change_scene("res://habitacion_atl1.tscn")
