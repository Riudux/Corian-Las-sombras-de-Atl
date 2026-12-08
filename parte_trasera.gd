extends Node2D

const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")

var indicador = null


func _ready():
	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)
	yield(get_tree().create_timer(0.3), "timeout")
	indicador.senalar(Vector2(635, 78), "Salida")


func _on_entrada_bosque_body_entered(body):
	if body.name == "player_atl":
		if indicador:
			indicador.ocultar()
		get_tree().change_scene("res://bosque.tscn")
