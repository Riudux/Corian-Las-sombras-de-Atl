extends KinematicBody2D

const TOTAL_FRAMES = 16
const TIEMPO_MIN = 2.0
const TIEMPO_MAX = 4.0

onready var sprite = $Charra

var hablando: bool = false
var _tiempo_restante: float = 0.0
var _rng = RandomNumberGenerator.new()


func _ready():
	_rng.randomize()
	_programar_siguiente_cambio()


func _process(delta):
	if hablando or not sprite:
		return

	_tiempo_restante -= delta
	if _tiempo_restante <= 0.0:
		_cambiar_frame_aleatorio()
		_programar_siguiente_cambio()


func _programar_siguiente_cambio():
	_tiempo_restante = _rng.randf_range(TIEMPO_MIN, TIEMPO_MAX)


func _cambiar_frame_aleatorio():
	var nuevo_frame = _rng.randi_range(0, TOTAL_FRAMES - 1)
	if nuevo_frame == sprite.frame:
		nuevo_frame = (nuevo_frame + 1) % TOTAL_FRAMES
	sprite.frame = nuevo_frame


func iniciar_conversacion():
	hablando = true
	if sprite:
		sprite.frame = 0


func terminar_conversacion():
	hablando = false
	_programar_siguiente_cambio()


func obtener_posicion_visual() -> Vector2:
	if sprite:
		return sprite.global_position
	return global_position
