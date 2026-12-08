extends Node2D

const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")

var indicador = null


func _ready():
	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)
	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("lluvia_bosque")
	add_child(ambiente)
	yield(get_tree().create_timer(0.3), "timeout")
	indicador.senalar(Vector2(635, 78), "Salida")


func _on_entrada_bosque_body_entered(body):
	if body.name == "player_atl":
		if indicador:
			indicador.ocultar()
		get_tree().change_scene("res://bosque.tscn")
