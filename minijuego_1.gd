extends Node2D

# Texturas opcionales: si las asignas en el Inspector, reemplazan los gráficos pixel-art generados.
export(Texture) var textura_fondo
export(Texture) var textura_canasta_base
export(Texture) var textura_canasta_tela
export(Texture) var textura_fruta

const MAX_VIDAS = 3
const ROBOS_PARA_GANAR = 15
const PROBABILIDAD_ROBO = 0.20 # Con mínimo 1 honesta entre robos, promedia ~1 robo cada 6 canastas
const MIN_HONESTAS_ENTRE_ROBOS = 1
const MAX_HONESTAS_SEGUIDAS = 9
const VELOCIDAD_BASE = 175.0
const INCREMENTO_VELOCIDAD = 50.0
const VELOCIDAD_MAX = 550.0
const ESPACIO_CANASTAS = 340.0

const ATL_POS = Vector2(305.0, 405.0)
const MAPACHE_POS = Vector2(495.0, 398.0)
const CANASTA_Y = 468.0
const ZONA_ACCION_X = 548.0

const PERDISTE_SCENE = preload("res://perdiste.tscn")
const SONIDOS_SCRIPT = preload("res://SonidosMinijuego.gd")
const RAMA_TEXTURE = preload("res://assets/Rama.svg")
const MAPACHE_GOLPEADO_TEXTURE = preload("res://assets/mapache_golpeado.png")
const VIDA_TEXTURE = preload("res://assets/vida.png")
const VIDA_PERDIDA_TEXTURE = preload("res://assets/vida_perdida.png")
const FUENTE_HUD = preload("res://dialogues/PressStart2P-Regular.ttf")

const DESTINATARIOS = [
	{"nombre": "Zorro", "color": Color(0.90, 0.27, 0.24)},
	{"nombre": "Ocelote", "color": Color(0.95, 0.72, 0.16)},
	{"nombre": "Venado", "color": Color(0.16, 0.78, 0.76)},
	{"nombre": "Oso", "color": Color(0.64, 0.35, 0.88)},
	{"nombre": "Tortuga", "color": Color(0.24, 0.78, 0.40)},
	{"nombre": "Ardilla", "color": Color(0.24, 0.54, 0.96)}
]

var sonidos
var jugador
var anim_atl
var mapache
var sprite_mapache_normal
var sprite_mapache_golpeado
var capa_efectos
var alerta_robo
var fruta_en_mano
var tween_atl_golpe

var tex_canasta_base_activa
var tex_canasta_tela_activa
var tex_fruta_activa

var vidas = MAX_VIDAS
var robos_detenidos = 0
var velocidad_actual = VELOCIDAD_BASE
var estado = "esperando" # esperando, jugando, golpe_final, volando, completado, perdido

var scroll_fondo = 0.0
var distancia_hasta_canasta = 120.0
var honestas_seguidas = 0
var tiempo_gracia_doble_clic = 0.0
var tiempo_mapache_golpeado = 0.0
var tiempo_anim_mapache = 0.0
var indice_frame_mapache = 0
var frames_caminata = [12, 13, 14, 15]
var frames_robo = [13, 15, 12, 13]

var canastas = []
var canasta_robo_activa = null
var tiempo_robo_restante = 0.0
var duracion_robo_actual = 1.25
var frutas_volando = []
var ramas_volando = []
var textos_flotantes = []

var velocidad_vuelo_mapache = Vector2.ZERO
var pantalla_perdiste

# HUD
var capa_hud
var panel_inicio
var etiqueta_iniciar
var contenedor_vidas
var etiqueta_vidas_valor
var etiqueta_estado
var etiqueta_controles
var etiqueta_progreso
var etiqueta_velocidad
var barra_progreso
var estilo_barra_progreso
var tween_barra

var aleatorio = RandomNumberGenerator.new()


func _ready():
	aleatorio.randomize()
	variables.ultimo_minijuego = "res://minijuego_1.tscn"

	sonidos = SONIDOS_SCRIPT.new()
	sonidos.name = "Sonidos"
	add_child(sonidos)

	tex_canasta_base_activa = textura_canasta_base if textura_canasta_base else _generar_textura_canasta_base()
	tex_canasta_tela_activa = textura_canasta_tela if textura_canasta_tela else _generar_textura_canasta_tela()
	tex_fruta_activa = textura_fruta if textura_fruta else _generar_textura_fruta()

	_configurar_personajes()
	_construir_interfaz()
	_actualizar_hud()
	_actualizar_barra_progreso(false)

	# Generamos un par de canastas iniciales visibles (empezando con entregas honestas)
	_crear_canasta(820.0, false)
	_crear_canasta(820.0 + ESPACIO_CANASTAS, false)
	honestas_seguidas = 2
	distancia_hasta_canasta = ESPACIO_CANASTAS
	update()


