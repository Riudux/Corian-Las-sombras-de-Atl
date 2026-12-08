extends KinematicBody2D

signal llego_destino

onready var sprite = $mama
onready var animacion = $mama/AnimationPlayer
onready var colision = $CollisionShape2D

var _caminando: bool = false
var _destino: Vector2 = Vector2.ZERO
var _velocidad: float = 135.0
var _persiguiendo: Node2D = null
var _vel_persecucion: float = 55.0


func _ready():
	centrar_sprite()


func centrar_sprite():
	if sprite:
		sprite.position = Vector2.ZERO
	if colision:
		colision.position = Vector2(0, 67)


func desactivar_colision():
	if colision:
		colision.disabled = true


func mirar(direccion: String):
	_caminando = false
	if animacion:
		animacion.stop()
	if not sprite:
		return
	match direccion:
		"abajo":
			sprite.frame = 0
		"arriba":
			sprite.frame = 4
		"izquierda":
			sprite.frame = 8
		"derecha":
			sprite.frame = 12


func caminar_hasta(destino: Vector2, velocidad: float = 135.0):
	_persiguiendo = null
	_destino = destino
	_velocidad = velocidad
	_caminando = true


func perseguir_suave(objetivo: Node2D, velocidad: float = 55.0):
	_caminando = false
	_persiguiendo = objetivo
	_vel_persecucion = velocidad


func detener():
	_caminando = false
	_persiguiendo = null
	if animacion:
		animacion.stop()


func _physics_process(delta):
	if _caminando:
		var vector = _destino - global_position
		var paso = _velocidad * delta
		if vector.length() <= max(4.0, paso):
			global_position = _destino
			_caminando = false
			if animacion:
				animacion.stop()
			emit_signal("llego_destino")
			return
		var dir = vector.normalized()
		_reproducir_animacion(dir)
		global_position += dir * paso
	elif _persiguiendo and is_instance_valid(_persiguiendo):
		if DialogueManager.is_dialogue_running:
			if animacion:
				animacion.stop()
			return
		var vector = _persiguiendo.global_position - global_position
		if vector.length() > 70.0:
			var dir = vector.normalized()
			_reproducir_animacion(dir)
			global_position += dir * _vel_persecucion * delta
		else:
			if animacion:
				animacion.stop()


func _reproducir_animacion(dir: Vector2):
	if not animacion:
		return
	var nombre = "mama_abajo"
	if abs(dir.x) > abs(dir.y):
		nombre = "mama_derecha" if dir.x > 0.0 else "mama_izquierda"
	else:
		nombre = "mama_abajo" if dir.y > 0.0 else "mama_arriba"

	if animacion.has_animation(nombre):
		if animacion.current_animation != nombre or not animacion.is_playing():
			animacion.play(nombre)
