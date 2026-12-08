extends CanvasLayer

const TEMA_1 = preload("res://ui/tema1_interfaz.tres")
const TEMA_2 = preload("res://ui/tema2_interfaz.tres")
const FUENTE_PIXEL = preload("res://dialogues/PressStart2P-Regular.ttf")

onready var color_rect = $ColorRect
onready var vbox = $VBoxContainer

var panel_opciones: CenterContainer = null
var btn_sonido: Button = null


func _ready():
	# Empezamos con el menú oculto
	visible = false
	color_rect.visible = false
	vbox.visible = false

	# Conectar botones por código (evitando duplicar si ya está conectado en escena)
	if not $VBoxContainer/btn_reanudar.is_connected("pressed", self, "reanudar_juego"):
		$VBoxContainer/btn_reanudar.connect("pressed", self, "reanudar_juego")
	if not $VBoxContainer/btn_exit.is_connected("pressed", self, "_on_btn_exit_pressed"):
		$VBoxContainer/btn_exit.connect("pressed", self, "_on_btn_exit_pressed")
	if not $VBoxContainer/btn_options.is_connected("pressed", self, "_on_btn_options_pressed"):
		$VBoxContainer/btn_options.connect("pressed", self, "_on_btn_options_pressed")

	_construir_panel_opciones()


func _construir_panel_opciones():
	panel_opciones = CenterContainer.new()
	panel_opciones.name = "PanelOpciones"
	panel_opciones.anchor_right = 1.0
	panel_opciones.anchor_bottom = 1.0
	panel_opciones.visible = false
	add_child(panel_opciones)

	var tarjeta = PanelContainer.new()
	tarjeta.rect_min_size = Vector2(420, 240)
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.10, 0.14, 0.94)
	estilo.border_color = Color(0.95, 0.85, 0.55, 0.90)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(14)
	estilo.content_margin_left = 28
	estilo.content_margin_right = 28
	estilo.content_margin_top = 24
	estilo.content_margin_bottom = 24
	tarjeta.add_stylebox_override("panel", estilo)
	panel_opciones.add_child(tarjeta)

	var cont = VBoxContainer.new()
	cont.add_constant_override("separation", 22)
	cont.alignment = BoxContainer.ALIGN_CENTER
	tarjeta.add_child(cont)

	var titulo = Label.new()
	titulo.text = "OPCIONES"
	titulo.align = Label.ALIGN_CENTER
	var fuente = DynamicFont.new()
	fuente.font_data = FUENTE_PIXEL
	fuente.size = 16
	titulo.add_font_override("font", fuente)
	titulo.add_color_override("font_color", Color(0.98, 0.88, 0.52))
	cont.add_child(titulo)

	btn_sonido = Button.new()
	btn_sonido.rect_min_size = Vector2(320, 44)
	btn_sonido.connect("pressed", self, "_on_btn_sonido_pressed")
	cont.add_child(btn_sonido)
	_actualizar_boton_sonido()

	var btn_volver = Button.new()
	btn_volver.text = "Volver"
	btn_volver.theme = TEMA_2
	btn_volver.rect_min_size = Vector2(320, 44)
	btn_volver.connect("pressed", self, "_on_btn_volver_opciones_pressed")
	cont.add_child(btn_volver)


func _actualizar_boton_sonido():
	if not btn_sonido:
		return
	if variables.sonido_habilitado:
		btn_sonido.text = "Sonido: Activado"
		btn_sonido.theme = TEMA_1
	else:
		btn_sonido.text = "Sonido: Desactivado"
		btn_sonido.theme = TEMA_2


func _input(event):
	if event.is_action_pressed("ui_cancel"): # Tecla Escape por defecto
		if panel_opciones and panel_opciones.visible:
			_on_btn_volver_opciones_pressed()
		elif get_tree().paused:
			reanudar_juego()
		else:
			pausar_juego()


func pausar_juego():
	visible = true
	color_rect.visible = true
	vbox.visible = true
	if panel_opciones:
		panel_opciones.visible = false
	get_tree().paused = true


func reanudar_juego():
	visible = false
	color_rect.visible = false
	vbox.visible = false
	if panel_opciones:
		panel_opciones.visible = false
	get_tree().paused = false


func _on_btn_exit_pressed():
	print("SALIR PRESIONADO")
	get_tree().paused = false
	get_tree().change_scene("res://MenuInicio.tscn")


func _on_btn_options_pressed():
	vbox.visible = false
	_actualizar_boton_sonido()
	if panel_opciones:
		panel_opciones.visible = true


func _on_btn_sonido_pressed():
	variables.set_sonido_habilitado(not variables.sonido_habilitado)
	_actualizar_boton_sonido()


func _on_btn_volver_opciones_pressed():
	if panel_opciones:
		panel_opciones.visible = false
	vbox.visible = true