func _configurar_personajes():
	capa_efectos = Node2D.new()
	capa_efectos.name = "CapaEfectos"
	capa_efectos.z_index = 45
	add_child(capa_efectos)

	jugador = get_node("player_atl")
	jugador.puedo_moverme = false
	jugador.set_physics_process(false)
	jugador.set_process_unhandled_input(false)
	jugador.position = ATL_POS
	jugador.scale = Vector2(0.58, 0.58)
	jugador.z_index = 20
	anim_atl = jugador.get_node_or_null("Sprite/AnimationPlayer")
	if anim_atl and anim_atl.has_animation("derecha"):
		# Pose inicial mirando a la derecha, congelada hasta que el jugador inicie
		anim_atl.play("derecha")
		anim_atl.seek(0.0, true)
		anim_atl.stop(false)

	mapache = get_node("Mapache")
	sprite_mapache_normal = mapache.get_node("Mapache")
	sprite_mapache_normal.position = Vector2.ZERO
	var col_mapache = mapache.get_node_or_null("CollisionShape2D")
	if col_mapache:
		col_mapache.position = Vector2.ZERO
		col_mapache.disabled = true
	var anim_mapache = mapache.get_node_or_null("Mapache/AnimationPlayer")
	if anim_mapache:
		anim_mapache.stop()
	sprite_mapache_normal.frame = 12
	mapache.scale = Vector2(0.42, 0.42)
	mapache.position = MAPACHE_POS
	mapache.z_index = 20

	sprite_mapache_golpeado = Sprite.new()
	sprite_mapache_golpeado.name = "MapacheGolpeado"
	sprite_mapache_golpeado.texture = MAPACHE_GOLPEADO_TEXTURE
	sprite_mapache_golpeado.visible = false
	mapache.add_child(sprite_mapache_golpeado)

	# Fruta que sostiene el mapache al esconderla
	fruta_en_mano = Sprite.new()
	fruta_en_mano.texture = tex_fruta_activa
	fruta_en_mano.scale = Vector2(3.6, 3.6)
	fruta_en_mano.position = Vector2(-58, -18)
	fruta_en_mano.visible = false
	fruta_en_mano.z_index = 25
	mapache.add_child(fruta_en_mano)

	# Alerta visual cuando intenta robar
	alerta_robo = Label.new()
	alerta_robo.text = "¡ROBO!"
	alerta_robo.add_font_override("font", _crear_fuente(14))
	alerta_robo.add_color_override("font_color", Color(1.0, 0.90, 0.22))
	alerta_robo.rect_position = Vector2(MAPACHE_POS.x - 42, MAPACHE_POS.y - 96)
	alerta_robo.visible = false
	capa_efectos.add_child(alerta_robo)


func _unhandled_input(event):
	if estado == "esperando":
		var iniciar = false
		if event is InputEventKey and event.pressed and not event.echo:
			iniciar = true
		elif event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
			iniciar = true
		if iniciar:
			get_tree().set_input_as_handled()
			_iniciar_juego()
		return

	if estado != "jugando" and estado != "golpe_final":
		return

	var golpe = false
	if event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_SPACE:
		golpe = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		golpe = true

	if golpe:
		get_tree().set_input_as_handled()
		_procesar_accion_golpe()


func _iniciar_juego():
	estado = "jugando"
	if panel_inicio:
		panel_inicio.visible = false
	if anim_atl and anim_atl.has_animation("derecha"):
		anim_atl.play("derecha")
	sonidos.reproducir_entrega_ok()


func _process(delta):
	_actualizar_frutas_volando(delta)
	_actualizar_ramas_volando(delta)
	_actualizar_textos_flotantes(delta)

	if estado == "esperando":
		if etiqueta_iniciar:
			etiqueta_iniciar.modulate.a = 0.55 + 0.45 * abs(sin(OS.get_ticks_msec() * 0.005))
		return

	if estado == "perdido" or estado == "completado":
		return

	if estado == "volando":
		_actualizar_vuelo_mapache(delta)
		return

	if estado == "golpe_final":
		alerta_robo.visible = true
		alerta_robo.text = "¡GOLPE FINAL!"
		alerta_robo.rect_position = Vector2(
			MAPACHE_POS.x - 84,
			MAPACHE_POS.y - 100 + sin(OS.get_ticks_msec() * 0.015) * 6.0
		)
		return

	tiempo_gracia_doble_clic = max(0.0, tiempo_gracia_doble_clic - delta)

	# 1. Scroll del fondo y avance de canastas
	var factor_velocidad = velocidad_actual / VELOCIDAD_BASE
	scroll_fondo += velocidad_actual * delta
	distancia_hasta_canasta -= velocidad_actual * delta
	if distancia_hasta_canasta <= 0.0:
		var ultima_x = 1120.0
		if not canastas.empty():
			ultima_x = max(ultima_x, canastas[canastas.size() - 1]["nodo"].position.x + ESPACIO_CANASTAS)
		_crear_canasta(ultima_x, _decidir_si_roba())
		distancia_hasta_canasta = ESPACIO_CANASTAS

	# 2. Animación de Atl corriendo a la derecha
	if anim_atl and anim_atl.has_animation("derecha"):
		anim_atl.playback_speed = clamp(factor_velocidad, 1.0, 2.2)
		if not anim_atl.is_playing():
			anim_atl.play("derecha")

	# 3. Animación del Mapache (golpeado, robando o caminando de perfil derecho)
	if tiempo_mapache_golpeado > 0.0:
		tiempo_mapache_golpeado = max(0.0, tiempo_mapache_golpeado - delta)
		if tiempo_mapache_golpeado == 0.0:
			sprite_mapache_golpeado.visible = false
			sprite_mapache_normal.visible = true
			mapache.position = MAPACHE_POS
			mapache.scale = Vector2(0.42, 0.42)
	else:
		_animar_mapache_perfil(delta, factor_velocidad)

	# 4. Actualizar canastas y detectar llegadas al mapache
	_actualizar_canastas(delta)

	# 5. Ventana de reacción si el mapache está guardándose una fruta
	if canasta_robo_activa != null:
		tiempo_robo_restante -= delta
		alerta_robo.visible = true
		alerta_robo.text = "¡ESTÁ ROBANDO!"
		alerta_robo.rect_position = Vector2(
			MAPACHE_POS.x - 90,
			MAPACHE_POS.y - 98 + sin(OS.get_ticks_msec() * 0.025) * 5.0
		)
		fruta_en_mano.visible = true
		if tiempo_robo_restante <= 0.0:
			_robo_escapado()
	else:
		alerta_robo.visible = false
		fruta_en_mano.visible = false

	update()


