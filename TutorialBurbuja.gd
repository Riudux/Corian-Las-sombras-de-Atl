extends Control

onready var label = $PanelContainer/MarginContainer/Label

var _tween
var _id_mensaje = 0

func _ready():
	visible = false
	rect_scale = Vector2.ZERO

func mostrar(texto, duracion = 4.0):
	label.text = texto
	visible = true
	
	_id_mensaje += 1
	var id_actual = _id_mensaje
	
	if _tween and _tween.is_valid():
		_tween.kill()
	
	# Animación de entrada con rebote (nativa en Godot 3.5)
	_tween = get_tree().create_tween()
	_tween.tween_property(self, "rect_scale", Vector2.ONE, 0.25)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
	
	# Si duracion es mayor a 0, espera y se oculta sola
	if duracion > 0.0:
		yield(get_tree().create_timer(duracion), "timeout")
		if id_actual == _id_mensaje:
			ocultar()

func ocultar():
	if _tween and _tween.is_valid():
		_tween.kill()
		
	_tween = get_tree().create_tween()
	_tween.tween_property(self, "rect_scale", Vector2.ZERO, 0.2)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN)
	yield(_tween, "finished")
	visible = false
