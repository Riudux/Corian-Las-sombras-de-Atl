extends Node2D

const DIALOGO_MAMA_REGRESA = preload("res://dialogues/mama_regresa.tres")
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")

var indicador = null


func _ready():
	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)
	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("lluvia_bosque")
	add_child(ambiente)
	yield(get_tree(), "idle_frame")
	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_MAMA_REGRESA)
	yield(DialogueManager, "dialogue_finished")
	if indicador:
		indicador.senalar(Vector2(639, 78), "Salida")


func _on_entrada_templo_en_ruinas_body_entered(body):
	if body.name == "player_atl":
		if indicador:
			indicador.ocultar()
		get_tree().change_scene("res://templo_en_ruinas.tscn")