func _animar_mapache_perfil(delta, factor_velocidad):
	var robando = canasta_robo_activa != null
	var intervalo = (0.09 if robando else 0.14) / clamp(factor_velocidad, 1.0, 2.1)
	tiempo_anim_mapache += delta
	if tiempo_anim_mapache >= intervalo:
		tiempo_anim_mapache = 0.0
		indice_frame_mapache = (indice_frame_mapache + 1) % 4
		if robando:
			sprite_mapache_normal.frame = frames_robo[indice_frame_mapache]
		else:
			sprite_mapache_normal.frame = frames_caminata[indice_frame_mapache]

	mapache.scale = Vector2(0.42, 0.42)
	mapache.position = MAPACHE_POS


func _decidir_si_roba():
	# Al menos 1 entrega honesta tras cada robo y máximo 9 seguidas -> ~1 robo cada 6 canastas aprox.
	if honestas_seguidas < MIN_HONESTAS_ENTRE_ROBOS:
		honestas_seguidas += 1
		return false
	if honestas_seguidas >= MAX_HONESTAS_SEGUIDAS:
		honestas_seguidas = 0
		return true
	if aleatorio.randf() < PROBABILIDAD_ROBO:
		honestas_seguidas = 0
		return true
	honestas_seguidas += 1
	return false


func _crear_canasta(pos_x, va_a_robar):
	var dest = DESTINATARIOS[aleatorio.randi_range(0, DESTINATARIOS.size() - 1)]
	var contenedor = Node2D.new()
	contenedor.position = Vector2(pos_x, CANASTA_Y)
	contenedor.z_index = 15

	# Capa 1: Base de la canasta (colores naturales, sin teñir)
	var sprite_base = Sprite.new()
	sprite_base.name = "Base"
	sprite_base.texture = tex_canasta_base_activa
	sprite_base.scale = Vector2(1.45, 1.45)
	contenedor.add_child(sprite_base)

	# Capa 2: Tela/listón blanco tintado por código según el animal destinatario
	var sprite_tela = Sprite.new()
	sprite_tela.name = "Tela"
	sprite_tela.texture = tex_canasta_tela_activa
	sprite_tela.scale = Vector2(1.45, 1.45)
	sprite_tela.modulate = dest["color"]
	contenedor.add_child(sprite_tela)

	# Fruta dentro de la canasta (aparece cuando se entrega correctamente o se recupera)
	var sprite_fruta = Sprite.new()
	sprite_fruta.name = "Fruta"
	sprite_fruta.texture = tex_fruta_activa
	sprite_fruta.position = Vector2(0, -18)
	sprite_fruta.scale = Vector2(1.35, 1.35)
	sprite_fruta.visible = false
	contenedor.add_child(sprite_fruta)

	# Etiqueta del animal destinatario debajo de la canasta
	var etiqueta = Label.new()
	etiqueta.text = dest["nombre"]
	etiqueta.align = Label.ALIGN_CENTER
	etiqueta.rect_position = Vector2(-55, 34)
	etiqueta.rect_size = Vector2(110, 20)
	etiqueta.add_font_override("font", _crear_fuente(9))
	etiqueta.add_color_override("font_color", dest["color"].lightened(0.35))
	contenedor.add_child(etiqueta)

	add_child(contenedor)
	canastas.append({
		"nodo": contenedor,
		"fruta": sprite_fruta,
		"va_a_robar": va_a_robar,
		"estado": "pendiente", # pendiente, entregada, robando, recuperada, robada
		"destinatario": dest["nombre"],
		"color": dest["color"]
	})


func _actualizar_canastas(delta):
	var i = canastas.size() - 1
	while i >= 0:
		var c = canastas[i]
		var nodo = c["nodo"]
		nodo.position.x -= velocidad_actual * delta

		if c["estado"] == "pendiente" and nodo.position.x <= ZONA_ACCION_X:
			if c["va_a_robar"] and canasta_robo_activa == null:
				c["estado"] = "robando"
				canasta_robo_activa = c
				duracion_robo_actual = clamp(1.22 - float(robos_detenidos) * 0.07, 0.62, 1.22)
				tiempo_robo_restante = duracion_robo_actual
				_mostrar_mensaje_estado("¡Se guarda la fruta de %s! ¡Golpea!" % c["destinatario"], Color(1.0, 0.88, 0.30))
			else:
				# Entrega honesta
				c["estado"] = "entregada"
				_lanzar_fruta_visual(MAPACHE_POS + Vector2(22, -8), nodo.position + Vector2(0, -18), c["fruta"], 0.20)
				sonidos.reproducir_entrega_ok()
				_crear_texto_flotante("¡Bien!", nodo.position + Vector2(-18, -52), Color(0.55, 1.0, 0.62))

		if nodo.position.x < -120.0:
			if canasta_robo_activa == c:
				_robo_escapado()
			nodo.queue_free()
			canastas.remove(i)
		i -= 1


