extends Control

const TEMA_1 = preload("res://ui/tema1_interfaz.tres")
const FUENTE_PIXEL = preload("res://dialogues/PressStart2P-Regular.ttf")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")

# Rutas a las escenas principales (se pueden asignar desde el Inspector)
export(String, FILE, "*.tscn") var escena_juego = "res://escenas/IntroduccionHistoria.tscn"
export(String, FILE, "*.tscn") var escena_creditos = "res://escenas/Creditos.tscn"

# Referencias a nodos mediante onready
onready var btn_jugar = $CanvasLayer/BtnJugar
onready var btn_instrucciones = $CanvasLayer/BtnInstrucciones
onready var btn_creditos = $CanvasLayer/BtnCreditos

onready var musica_fondo = get_node_or_null("MusicaFondo")
onready var panel_instrucciones = get_node_or_null("CanvasLayer/PanelInstrucciones")


func _ready():
	# 1. Configuración responsive de pantalla completa
	anchor_right = 1.0
	anchor_bottom = 1.0

	if not musica_fondo:
		musica_fondo = get_node_or_null("AudioStreamPlayer")

	# 2. Construir el panel emergente de instrucciones si no existe en la escena
	if not panel_instrucciones:
		_construir_panel_instrucciones()

	# 3. Conectar señales de los botones por código
	btn_jugar.connect("pressed", self, "_on_BtnJugar_pressed")
	btn_instrucciones.connect("pressed", self, "_on_BtnInstrucciones_pressed")
	btn_creditos.connect("pressed", self, "_on_BtnCreditos_pressed")

	# 4. Animaciones de ambiente, fondo, logo y botones
	_iniciar_animaciones_menu()

	# 5. Intentar reproducir música
	reproducir_musica()


