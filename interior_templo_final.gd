extends Node2D

const ESCENA_EXTERIOR = "res://templo_en_ruinas_soleado.tscn"
const ESCENA_PORTAL_LLUVIA = "res://templo_en_ruinas.tscn"
const INDICADOR_SCENE = preload("res://IndicadorObjetivo.tscn")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")
const DIALOGO_PORTAL = preload("res://dialogues/portal_regreso.tres")
const TEXTURAS_FRAGMENTOS = [
	preload("res://assets/estrella_fragmento1.png"),
	preload("res://assets/estrella_fragmento2.png"),
	preload("res://assets/estrella_fragmento3.png"),
	preload("res://assets/estrella_fragmento4.png")
]
const ESCALA_MEDALLON = 0.85

var jugador = null
var altar = null
var salida = null
var indicador = null
var etiqueta_mensaje = null
var salida_lista = false
var cambiando_escena = false
var final_activado = false
var fragmentos_dibujados = 0

func _ready():
	jugador = find_node("player_atl", true, false)
	altar = find_node("AltarFragmentos", true, false)
	if not altar:
		altar = find_node("CentroTemplo", true, false)
	salida = find_node("SalidaExterior", true, false)

	etiqueta_mensaje = Label.new()
	etiqueta_mensaje.rect_position = Vector2(212, 35)
	etiqueta_mensaje.rect_size = Vector2(600, 70)
	etiqueta_mensaje.align = Label.ALIGN_CENTER
	etiqueta_mensaje.autowrap = true
	add_child(etiqueta_mensaje)

	if altar:
		if altar is Area2D:
			altar.monitoring = true
			if not altar.is_connected("body_entered", self, "_on_altar_body_entered"):
				altar.connect("body_entered", self, "_on_altar_body_entered")
		# Dibuja los fragmentos que YA habían sido puestos en visitas anteriores
		_actualizar_visual_altar()

	if salida and salida is Area2D:
		salida.monitoring = true
		if not salida.is_connected("body_entered", self, "_on_salida_body_entered"):
			salida.connect("body_entered", self, "_on_salida_body_entered")

	indicador = INDICADOR_SCENE.instance()
	add_child(indicador)

	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("templo_magico")
	add_child(ambiente)
	yield(get_tree().create_timer(0.3), "timeout")
	_actualizar_indicador()


func _actualizar_indicador():
	if not indicador or final_activado:
		return
	if variables.fragmentos_obtenidos > variables.fragmentos_colocados and altar:
		indicador.senalar(altar.global_position + Vector2(115, -10), "Altar")
	elif salida:
		var col = salida.get_node_or_null("colision_salida_interior_templo")
		var pos_s = col.global_position if col else salida.global_position
		indicador.senalar(pos_s + Vector2(115, -10), "Salida")


func _process(_delta):
	if final_activado or cambiando_escena or not jugador:
		return

	# 1. Al acercarse al altar del centro, coloca los fragmentos que traiga Atl
	if altar and jugador.global_position.distance_to(altar.global_position) < 75.0:
		_colocar_fragmentos_en_altar()

	# 2. Control de la escalera de salida
	if salida:
		var col_s = salida.get_node_or_null("colision_salida_interior_templo")
		var pos_s = col_s.global_position if col_s else salida.global_position
		var dist_escalera = jugador.global_position.distance_to(pos_s)
		if not salida_lista and dist_escalera > 75.0:
			salida_lista = true
		elif salida_lista and dist_escalera < 55.0:
			_salir_por_escalera()


func _on_altar_body_entered(body):
	if body == jugador or body.name == "player_atl":
		_colocar_fragmentos_en_altar()


func _on_salida_body_entered(body):
	if not salida_lista or final_activado or cambiando_escena:
		return
	if body == jugador or body.name == "player_atl":
		_salir_por_escalera()


func _salir_por_escalera():
	cambiando_escena = true
	if indicador:
		indicador.ocultar()
	variables.posicion_entrada = "interior_templo"
	get_tree().change_scene(ESCENA_EXTERIOR)