func _procesar_accion_golpe():
	_animar_ramazo()

	if estado == "golpe_final":
		_ejecutar_golpe_final()
		return

	if canasta_robo_activa != null:
		# ¡Acierto! Detuvo el robo a tiempo
		var c = canasta_robo_activa
		canasta_robo_activa = null
		c["estado"] = "recuperada"
		fruta_en_mano.visible = false
		alerta_robo.visible = false
		tiempo_gracia_doble_clic = 0.42

		sonidos.reproducir_golpe()
		sonidos.reproducir_acierto()

		_golpear_visual_mapache()
		_lanzar_fruta_visual(MAPACHE_POS + Vector2(-10, -18), c["nodo"].position + Vector2(0, -18), c["fruta"], 0.22)
		_crear_texto_flotante("¡DEVUELTA!", c["nodo"].position + Vector2(-46, -62), Color(1.0, 0.94, 0.35))

		robos_detenidos += 1
		velocidad_actual = min(VELOCIDAD_MAX, VELOCIDAD_BASE + float(robos_detenidos) * INCREMENTO_VELOCIDAD)
		_actualizar_hud()
		_actualizar_barra_progreso(true)

		if robos_detenidos >= ROBOS_PARA_GANAR:
			_iniciar_golpe_final()
		else:
			_mostrar_mensaje_estado("¡Bien! ¡Ahora va más rápido!", Color(0.58, 1.0, 0.65))
	else:
		# Si acaba de acertar hace menos de 0.42s, ignoramos doble toque accidental
		if tiempo_gracia_doble_clic > 0.0:
			return
		# Golpe equivocado (cuando no estaba robando)
		sonidos.reproducir_error()
		_crear_texto_flotante("¡No robó!", ATL_POS + Vector2(-24, -78), Color(1.0, 0.48, 0.48))
		_perder_vida("¡Ojo! Solo golpea cuando se guarde la fruta.")


func _robo_escapado():
	if canasta_robo_activa == null:
		return
	var c = canasta_robo_activa
	canasta_robo_activa = null
	c["estado"] = "robada"
	fruta_en_mano.visible = false
	alerta_robo.visible = false
	sonidos.reproducir_error()
	_crear_texto_flotante("¡Se la llevó!", c["nodo"].position + Vector2(-50, -60), Color(1.0, 0.45, 0.45))
	_perder_vida("¡Se te pasó la fruta de %s!" % c["destinatario"])


func _perder_vida(razon):
	vidas = max(0, vidas - 1)
	_actualizar_hud()
	_mostrar_mensaje_estado(razon, Color(1.0, 0.52, 0.52))
	if vidas <= 0:
		estado = "perdido"
		if anim_atl and anim_atl.has_animation("derecha"):
			anim_atl.play("derecha")
			anim_atl.seek(0.0, true)
			anim_atl.stop(false)
		sonidos.reproducir_derrota()
		_mostrar_mensaje_estado("¡Se robaron demasiadas frutas!", Color(1.0, 0.45, 0.45))
		_mostrar_pantalla_perdiste()


func _iniciar_golpe_final():
	estado = "golpe_final"
	canasta_robo_activa = null
	fruta_en_mano.visible = false
	if anim_atl and anim_atl.has_animation("derecha"):
		anim_atl.play("derecha")
		anim_atl.seek(0.0, true)
		anim_atl.stop(false)
	sprite_mapache_normal.visible = false
	sprite_mapache_golpeado.visible = true
	mapache.position = MAPACHE_POS
	mapache.scale = Vector2(0.42, 0.42)
	_mostrar_mensaje_estado("¡Último golpe! Presiona Espacio o Clic", Color(1.0, 0.92, 0.35))
	etiqueta_controles.text = "¡Espacio o Clic para lanzarlo!"


func _ejecutar_golpe_final():
	estado = "volando"
	alerta_robo.visible = false
	sonidos.reproducir_golpe()
	sonidos.reproducir_victoria()
	velocidad_vuelo_mapache = Vector2(460.0, -580.0)
	_crear_texto_flotante("¡BOOM!", MAPACHE_POS + Vector2(-20, -65), Color(1.0, 0.94, 0.42))
	_mostrar_mensaje_estado("¡El mapache salió volando!", Color(1.0, 0.92, 0.42))
	etiqueta_controles.text = "¡Pedidos a salvo! Regresa a la tienda..."

	variables.minijuego_1_ganado = true
	variables.fragmentos_obtenidos = max(1, variables.fragmentos_obtenidos)

	yield(get_tree().create_timer(2.5), "timeout")
	if is_inside_tree():
		estado = "completado"
		get_tree().change_scene("res://fruteria.tscn")


