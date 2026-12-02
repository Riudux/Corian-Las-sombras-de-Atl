extends Node2D

onready var visual = find_node("Visual", true, false)
onready var label = find_node("Label", true, false)

var _tween_entrada
var _tween_flote

func _ready():
	visible = false
	scale = Vector2.ZERO

func senalar(posicion_objetivo, texto):
	global_position = posicion_objetivo
	if label:
		label.text = texto
	visible = true
	
	if _tween_entrada and _tween_entrada.is_valid():
		_tween_entrada.kill()
	if _tween_flote and _tween_flote.is_valid():
		_tween_flote.kill()
	
	# Animación de aparición tipo burbuja
	scale = Vector2.ZERO
	_tween_entrada = get_tree().create_tween()
	_tween_entrada.tween_property(self, "scale", Vector2.ONE, 0.25)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
	
	# Flote continuo (usa Visual si existe, o el nodo raíz si no)
	var objetivo_flote = visual if visual else self
	var base_y = 0.0 if visual else position.y
	objetivo_flote.position.y = base_y
	
	_tween_flote = get_tree().create_tween().set_loops()
	_tween_flote.tween_property(objetivo_flote, "position:y", base_y - 8.0, 0.5)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)
	_tween_flote.tween_property(objetivo_flote, "position:y", base_y, 0.5)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)

func ocultar():
	if _tween_flote and _tween_flote.is_valid():
		_tween_flote.kill()
	if _tween_entrada and _tween_entrada.is_valid():
		_tween_entrada.kill()
		
	_tween_entrada = get_tree().create_tween()
	_tween_entrada.tween_property(self, "scale", Vector2.ZERO, 0.2)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN)
	yield(_tween_entrada, "finished")
	visible = false
