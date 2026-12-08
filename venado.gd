extends KinematicBody2D

export(float) var velocidad = 36.0
export(float) var radio_movimiento = 55.0
export(float) var pausa_min = 1.5
export(float) var pausa_max = 3.5

var sprite = null
var animacion = null
var _prefijo_anim: String = "venado_"

var posicion_inicial = Vector2.ZERO
var destino = Vector2.ZERO
var caminando: bool = false
var hablando: bool = false
var _tiempo_espera: float = 1.5
var _tiempo_caminando: float = 0.0
var _rng = RandomNumberGenerator.new()


func _ready():
	_rng.randomize()
	for hijo in get_children():
		if hijo is Sprite:
			sprite = hijo
			animacion = hijo.get_node_or_null("AnimationPlayer")
			break
	if animacion:
		for anim_nombre in animacion.get_animation_list():
			if anim_nombre.ends_with("_abajo"):
				_prefijo_anim = anim_nombre.substr(0, anim_nombre.length() - 5)
				break
	posicion_inicial = global_position
	_programar_pausa()


func centrar_sprite():
	if sprite:
		sprite.position = Vector2.ZERO
	var col = get_node_or_null("CollisionShape2D")
	if col:
		col.position = Vector2(0, 67)
	posicion_inicial = global_position


func _physics_process(delta):
	if hablando or DialogueManager.is_dialogue_running:
		if caminando:
			_detener()
		return

	if caminando:
		_tiempo_caminando += delta
		var vector = destino - global_position
		if vector.length() < 6.0 or _tiempo_caminando >= 2.5:
			_detener()
			_programar_pausa()
			return

		var direccion = vector.normalized()
		_reproducir_animacion_direccion(direccion)
		move_and_slide(direccion * velocidad)

		if get_slide_count() > 0:
			_detener()
			_programar_pausa()
	else:
		_tiempo_espera -= delta
		if _tiempo_espera <= 0.0:
			_elegir_nuevo_destino()


func _elegir_nuevo_destino():
	var angulo = _rng.randf_range(0.0, TAU)
	var distancia = _rng.randf_range(20.0, radio_movimiento)
	destino = posicion_inicial + Vector2(cos(angulo), sin(angulo)) * distancia
	caminando = true
	_tiempo_caminando = 0.0


func _programar_pausa():
	_tiempo_espera = _rng.randf_range(pausa_min, pausa_max)


func _detener():
	caminando = false
	if animacion:
		animacion.stop()


func _reproducir_animacion_direccion(dir: Vector2):
	if not animacion:
		return
	var sufijo = "abajo"
	if abs(dir.x) > abs(dir.y):
		sufijo = "derecha" if dir.x > 0.0 else "izquierda"
	else:
		sufijo = "abajo" if dir.y > 0.0 else "arriba"

	var nombre = _prefijo_anim + sufijo
	if not animacion.has_animation(nombre):
		nombre = "venado_" + sufijo
	if animacion.has_animation(nombre):
		if animacion.current_animation != nombre or not animacion.is_playing():
			animacion.play(nombre)


func iniciar_conversacion():
	hablando = true
	_detener()
	if sprite:
		sprite.frame = 0


func terminar_conversacion():
	hablando = false
	_programar_pausa()


func obtener_posicion_visual() -> Vector2:
	if sprite:
		return sprite.global_position
	return global_position