func _actualizar_vuelo_mapache(delta):
	mapache.position += velocidad_vuelo_mapache * delta
	mapache.rotation += 13.0 * delta
	mapache.scale = mapache.scale.linear_interpolate(Vector2(0.06, 0.06), delta * 1.4)


func _golpear_visual_mapache():
	sprite_mapache_normal.visible = false
	sprite_mapache_golpeado.visible = true
	tiempo_mapache_golpeado = 0.28
	mapache.position = Vector2(MAPACHE_POS.x + 12.0, MAPACHE_POS.y - 12.0)
	mapache.scale = Vector2(0.45, 0.45)


func _animar_ramazo():
	# Lanza una rama rotando desde Atl hacia el mapache
	var s = Sprite.new()
	s.texture = RAMA_TEXTURE
	s.position = ATL_POS + Vector2(28.0, -4.0)
	s.scale = Vector2(1.5, 1.5)
	s.z_index = 36
	add_child(s)
	ramas_volando.append({
		"sprite": s,
		"origen": s.position,
		"destino": MAPACHE_POS + Vector2(-6.0, -8.0),
		"t": 0.0,
		"dur": 0.15
	})

	# Pequeño impulso hacia adelante de Atl al lanzar
	if tween_atl_golpe and tween_atl_golpe.is_valid():
		tween_atl_golpe.kill()
	tween_atl_golpe = create_tween()
	tween_atl_golpe.tween_property(jugador, "position:x", ATL_POS.x + 22.0, 0.07)
	tween_atl_golpe.tween_property(jugador, "position:x", ATL_POS.x, 0.14)


func _actualizar_ramas_volando(delta):
	var i = ramas_volando.size() - 1
	while i >= 0:
		var r = ramas_volando[i]
		r["t"] += delta
		var p = clamp(r["t"] / r["dur"], 0.0, 1.0)
		var pos = r["origen"].linear_interpolate(r["destino"], p)
		pos.y -= sin(p * PI) * 26.0
		r["sprite"].position = pos
		r["sprite"].rotation += 22.0 * delta
		if p >= 1.0:
			r["sprite"].queue_free()
			ramas_volando.remove(i)
		i -= 1


func _lanzar_fruta_visual(origen, destino, sprite_objetivo, duracion):
	var s = Sprite.new()
	s.texture = tex_fruta_activa
	s.position = origen
	s.scale = Vector2(1.45, 1.45)
	s.z_index = 35
	add_child(s)
	frutas_volando.append({
		"sprite": s,
		"origen": origen,
		"destino": destino,
		"objetivo": sprite_objetivo,
		"t": 0.0,
		"dur": duracion
	})


func _actualizar_frutas_volando(delta):
	var i = frutas_volando.size() - 1
	while i >= 0:
		var f = frutas_volando[i]
		f["t"] += delta
		var p = clamp(f["t"] / f["dur"], 0.0, 1.0)
		var pos = f["origen"].linear_interpolate(f["destino"], p)
		pos.y -= sin(p * PI) * 44.0
		f["sprite"].position = pos
		f["sprite"].rotation += 8.0 * delta
		if p >= 1.0:
			if is_instance_valid(f["objetivo"]):
				f["objetivo"].visible = true
			f["sprite"].queue_free()
			frutas_volando.remove(i)
		i -= 1


func _crear_texto_flotante(texto, pos, color):
	var lbl = Label.new()
	lbl.text = texto
	lbl.rect_position = pos
	lbl.add_font_override("font", _crear_fuente(11))
	lbl.add_color_override("font_color", color)
	capa_efectos.add_child(lbl)
	textos_flotantes.append({"nodo": lbl, "vida": 0.75})


func _actualizar_textos_flotantes(delta):
	var i = textos_flotantes.size() - 1
	while i >= 0:
		var item = textos_flotantes[i]
		item["vida"] -= delta
		item["nodo"].rect_position.y -= 36.0 * delta
		item["nodo"].modulate.a = clamp(item["vida"] / 0.75, 0.0, 1.0)
		if item["vida"] <= 0.0:
			item["nodo"].queue_free()
			textos_flotantes.remove(i)
		i -= 1


func _mostrar_mensaje_estado(texto, color):
	if etiqueta_estado:
		etiqueta_estado.text = texto
		etiqueta_estado.add_color_override("font_color", color)


func _crear_fuente(tamano):
	var fuente = DynamicFont.new()
	fuente.font_data = FUENTE_HUD
	fuente.size = tamano
	fuente.outline_size = 2
	fuente.outline_color = Color(0.05, 0.05, 0.08, 0.92)
	return fuente


func _crear_estilo_panel(color_fondo, color_borde, margen_x = 12, margen_y = 8):
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = color_fondo
	estilo.border_color = color_borde
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = margen_x
	estilo.content_margin_right = margen_x
	estilo.content_margin_top = margen_y
	estilo.content_margin_bottom = margen_y
	return estilo