func _iniciar_animaciones_menu():
	var capa = $CanvasLayer

	# Partículas doradas, hojas y mariposas sobre el fondo
	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("pueblo_soleado")
	ambiente.z_index = 1
	capa.add_child(ambiente)
	capa.move_child(ambiente, 1)

	# Respiración suave del fondo (efecto Ken Burns)
	var fondo = capa.get_node_or_null("fondo")
	if fondo:
		var escala_base = fondo.scale
		var tween_fondo = get_tree().create_tween().set_loops()
		tween_fondo.tween_property(fondo, "scale", escala_base * 1.035, 6.0)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween_fondo.tween_property(fondo, "scale", escala_base, 6.0)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Entrada y flotación continua del logo
	var logo = capa.get_node_or_null("Logo")
	if logo:
		var pos_base = logo.position
		var esc_logo = logo.scale
		logo.modulate.a = 0.0
		logo.scale = esc_logo * 0.85
		var tween_in = get_tree().create_tween().set_parallel(true)
		tween_in.tween_property(logo, "modulate:a", 1.0, 0.7)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween_in.tween_property(logo, "scale", esc_logo, 0.7)\
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		var tween_flote = get_tree().create_tween().set_loops()
		tween_flote.tween_property(logo, "position:y", pos_base.y - 8.0, 2.2)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween_flote.tween_property(logo, "position:y", pos_base.y + 4.0, 2.2)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		var tween_rot = get_tree().create_tween().set_loops()
		tween_rot.tween_property(logo, "rotation_degrees", 1.5, 3.1)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween_rot.tween_property(logo, "rotation_degrees", -1.5, 3.1)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Entrada escalonada y efecto hover elástico en los botones
	var botones = [btn_creditos, btn_instrucciones, btn_jugar]
	for i in range(botones.size()):
		var b = botones[i]
		if not b:
			continue
		b.rect_pivot_offset = b.rect_size * 0.5
		var y_orig = b.rect_position.y
		b.rect_position.y = y_orig + 26.0
		b.modulate.a = 0.0
		var tw = get_tree().create_tween().set_parallel(true)
		tw.tween_property(b, "rect_position:y", y_orig, 0.45)\
			.set_delay(0.15 + i * 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", 1.0, 0.35)\
			.set_delay(0.15 + i * 0.12)
		b.connect("mouse_entered", self, "_on_boton_menu_hover", [b, true])
		b.connect("mouse_exited", self, "_on_boton_menu_hover", [b, false])


func _on_boton_menu_hover(boton: Button, encima: bool):
	if not is_instance_valid(boton):
		return
	boton.rect_pivot_offset = boton.rect_size * 0.5
	var objetivo = Vector2(1.06, 1.06) if encima else Vector2.ONE
	var tw = get_tree().create_tween()
	tw.tween_property(boton, "rect_scale", objetivo, 0.14)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _construir_panel_instrucciones():
	var overlay = Control.new()
	overlay.name = "PanelInstrucciones"
	overlay.anchor_right = 1.0
	overlay.anchor_bottom = 1.0
	overlay.visible = false
	$CanvasLayer.add_child(overlay)
	panel_instrucciones = overlay

	var fondo_oscuro = ColorRect.new()
	fondo_oscuro.anchor_right = 1.0
	fondo_oscuro.anchor_bottom = 1.0
	fondo_oscuro.color = Color(0.03, 0.04, 0.08, 0.72)
	overlay.add_child(fondo_oscuro)

	var centro = CenterContainer.new()
	centro.anchor_right = 1.0
	centro.anchor_bottom = 1.0
	overlay.add_child(centro)

	var tarjeta = PanelContainer.new()
	tarjeta.rect_min_size = Vector2(720, 440)
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.10, 0.14, 0.96)
	estilo.border_color = Color(0.95, 0.85, 0.55, 0.92)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(14)
	estilo.content_margin_left = 32
	estilo.content_margin_right = 32
	estilo.content_margin_top = 24
	estilo.content_margin_bottom = 24
	tarjeta.add_stylebox_override("panel", estilo)
	centro.add_child(tarjeta)

	var vbox = VBoxContainer.new()
	vbox.add_constant_override("separation", 14)
	tarjeta.add_child(vbox)

	var titulo = Label.new()
	titulo.text = "INSTRUCCIONES"
	titulo.align = Label.ALIGN_CENTER
	var fuente_titulo = DynamicFont.new()
	fuente_titulo.font_data = FUENTE_PIXEL
	fuente_titulo.size = 18
	titulo.add_font_override("font", fuente_titulo)
	titulo.add_color_override("font_color", Color(0.98, 0.88, 0.52))
	vbox.add_child(titulo)

	var secciones = [
		["Mover a Atl", "Usa las Flechas, las teclas WASD o haz clic en el suelo hacia donde quieras caminar."],
		["Interactuar y diálogos", "Acércate o haz clic sobre personajes y objetos clave. Avanza los diálogos con clic, Espacio o Enter."],
		["Minijuegos", "Usa Espacio o clic para lanzar ramas, y Flechas / A-D (o clic) para cambiar de carril y esquivar."],
		["Objetivo", "Sigue la burbuja de Misión en la esquina superior izquierda y los indicadores para ayudar a Corian y volver a casa."],
		["Pausa y sonido", "Presiona ESC en cualquier momento para pausar el juego o activar/desactivar el sonido."]
	]

	var fuente_sub = DynamicFont.new()
	fuente_sub.font_data = FUENTE_PIXEL
	fuente_sub.size = 10

	for sec in secciones:
		var bloque = VBoxContainer.new()
		bloque.add_constant_override("separation", 3)
		vbox.add_child(bloque)

		var sub = Label.new()
		sub.text = sec[0]
		sub.add_font_override("font", fuente_sub)
		sub.add_color_override("font_color", Color(0.62, 0.90, 1.0))
		bloque.add_child(sub)

		var desc = Label.new()
		desc.text = sec[1]
		desc.autowrap = true
		desc.add_color_override("font_color", Color(0.95, 0.95, 0.97))
		bloque.add_child(desc)

	var centro_btn = CenterContainer.new()
	vbox.add_child(centro_btn)

	var btn_cerrar = Button.new()
	btn_cerrar.text = "Cerrar"
	btn_cerrar.theme = TEMA_1
	btn_cerrar.rect_min_size = Vector2(220, 42)
	btn_cerrar.connect("pressed", self, "_on_BtnCerrarInstrucciones_pressed")
	centro_btn.add_child(btn_cerrar)


func _input(event):
	# Si el jugador da un clic en cualquier parte, activamos el audio si el navegador lo bloqueó
	if event is InputEventMouseButton and event.pressed:
		reproducir_musica()
	if event.is_action_pressed("ui_cancel") and panel_instrucciones and panel_instrucciones.visible:
		_on_BtnCerrarInstrucciones_pressed()


func reproducir_musica():
	if musica_fondo and musica_fondo.stream and not musica_fondo.playing:
		musica_fondo.play()


# --- FUNCIONES DE LOS BOTONES ---

func _on_BtnJugar_pressed():
	# Transición a la primera escena del juego (o la intro de Atl)
	if escena_juego != "":
		get_tree().change_scene(escena_juego)
	else:
		print("ADVERTENCIA: Asigna la escena del juego en el Inspector")


func _on_BtnInstrucciones_pressed():
	if panel_instrucciones:
		panel_instrucciones.visible = true
		panel_instrucciones.modulate.a = 0.0
		var tw = get_tree().create_tween()
		tw.tween_property(panel_instrucciones, "modulate:a", 1.0, 0.22)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_BtnCerrarInstrucciones_pressed():
	if panel_instrucciones and panel_instrucciones.visible:
		var tw = get_tree().create_tween()
		tw.tween_property(panel_instrucciones, "modulate:a", 0.0, 0.18)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		yield(tw, "finished")
		if is_instance_valid(panel_instrucciones):
			panel_instrucciones.visible = false


func _on_BtnCreditos_pressed():
	if escena_creditos != "":
		get_tree().change_scene(escena_creditos)


func _on_BtnSalir_pressed():
	# Solo funcionará si lo ejecutan en PC/Escritorio
	get_tree().quit()