func _colocar_fragmentos_en_altar():
	# Si Atl trae fragmentos nuevos sin colocar, los pone en el centro del altar
	if variables.fragmentos_obtenidos > variables.fragmentos_colocados:
		variables.fragmentos_colocados = min(3, variables.fragmentos_obtenidos)
		_actualizar_visual_altar()
		_actualizar_indicador()
		if variables and variables.sonidos_ui:
			if variables.fragmentos_colocados >= 3:
				variables.sonidos_ui.reproducir_templo_completo()
			else:
				variables.sonidos_ui.reproducir_fragmento_encajado()
		if variables.fragmentos_colocados < 3:
			etiqueta_mensaje.text = "¡Colocaste el fragmento en el centro!\nPuedes salir del templo para continuar tu aventura."

	if variables.fragmentos_colocados >= 3:
		_activar_final()
	elif variables.fragmentos_obtenidos == 0:
		etiqueta_mensaje.text = "El altar aún necesita más fragmentos.\nExplora el pueblo para encontrarlos."


func _actualizar_visual_altar():
	if not altar:
		return
	var s = ESCALA_MEDALLON
	# Los 4 cuadrantes de la estrella (fragmento 1 ya estaba colocado al entrar a Corian)
	var posiciones = [
		Vector2(-24.0 * s, -23.5 * s),
		Vector2(24.0 * s, -23.5 * s),
		Vector2(-24.0 * s, 23.5 * s),
		Vector2(24.5 * s, 23.5 * s)
	]

	# Total visible: fragmento 1 (base) + fragmentos adicionales colocados (1..3)
	var total_visible = min(4, 1 + variables.fragmentos_colocados)
	while fragmentos_dibujados < total_visible:
		var sprite = Sprite.new()
		sprite.name = "FragmentoEstrella_%d" % (fragmentos_dibujados + 1)
		sprite.texture = TEXTURAS_FRAGMENTOS[fragmentos_dibujados]
		sprite.position = posiciones[fragmentos_dibujados]
		sprite.scale = Vector2(s, s)
		altar.add_child(sprite)

		# Animación suave de brillo al colocar un fragmento nuevo
		if fragmentos_dibujados > 0 and fragmentos_dibujados == total_visible - 1:
			sprite.modulate = Color(1.8, 1.8, 1.3, 0.0)
			var tween = get_tree().create_tween()
			tween.tween_property(sprite, "modulate", Color(1.1, 1.1, 1.0, 1.0), 0.45)\
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

		fragmentos_dibujados += 1


func _activar_final():
	if final_activado:
		return
	final_activado = true
	variables.portal_completado = true

	if indicador:
		indicador.ocultar()
	if jugador and "puedo_moverme" in jugador:
		jugador.puedo_moverme = false

	etiqueta_mensaje.text = "¡La Estrella de Corian está completa!"

	# Destello mágico del portal
	var fondo = get_node_or_null("InteriorTemplo")
	if fondo:
		var tw = get_tree().create_tween()
		tw.tween_property(fondo, "modulate", Color(1.75, 1.85, 1.45, 1.0), 0.65).set_trans(Tween.TRANS_SINE)
		tw.tween_property(fondo, "modulate", Color(1.15, 1.2, 1.1, 1.0), 0.65).set_trans(Tween.TRANS_SINE)
		yield(tw, "finished")

	DialogueManager.show_example_dialogue_balloon("start", DIALOGO_PORTAL)
	yield(DialogueManager, "dialogue_finished")

	# Transición luminosa a través del portal hacia el templo lluvioso
	var capa = CanvasLayer.new()
	capa.layer = 130
	var flash = ColorRect.new()
	flash.anchor_right = 1.0
	flash.anchor_bottom = 1.0
	flash.color = Color(0.92, 0.98, 1.0, 0.0)
	capa.add_child(flash)
	add_child(capa)

	var tw_portal = get_tree().create_tween()
	tw_portal.tween_property(flash, "color:a", 1.0, 0.75).set_trans(Tween.TRANS_SINE)
	yield(tw_portal, "finished")

	get_tree().change_scene(ESCENA_PORTAL_LLUVIA)
