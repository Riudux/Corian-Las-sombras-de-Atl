extends Node
var posicion_entrada = "a"

# Progreso narrativo local del MVP. No depende del backend.
var tamales_disponibles: int = 5
var tamales_comidos: int = 0
var comio_tamal: bool = false
var madre_llamo: bool = false
var quiere_comer_tamal: bool = false
var escape_desbloqueado: bool = false
var dialogo_inicio_visto: bool = false
var dialogo_cocina_visto: bool = false
var dialogo_reclamo_visto: bool = false
var tentacion_tamal_vista: bool = false
var dialogo_interior_templo_visto: bool = false
var dialogo_templo_soleado_visto: bool = false
var tiene_fragmento_templo: bool = false
var fragmento_incrustado: bool = false

# Contadores de fragmentos (los recuperados vs. los ya puestos en el altar)
var fragmentos_obtenidos: int = 0
var fragmentos_colocados: int = 0

# Progreso de la Aldea (Corian) y Minijuegos
var hablo_con_tepache: bool = false
var dialogo_charra_victoria_visto: bool = false
var dialogo_tepache_lago_visto: bool = false
var dialogo_tepache_victoria_visto: bool = false
var evento_minijuego_3_visto: bool = false
var portal_completado: bool = false
var minijuego_1_ganado: bool = false
var minijuego_2_ganado: bool = false
var minijuego_3_ganado: bool = false

# Para que perdiste.tscn sepa exactamente qué minijuego recargar
var ultimo_minijuego: String = ""
var sonido_habilitado: bool = true

const SONIDOS_UI_SCRIPT = preload("res://SonidosUI.gd")

# Nodos del HUD global
var hud_layer: CanvasLayer
var fondo_contador: ColorRect
var label_fragmentos: Label
var panel_mision: PanelContainer
var label_mision_titulo: Label
var label_mision: Label
var mision_actual: String = ""
var _tween_mision
var sonidos_ui


func _ready():
	pause_mode = Node.PAUSE_MODE_PROCESS

	sonidos_ui = SONIDOS_UI_SCRIPT.new()
	sonidos_ui.name = "SonidosUI"
	add_child(sonidos_ui)

	set_sonido_habilitado(sonido_habilitado)
	# Capa superior para que se vea encima de cualquier escena o minijuego
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 100
	add_child(hud_layer)

	# Fondo semitransparente en la esquina superior derecha (pantalla 1024x600)
	fondo_contador = ColorRect.new()
	fondo_contador.rect_position = Vector2(760, 18)
	fondo_contador.rect_size = Vector2(240, 36)
	fondo_contador.color = Color(0, 0, 0, 0.45)
	fondo_contador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(fondo_contador)

	label_fragmentos = Label.new()
	label_fragmentos.rect_position = Vector2(760, 18)
	label_fragmentos.rect_size = Vector2(240, 36)
	label_fragmentos.align = Label.ALIGN_CENTER
	label_fragmentos.valign = Label.VALIGN_CENTER
	label_fragmentos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_fragmentos.add_color_override("font_color", Color(1, 1, 1))
	hud_layer.add_child(label_fragmentos)

	_construir_burbuja_mision()


func _construir_burbuja_mision():
	panel_mision = PanelContainer.new()
	panel_mision.rect_position = Vector2(18, 18)
	panel_mision.rect_min_size = Vector2(220, 0)
	panel_mision.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_mision.visible = false

	var estilo = StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.10, 0.14, 0.72)
	estilo.border_color = Color(0.95, 0.85, 0.55, 0.75)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(14)
	estilo.content_margin_left = 14
	estilo.content_margin_right = 16
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 8
	panel_mision.add_stylebox_override("panel", estilo)
	hud_layer.add_child(panel_mision)

	var vbox = VBoxContainer.new()
	vbox.add_constant_override("separation", 2)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_mision.add_child(vbox)

	label_mision_titulo = Label.new()
	label_mision_titulo.text = "Misión"
	label_mision_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_mision_titulo.add_color_override("font_color", Color(0.98, 0.86, 0.48))
	vbox.add_child(label_mision_titulo)

	label_mision = Label.new()
	label_mision.rect_min_size = Vector2(190, 0)
	label_mision.autowrap = true
	label_mision.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_mision.add_color_override("font_color", Color(1, 1, 1))
	vbox.add_child(label_mision)


func _obtener_escena_actual() -> String:
	var escena = get_tree().current_scene
	if not escena:
		return ""
	if escena.filename != "":
		return escena.filename.get_file().get_basename().to_lower()
	return escena.name.to_lower()


