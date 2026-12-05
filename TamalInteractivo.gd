extends Area2D

signal solicitado(tamal)

var consumido: bool = false

func _ready():
	input_pickable = true
	connect("input_event", self, "_on_input_event")
	# Las escenas se recargan al cambiar de habitación; conserva los tamales ya comidos.
	var numero = name.replace("Tamal", "").to_int()
	if numero > 0 and numero <= variables.tamales_comidos:
		consumido = true
		visible = false
		monitoring = false

func _on_input_event(_viewport, event, _shape_idx):
	if consumido:
		return
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		emit_signal("solicitado", self)

func consumir():
	if consumido:
		return
	consumido = true
	visible = false
	monitoring = false
