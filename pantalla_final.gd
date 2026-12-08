extends Control

const TEMA_1 = preload("res://ui/tema1_interfaz.tres")
const FUENTE_PIXEL = preload("res://dialogues/PressStart2P-Regular.ttf")
const AMBIENTE_SCRIPT = preload("res://AmbienteAnimado.gd")
const TEXTURAS_FRAGMENTOS = [
	preload("res://assets/estrella_fragmento1.png"),
	preload("res://assets/estrella_fragmento2.png"),
	preload("res://assets/estrella_fragmento3.png"),
	preload("res://assets/estrella_fragmento4.png")
]


func _ready():
	anchor_right = 1.0
	anchor_bottom = 1.0

	if variables and variables.sonidos_ui:
		variables.sonidos_ui.reproducir_templo_completo()

	# Fondo nocturno cálido
	var fondo = ColorRect.new()
	fondo.anchor_right = 1.0
	fondo.anchor_bottom = 1.0
	fondo.color = Color(0.06, 0.09, 0.14, 1.0)
	add_child(fondo)

	# Partículas doradas y mariposas suaves
	var ambiente = AMBIENTE_SCRIPT.new()
	ambiente.configurar("pueblo_soleado")
	add_child(ambiente)

	# Medallón completo de la estrella ensamblado en la parte superior
	var estrella = Node2D.new()
	estrella.position = Vector2(512, 125)
	estrella.modulate.a = 0.0
	add_child(estrella)

	var s = 1.15
	var offsets = [
		Vector2(-24.0 * s, -23.5 * s),
		Vector2(24.0 * s, -23.5 * s),
		Vector2(-24.0 * s, 23.5 * s),
		Vector2(24.5 * s, 23.5 * s)
	]
	for i in range(4):
		var sp = Sprite.new()
		sp.texture = TEXTURAS_FRAGMENTOS[i]
		sp.position = offsets[i]
		sp.scale = Vector2(s, s)
		estrella.add_child(sp)

	var tw_est = get_tree().create_tween()
	tw_est.tween_property(estrella, "modulate:a", 1.0, 0.9)
	var tw_flote = get_tree().create_tween().set_loops()
	tw_flote.tween_property(estrella, "position:y", 117.0, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_flote.tween_property(estrella, "position:y", 129.0, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Tarjeta central con el mensaje final
	var panel = PanelContainer.new()
	panel.rect_position = Vector2(142, 215)
	panel.rect_min_size = Vector2(740, 325)
	panel.modulate.a = 0.0
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = Color(0.09, 0.12, 0.18, 0.92)
	estilo.border_color = Color(0.95, 0.84, 0.45, 0.92)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(16)
	estilo.content_margin_left = 36
	estilo.content_margin_right = 36
	estilo.content_margin_top = 28
	estilo.content_margin_bottom = 26
	panel.add_stylebox_override("panel", estilo)
	add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.add_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGN_CENTER
	panel.add_child(vbox)

	var titulo = Label.new()
	titulo.text = "¡FIN DE LA AVENTURA!"
	titulo.align = Label.ALIGN_CENTER
	titulo.add_font_override("font", _crear_fuente(20))
	titulo.add_color_override("font_color", Color(0.98, 0.88, 0.48))
	vbox.add_child(titulo)

	var subtitulo = Label.new()
	subtitulo.text = "Corian: Las sombras de Atl"
	subtitulo.align = Label.ALIGN_CENTER
	subtitulo.add_font_override("font", _crear_fuente(11))
	subtitulo.add_color_override("font_color", Color(0.58, 0.92, 1.0))
	vbox.add_child(subtitulo)

	var reflexion = Label.new()
	reflexion.text = "Atl regresó a casa con su mamá habiendo aprendido una gran lección:\n\n\"Cada acción pequeña deja una gran sombra.\nLa honestidad, el respeto y compartir construyen una mejor comunidad.\""
	reflexion.align = Label.ALIGN_CENTER
	reflexion.autowrap = true
	reflexion.add_color_override("font_color", Color(0.95, 0.96, 0.98))
	vbox.add_child(reflexion)

	var gracias = Label.new()
	gracias.text = "¡Gracias por jugar!"
	gracias.align = Label.ALIGN_CENTER
	gracias.add_font_override("font", _crear_fuente(11))
	gracias.add_color_override("font_color", Color(0.65, 0.96, 0.72))
	vbox.add_child(gracias)

	var centro_btn = CenterContainer.new()
	vbox.add_child(centro_btn)

	var btn_menu = Button.new()
	btn_menu.text = "Volver al Menú"
	btn_menu.theme = TEMA_1
	btn_menu.rect_min_size = Vector2(260, 44)
	btn_menu.connect("pressed", self, "_on_volver_menu")
	centro_btn.add_child(btn_menu)

	var tw_panel = get_tree().create_tween()
	tw_panel.tween_property(panel, "modulate:a", 1.0, 0.85).set_delay(0.25)


func _crear_fuente(tamano):
	var f = DynamicFont.new()
	f.font_data = FUENTE_PIXEL
	f.size = tamano
	f.outline_size = 2
	f.outline_color = Color(0.03, 0.04, 0.07, 0.95)
	return f


func _on_volver_menu():
	variables.reiniciar_partida()
	get_tree().change_scene("res://MenuInicio.tscn")