func _construir_interfaz():
	capa_hud = CanvasLayer.new()
	capa_hud.layer = 10
	add_child(capa_hud)

	var fuente_titulo = _crear_fuente(11)
	var fuente_estado = _crear_fuente(11)
	var fuente_pequena = _crear_fuente(9)

	# Panel superior izquierdo: 3 corazones de Atl
	var panel_atl = PanelContainer.new()
	panel_atl.rect_position = Vector2(18, 14)
	panel_atl.rect_min_size = Vector2(215, 0)
	panel_atl.add_stylebox_override(
		"panel",
		_crear_estilo_panel(Color(0.07, 0.11, 0.17, 0.84), Color(0.38, 0.74, 0.96, 0.92))
	)
	capa_hud.add_child(panel_atl)

	var vbox_atl = VBoxContainer.new()
	vbox_atl.add_constant_override("separation", 6)
	panel_atl.add_child(vbox_atl)

	var cab_atl = HBoxContainer.new()
	vbox_atl.add_child(cab_atl)

	var titulo_atl = Label.new()
	titulo_atl.text = "ATL (TÚ)"
	titulo_atl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo_atl.add_font_override("font", fuente_titulo)
	titulo_atl.add_color_override("font_color", Color(0.62, 0.90, 1.0))
	cab_atl.add_child(titulo_atl)

	etiqueta_vidas_valor = Label.new()
	etiqueta_vidas_valor.align = Label.ALIGN_RIGHT
	etiqueta_vidas_valor.add_font_override("font", fuente_titulo)
	etiqueta_vidas_valor.add_color_override("font_color", Color(1, 1, 1))
	cab_atl.add_child(etiqueta_vidas_valor)

	contenedor_vidas = HBoxContainer.new()
	contenedor_vidas.add_constant_override("separation", 8)
	vbox_atl.add_child(contenedor_vidas)

	# Panel superior derecho: Robos detenidos y velocidad
	var panel_progreso = PanelContainer.new()
	panel_progreso.rect_position = Vector2(732, 62)
	panel_progreso.rect_min_size = Vector2(274, 0)
	panel_progreso.add_stylebox_override(
		"panel",
		_crear_estilo_panel(Color(0.14, 0.09, 0.06, 0.84), Color(0.95, 0.72, 0.25, 0.92))
	)
	capa_hud.add_child(panel_progreso)

	var vbox_prog = VBoxContainer.new()
	vbox_prog.add_constant_override("separation", 6)
	panel_progreso.add_child(vbox_prog)

	var cab_prog = HBoxContainer.new()
	vbox_prog.add_child(cab_prog)

	etiqueta_progreso = Label.new()
	etiqueta_progreso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiqueta_progreso.add_font_override("font", fuente_pequena)
	etiqueta_progreso.add_color_override("font_color", Color(1.0, 0.92, 0.65))
	cab_prog.add_child(etiqueta_progreso)

	etiqueta_velocidad = Label.new()
	etiqueta_velocidad.align = Label.ALIGN_RIGHT
	etiqueta_velocidad.add_font_override("font", fuente_pequena)
	etiqueta_velocidad.add_color_override("font_color", Color(0.55, 0.95, 0.65))
	cab_prog.add_child(etiqueta_velocidad)

	barra_progreso = ProgressBar.new()
	barra_progreso.min_value = 0.0
	barra_progreso.max_value = float(ROBOS_PARA_GANAR)
	barra_progreso.percent_visible = false
	barra_progreso.rect_min_size = Vector2(246, 16)
	var estilo_fondo = StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.12, 0.12, 0.16, 0.95)
	estilo_fondo.set_corner_radius_all(5)
	estilo_barra_progreso = StyleBoxFlat.new()
	estilo_barra_progreso.bg_color = Color(0.30, 0.82, 0.45)
	estilo_barra_progreso.set_corner_radius_all(5)
	barra_progreso.add_stylebox_override("bg", estilo_fondo)
	barra_progreso.add_stylebox_override("fg", estilo_barra_progreso)
	vbox_prog.add_child(barra_progreso)

	# Panel superior central: estado e instrucciones
	var panel_centro = PanelContainer.new()
	panel_centro.rect_position = Vector2(250, 14)
	panel_centro.rect_min_size = Vector2(465, 0)
	panel_centro.add_stylebox_override(
		"panel",
		_crear_estilo_panel(Color(0.08, 0.08, 0.12, 0.84), Color(1.0, 0.86, 0.42, 0.9), 14, 8)
	)
	capa_hud.add_child(panel_centro)

	var vbox_centro = VBoxContainer.new()
	vbox_centro.add_constant_override("separation", 6)
	panel_centro.add_child(vbox_centro)

	etiqueta_estado = Label.new()
	etiqueta_estado.align = Label.ALIGN_CENTER
	etiqueta_estado.autowrap = true
	etiqueta_estado.text = "¡Vigila al mapache repartidor!"
	etiqueta_estado.add_font_override("font", fuente_estado)
	etiqueta_estado.add_color_override("font_color", Color(1, 1, 1))
	vbox_centro.add_child(etiqueta_estado)

	etiqueta_controles = Label.new()
	etiqueta_controles.align = Label.ALIGN_CENTER
	etiqueta_controles.text = "Espacio o Clic cuando se guarde una fruta"
	etiqueta_controles.add_font_override("font", fuente_pequena)
	etiqueta_controles.add_color_override("font_color", Color(0.84, 0.88, 0.94))
	vbox_centro.add_child(etiqueta_controles)

	# Panel de instrucciones inicial (mantiene el juego congelado hasta presionar una tecla o clic)
	panel_inicio = PanelContainer.new()
	panel_inicio.rect_position = Vector2(182, 168)
	panel_inicio.rect_min_size = Vector2(660, 0)
	panel_inicio.add_stylebox_override(
		"panel",
		_crear_estilo_panel(Color(0.06, 0.09, 0.14, 0.92), Color(1.0, 0.84, 0.34, 0.95), 22, 18)
	)
	capa_hud.add_child(panel_inicio)

	var vbox_inicio = VBoxContainer.new()
	vbox_inicio.add_constant_override("separation", 14)
	panel_inicio.add_child(vbox_inicio)

	var titulo_inicio = Label.new()
	titulo_inicio.text = "¡VIGILA EL REPARTO DE FRUTA!"
	titulo_inicio.align = Label.ALIGN_CENTER
	titulo_inicio.add_font_override("font", _crear_fuente(15))
	titulo_inicio.add_color_override("font_color", Color(1.0, 0.90, 0.42))
	vbox_inicio.add_child(titulo_inicio)

	var texto_reglas = Label.new()
	texto_reglas.text = "El mapache está repartiendo fruta\n¡QUE NO SE LA ROBE!\npresiona ESPACIO o CLIC para \n HACER QUE LA DEVUELVA.\n\n¡Cuidado! No lo golpees si NO ESTÁ ROBANDO."
	texto_reglas.align = Label.ALIGN_CENTER
	texto_reglas.autowrap = true
	texto_reglas.add_font_override("font", _crear_fuente(10))
	texto_reglas.add_color_override("font_color", Color(0.94, 0.96, 1.0))
	vbox_inicio.add_child(texto_reglas)

	etiqueta_iniciar = Label.new()
	etiqueta_iniciar.text = "[ Presiona cualquier tecla o clic para empezar ]"
	etiqueta_iniciar.align = Label.ALIGN_CENTER
	etiqueta_iniciar.add_font_override("font", _crear_fuente(11))
	etiqueta_iniciar.add_color_override("font_color", Color(0.55, 0.95, 0.68))
	vbox_inicio.add_child(etiqueta_iniciar)