func _obtener_mision_por_estado(escena_id: String) -> String:
	if escena_id == "" or "menu" in escena_id or "minijuego" in escena_id or "perdiste" in escena_id or "example" in escena_id or "pantalla_final" in escena_id:
		return ""

	if escena_id in ["habitacion_atl1", "sala_atl1", "cocina_atl1"]:
		if not dialogo_inicio_visto and escena_id == "habitacion_atl1":
			return ""
		if not comio_tamal:
			if dialogo_cocina_visto and escena_id == "cocina_atl1":
				return "Cuida los tamales..."
			return "Ve a la cocina"
		if not escape_desbloqueado:
			return "Vuelve a tu habitación"
		if escena_id == "habitacion_atl1":
			return "Busca cómo salir"
		return "Escapa de casa"

	if escena_id in ["parte_trasera", "bosque"]:
		if portal_completado and escena_id == "bosque":
			return "Habla con tu mamá"
		return "Aléjate hacia el bosque"

	if escena_id == "templo_en_ruinas":
		if portal_completado:
			return "Baja al bosque a buscar a mamá"
		return "Refúgiate en el templo"

	if escena_id == "interior_templo":
		if not dialogo_interior_templo_visto:
			return ""
		if fragmento_incrustado:
			return "Sal del templo"
		return "Explora el interior del templo"

	if escena_id == "templo_en_ruinas_soleado":
		if not dialogo_templo_soleado_visto:
			return ""
		if not hablo_con_tepache:
			return "Habla con el venado"
		if fragmentos_obtenidos > fragmentos_colocados:
			return "Deposita el fragmento en el templo"
		if fragmentos_colocados >= 1 and not minijuego_2_ganado:
			return "Ayuda a Tepache en el lago"
		if minijuego_2_ganado and not dialogo_tepache_victoria_visto:
			return ""
		if fragmentos_colocados >= 2 and not minijuego_3_ganado:
			return "Ve al pueblo, algo ocurre"
		if fragmentos_colocados < 3:
			return "Explora el pueblo"
		return ""

	if escena_id == "fruteria":
		if not minijuego_1_ganado:
			return "Habla con la Charra Pinta"
		if not dialogo_charra_victoria_visto:
			return ""
		if fragmentos_obtenidos > fragmentos_colocados:
			return "Lleva el fragmento al templo"
		return "Vuelve al pueblo"

	if escena_id == "pueblo":
		if fragmentos_obtenidos > fragmentos_colocados:
			return "Lleva el fragmento al templo"
		if fragmentos_colocados >= 2 and not minijuego_3_ganado:
			return "Persigue al mapache"
		if fragmentos_colocados >= 1 and not minijuego_2_ganado:
			return "Habla con Tepache cerca del templo"
		if fragmentos_colocados < 3:
			return "Explora el pueblo"
		return ""

	if escena_id == "interior_templo_final":
		if fragmentos_colocados >= 3:
			return ""
		if fragmentos_obtenidos > fragmentos_colocados:
			return "Deposita el fragmento en el altar"
		return "Sal del templo"

	return ""


func _actualizar_burbuja_mision(escena_id: String):
	var texto_mision = _obtener_mision_por_estado(escena_id)
	if texto_mision == "":
		panel_mision.visible = false
		mision_actual = ""
		return

	if texto_mision != mision_actual:
		mision_actual = texto_mision
		label_mision.text = texto_mision
		panel_mision.visible = true
		if _tween_mision and _tween_mision.is_valid():
			_tween_mision.kill()
		panel_mision.modulate.a = 0.0
		_tween_mision = get_tree().create_tween()
		_tween_mision.tween_property(panel_mision, "modulate:a", 1.0, 0.25)
	elif not panel_mision.visible:
		panel_mision.visible = true


func _process(_delta):
	# Mantiene sincronizado el conteo en cuanto ganas cualquier minijuego
	var ganados = int(minijuego_1_ganado) + int(minijuego_2_ganado) + int(minijuego_3_ganado)
	if ganados > fragmentos_obtenidos:
		fragmentos_obtenidos = ganados

	var escena_id = _obtener_escena_actual()

	# Contador de fragmentos oculto del HUD
	fondo_contador.visible = false
	label_fragmentos.visible = false

	_actualizar_burbuja_mision(escena_id)


func set_sonido_habilitado(habilitado: bool):
	sonido_habilitado = habilitado
	var master_idx = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, not sonido_habilitado)


func reiniciar_partida():
	posicion_entrada = "a"
	tamales_disponibles = 5
	tamales_comidos = 0
	comio_tamal = false
	madre_llamo = false
	quiere_comer_tamal = false
	escape_desbloqueado = false
	dialogo_inicio_visto = false
	dialogo_cocina_visto = false
	dialogo_reclamo_visto = false
	tentacion_tamal_vista = false
	dialogo_interior_templo_visto = false
	dialogo_templo_soleado_visto = false
	tiene_fragmento_templo = false
	fragmento_incrustado = false
	fragmentos_obtenidos = 0
	fragmentos_colocados = 0
	hablo_con_tepache = false
	dialogo_charra_victoria_visto = false
	dialogo_tepache_lago_visto = false
	dialogo_tepache_victoria_visto = false
	evento_minijuego_3_visto = false
	portal_completado = false
	minijuego_1_ganado = false
	minijuego_2_ganado = false
	minijuego_3_ganado = false
	ultimo_minijuego = ""
