extends Node2D

const DIALOGO_TEMPLO = preload("res://dialogues/atl_templo_ruinas.tres")
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")

var indicador = null


func _ready():
	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)
	yield(get_tree(), "idle_frame")
	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_TEMPLO)
	yield(DialogueManager, "dialogue_finished")
	if indicador:
		indicador.senalar(Vector2(925, 360), "Entrada")


func _on_entrada_templo_body_entered(body):
	if body.name == "player_atl":
		if indicador:
			indicador.ocultar()
		get_tree().change_scene("res://interior_templo.tscn")