func _actualizar_hud():
	etiqueta_vidas_valor.text = "%d/%d" % [vidas, MAX_VIDAS]
	if contenedor_vidas:
		for hijo in contenedor_vidas.get_children():
			hijo.queue_free()
		for i in range(MAX_VIDAS):
			var corazon = TextureRect.new()
			corazon.texture = VIDA_TEXTURE if i < vidas else VIDA_PERDIDA_TEXTURE
			corazon.rect_min_size = Vector2(28, 28)
			corazon.expand = true
			corazon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			contenedor_vidas.add_child(corazon)

	etiqueta_progreso.text = "ROBOS: %d/%d" % [robos_detenidos, ROBOS_PARA_GANAR]
	etiqueta_velocidad.text = "VEL x%.1f" % (velocidad_actual / VELOCIDAD_BASE)


func _actualizar_barra_progreso(animar):
	if animar:
		if tween_barra and tween_barra.is_valid():
			tween_barra.kill()
		tween_barra = create_tween()
		tween_barra.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween_barra.tween_property(barra_progreso, "value", float(robos_detenidos), 0.2)
	else:
		barra_progreso.value = float(robos_detenidos)


func _mostrar_pantalla_perdiste():
	if pantalla_perdiste:
		return
	pantalla_perdiste = PERDISTE_SCENE.instance()
	add_child(pantalla_perdiste)
	var boton = pantalla_perdiste.get_node_or_null("ColorRect/VBoxContainer/btn_retry")
	if boton:
		boton.connect("pressed", self, "_reintentar_desde_pantalla")


func _reintentar_desde_pantalla():
	get_tree().reload_current_scene()


func _draw():
	# Si el usuario asignó un fondo personalizado en el Inspector, lo repetimos en scroll horizontal
	if textura_fondo:
		var ancho = 1024.0
		var offset_x = fmod(scroll_fondo, ancho)
		draw_texture_rect(textura_fondo, Rect2(-offset_x, 0, ancho, 600), false)
		draw_texture_rect(textura_fondo, Rect2(ancho - offset_x, 0, ancho, 600), false)
		return

	# Fondo ilustrado de la aldea de Corian en scroll parallax horizontal
	draw_rect(Rect2(0, 0, 1024, 300), Color(0.55, 0.82, 0.96)) # Cielo cálido
	draw_circle(Vector2(890, 92), 42.0, Color(1.0, 0.94, 0.62)) # Sol

	# Montañas lejanas de Durango (parallax lento)
	var off_mont = fmod(scroll_fondo * 0.15, 512.0)
	for k in range(-1, 4):
		var bx = k * 512.0 - off_mont
		draw_polygon(
			PoolVector2Array([Vector2(bx, 300), Vector2(bx + 170, 165), Vector2(bx + 360, 300)]),
			PoolColorArray([Color(0.36, 0.57, 0.52)])
		)
		draw_polygon(
			PoolVector2Array([Vector2(bx + 210, 300), Vector2(bx + 390, 185), Vector2(bx + 540, 300)]),
			PoolColorArray([Color(0.30, 0.50, 0.46)])
		)

	# Pasto de fondo
	draw_rect(Rect2(0, 290, 1024, 90), Color(0.36, 0.67, 0.34))

	# Casitas de adobe con techo de paja y pinos (parallax medio)
	var off_casas = fmod(scroll_fondo * 0.45, 360.0)
	for k in range(-1, 5):
		var cx = k * 360.0 - off_casas
		# Pino
		draw_rect(Rect2(cx + 28, 280, 14, 32), Color(0.45, 0.28, 0.16))
		draw_polygon(
			PoolVector2Array([Vector2(cx + 35, 200), Vector2(cx + 4, 284), Vector2(cx + 66, 284)]),
			PoolColorArray([Color(0.18, 0.46, 0.24)])
		)
		# Casa de adobe
		draw_rect(Rect2(cx + 125, 232, 130, 86), Color(0.84, 0.69, 0.52))
		draw_rect(Rect2(cx + 175, 272, 28, 46), Color(0.42, 0.25, 0.14)) # Puerta
		draw_rect(Rect2(cx + 140, 255, 22, 20), Color(0.28, 0.42, 0.52)) # Ventana
		# Techo de paja
		draw_polygon(
			PoolVector2Array([Vector2(cx + 112, 236), Vector2(cx + 190, 188), Vector2(cx + 268, 236)]),
			PoolColorArray([Color(0.76, 0.58, 0.26)])
		)

	# Camino principal de tierra (velocidad 1:1 con las canastas)
	draw_rect(Rect2(0, 355, 1024, 185), Color(0.77, 0.62, 0.43))
	draw_rect(Rect2(0, 355, 1024, 8), Color(0.64, 0.50, 0.33))
	draw_rect(Rect2(0, 532, 1024, 68), Color(0.32, 0.60, 0.28)) # Pasto inferior

	var off_camino = fmod(scroll_fondo, 128.0)
	for k in range(-1, 10):
		var rx = k * 128.0 - off_camino
		draw_rect(Rect2(rx + 18, 412, 26, 6), Color(0.68, 0.53, 0.35))
		draw_rect(Rect2(rx + 74, 492, 18, 5), Color(0.68, 0.53, 0.35))
		draw_rect(Rect2(rx + 42, 558, 12, 8), Color(0.24, 0.50, 0.22))


# --- Generadores pixel-art por defecto (reemplazables desde el Inspector) ---

func _generar_textura_canasta_base():
	var img = Image.new()
	img.create(32, 32, false, Image.FORMAT_RGBA8)
	img.lock()
	var borde = Color(0.32, 0.18, 0.08)
	var mimbre_a = Color(0.74, 0.52, 0.26)
	var mimbre_b = Color(0.60, 0.39, 0.18)
	var interior = Color(0.45, 0.27, 0.12)

	# Borde superior e interior de la canasta
	for y in range(11, 29):
		var margen = 3 + int((y - 11) * 0.22)
		for x in range(margen, 32 - margen):
			if y == 11 or y == 28 or x == margen or x == 31 - margen:
				img.set_pixel(x, y, borde)
			elif y <= 14:
				img.set_pixel(x, y, interior)
			else:
				var trama = ((x / 2) + (y / 2)) % 2 == 0
				img.set_pixel(x, y, mimbre_a if trama else mimbre_b)
	img.unlock()
	var tex = ImageTexture.new()
	tex.create_from_image(img, 0) # Sin filtro (pixel art nítido)
	return tex


func _generar_textura_canasta_tela():
	# Mantelito/banderín en blanco/gris claro para teñir limpiamente con modulate
	var img = Image.new()
	img.create(32, 32, false, Image.FORMAT_RGBA8)
	img.lock()
	var claro = Color(1.0, 1.0, 1.0)
	var sombra = Color(0.82, 0.82, 0.82)
	var borde = Color(0.55, 0.55, 0.55)

	for y in range(13, 24):
		var ancho = 10 - int(abs(y - 13) * 0.55)
		for x in range(16 - ancho, 16 + ancho):
			if y == 13 or y == 23 or x == 16 - ancho or x == 15 + ancho:
				img.set_pixel(x, y, borde)
			elif (x + y) % 3 == 0:
				img.set_pixel(x, y, sombra)
			else:
				img.set_pixel(x, y, claro)
	img.unlock()
	var tex = ImageTexture.new()
	tex.create_from_image(img, 0)
	return tex


func _generar_textura_fruta():
	var img = Image.new()
	img.create(20, 20, false, Image.FORMAT_RGBA8)
	img.lock()
	var centro = Vector2(10, 11)
	for y in range(20):
		for x in range(20):
			var d = Vector2(x, y).distance_to(centro)
			if d <= 6.2:
				if d > 5.0:
					img.set_pixel(x, y, Color(0.45, 0.08, 0.08))
				elif x < 9 and y < 10:
					img.set_pixel(x, y, Color(1.0, 0.56, 0.42)) # Brillo
				else:
					img.set_pixel(x, y, Color(0.92, 0.22, 0.18)) # Manzana/fruta roja
	# Tallito y hoja verde
	img.set_pixel(10, 4, Color(0.40, 0.24, 0.10))
	img.set_pixel(10, 3, Color(0.40, 0.24, 0.10))
	img.set_pixel(11, 3, Color(0.24, 0.76, 0.28))
	img.set_pixel(12, 2, Color(0.24, 0.76, 0.28))
	img.set_pixel(12, 3, Color(0.18, 0.62, 0.22))
	img.unlock()
	var tex = ImageTexture.new()
	tex.create_from_image(img, 0)
	return tex
