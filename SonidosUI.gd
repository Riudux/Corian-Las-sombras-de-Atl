extends Node

# Generador liviano de sonidos de UI (botones) y voces por personaje para diálogos.
# 100% en memoria con AudioStreamSample (compatible con Godot 3.5 y exportación HTML5).

const MIX_RATE = 22050
const NUM_REPRODUCTORES = 6

var _reproductores = []
var _indice_reproductor = 0
var _rng = RandomNumberGenerator.new()
var _ultimo_blip_ms = 0
var _ultimo_hover_ms = 0

var _sfx_boton_hover
var _sfx_boton_clic
var _sfx_dialogo_avanzar
var _sfx_fragmento
var _sfx_templo_completo
var _voces_personajes = {}


func _ready():
	pause_mode = Node.PAUSE_MODE_PROCESS
	_rng.randomize()

	for i in range(NUM_REPRODUCTORES):
		var player = AudioStreamPlayer.new()
		player.pause_mode = Node.PAUSE_MODE_PROCESS
		add_child(player)
		_reproductores.append(player)

	# Sonidos de interfaz
	_sfx_boton_hover = _crear_tono(680.0, 720.0, 0.030, "suave", 0.24)
	_sfx_boton_clic = _crear_secuencia([
		{"freq": 520.0, "dur": 0.028, "onda": "suave", "vol": 0.36},
		{"freq": 780.0, "dur": 0.042, "onda": "brillante", "vol": 0.34}
	])
	_sfx_dialogo_avanzar = _crear_tono(600.0, 760.0, 0.045, "suave", 0.28)

	# Campanada mágica ascendente al encajar un fragmento en el altar
	_sfx_fragmento = _crear_secuencia([
		{"freq": 523.3, "dur": 0.09, "onda": "calida", "vol": 0.36},
		{"freq": 659.3, "dur": 0.09, "onda": "brillante", "vol": 0.40},
		{"freq": 784.0, "dur": 0.11, "onda": "brillante", "vol": 0.44},
		{"freq": 1046.5, "dur": 0.30, "onda": "brillante", "vol": 0.48}
	])

	# Acorde celestial al completar todos los fragmentos del templo
	_sfx_templo_completo = _crear_secuencia([
		{"freq": 523.3, "dur": 0.10, "onda": "calida", "vol": 0.40},
		{"freq": 659.3, "dur": 0.10, "onda": "brillante", "vol": 0.44},
		{"freq": 784.0, "dur": 0.10, "onda": "brillante", "vol": 0.46},
		{"freq": 1046.5, "dur": 0.14, "onda": "brillante", "vol": 0.50},
		{"freq": 1318.5, "dur": 0.42, "onda": "brillante", "vol": 0.52}
	])

	# Voces distintas por personaje (estilo retro cálido)
	_voces_personajes = {
		"atl": _crear_tono(520.0, 555.0, 0.050, "juvenil", 0.34),
		"mama": _crear_tono(365.0, 385.0, 0.058, "calida", 0.34),
		"tepache": _crear_tono(225.0, 210.0, 0.068, "grave", 0.38),
		"charra": _crear_tono(760.0, 930.0, 0.046, "ave", 0.30),
		"mapache": _crear_tono(305.0, 275.0, 0.052, "traviesa", 0.32),
		"ardilla": _crear_tono(840.0, 960.0, 0.036, "juvenil", 0.28),
		"tortuga": _crear_tono(190.0, 180.0, 0.075, "grave", 0.36),
		"zorro": _crear_tono(410.0, 445.0, 0.048, "calida", 0.32),
		"default": _crear_tono(440.0, 460.0, 0.042, "suave", 0.26)
	}

	# Conectar automáticamente todos los botones actuales y futuros en cualquier escena
	get_tree().connect("node_added", self, "_on_node_added")
	_conectar_botones_recursivo(get_tree().get_root())


func _on_node_added(nodo):
	if nodo is BaseButton:
		_conectar_boton(nodo)


func _conectar_botones_recursivo(nodo):
	if nodo is BaseButton:
		_conectar_boton(nodo)
	for hijo in nodo.get_children():
		_conectar_botones_recursivo(hijo)


func _conectar_boton(boton: BaseButton):
	if not is_instance_valid(boton):
		return
	if not boton.is_connected("pressed", self, "reproducir_clic"):
		boton.connect("pressed", self, "reproducir_clic")
	if not boton.is_connected("mouse_entered", self, "_on_boton_hover"):
		boton.connect("mouse_entered", self, "_on_boton_hover", [boton])


func _on_boton_hover(boton):
	if is_instance_valid(boton) and not boton.disabled:
		reproducir_hover()


func reproducir_hover():
	var ahora = OS.get_ticks_msec()
	if ahora - _ultimo_hover_ms < 45:
		return
	_ultimo_hover_ms = ahora
	_tocar(_sfx_boton_hover, -10.0, _rng.randf_range(0.97, 1.04))


func reproducir_clic():
	_tocar(_sfx_boton_clic, -6.0, _rng.randf_range(0.98, 1.03))


func reproducir_avanzar_dialogo():
	_tocar(_sfx_dialogo_avanzar, -9.0, _rng.randf_range(0.98, 1.04))


func reproducir_fragmento_encajado():
	_tocar(_sfx_fragmento, -5.0, 1.0)


func reproducir_templo_completo():
	_tocar(_sfx_templo_completo, -4.0, 1.0)


func reproducir_voz(personaje: String, letra: String):
	if letra in [" ", "\n", "\t", ".", ",", "!", "?", "¡", "¿", ":", ";", "-", "\"", "'"]:
		return

	var ahora = OS.get_ticks_msec()
	if ahora - _ultimo_blip_ms < 58:
		return
	_ultimo_blip_ms = ahora

	var clave = _normalizar_personaje(personaje)
	var stream = _voces_personajes.get(clave, _voces_personajes["default"])
	var pitch = 1.0
	match clave:
		"atl":
			pitch = _rng.randf_range(0.94, 1.09)
		"mama":
			pitch = _rng.randf_range(0.95, 1.05)
		"tepache":
			pitch = _rng.randf_range(0.96, 1.04)
		"charra":
			pitch = _rng.randf_range(0.93, 1.12)
		"mapache":
			pitch = _rng.randf_range(0.92, 1.08)
		_:
			pitch = _rng.randf_range(0.96, 1.05)

	_tocar(stream, -9.0, pitch)


func _normalizar_personaje(nombre: String) -> String:
	var n = nombre.strip_edges().to_lower()
	if "atl" in n:
		return "atl"
	if "mam" in n:
		return "mama"
	if "tepache" in n or "venado" in n:
		return "tepache"
	if "charra" in n:
		return "charra"
	if "mapache" in n:
		return "mapache"
	if "ardilla" in n:
		return "ardilla"
	if "tortuga" in n:
		return "tortuga"
	if "zorro" in n:
		return "zorro"
	return "default"


func _tocar(stream, volumen_db = -6.0, pitch = 1.0):
	if not stream or _reproductores.empty():
		return
	var player = _reproductores[_indice_reproductor]
	_indice_reproductor = (_indice_reproductor + 1) % _reproductores.size()
	player.stop()
	player.stream = stream
	player.volume_db = volumen_db
	player.pitch_scale = pitch
	player.play()


func _crear_tono(freq_inicio: float, freq_fin: float, dur: float, tipo: String, vol: float) -> AudioStreamSample:
	var muestras = int(dur * MIX_RATE)
	var bytes = PoolByteArray()
	bytes.resize(muestras * 2)
	var fase = 0.0

	for i in range(muestras):
		var t = float(i) / float(max(1, muestras))
		var freq = lerp(freq_inicio, freq_fin, t)
		fase += TAU * freq / MIX_RATE
		var muestra = _muestra_onda(fase, tipo)
		var env = _envolvente(t)
		var val = int(clamp(muestra * env * vol, -1.0, 1.0) * 32767.0)
		bytes[i * 2] = val & 0xFF
		bytes[i * 2 + 1] = (val >> 8) & 0xFF

	return _empaquetar_pcm(bytes)


func _crear_secuencia(notas: Array) -> AudioStreamSample:
	var total = 0
	for n in notas:
		total += int(float(n["dur"]) * MIX_RATE)

	var bytes = PoolByteArray()
	bytes.resize(total * 2)
	var offset = 0

	for n in notas:
		var freq = float(n["freq"])
		var dur = float(n["dur"])
		var tipo = String(n["onda"])
		var vol = float(n["vol"])
		var muestras = int(dur * MIX_RATE)
		var fase = 0.0
		for i in range(muestras):
			var t = float(i) / float(max(1, muestras))
			fase += TAU * freq / MIX_RATE
			var muestra = _muestra_onda(fase, tipo)
			var env = _envolvente(t)
			var val = int(clamp(muestra * env * vol, -1.0, 1.0) * 32767.0)
			var idx = (offset + i) * 2
			bytes[idx] = val & 0xFF
			bytes[idx + 1] = (val >> 8) & 0xFF
		offset += muestras

	return _empaquetar_pcm(bytes)


func _muestra_onda(fase: float, tipo: String) -> float:
	match tipo:
		"juvenil":
			# Triángulo suave mezclado con seno: claro y amigable
			var tri = (2.0 / PI) * asin(sin(fase))
			return 0.65 * tri + 0.35 * sin(fase)
		"calida":
			# Seno con segundo armónico suave
			return 0.78 * sin(fase) + 0.22 * sin(fase * 2.0)
		"grave":
			# Tono profundo y redondeado (venado tranquilo)
			return 0.72 * sin(fase) + 0.20 * sin(fase * 2.0) + 0.08 * sin(fase * 3.0)
		"ave":
			# Tono agudo cantarín (Charra Pinta)
			return 0.80 * sin(fase) + 0.20 * sin(fase * 2.5)
		"traviesa":
			# Ligeramente nasal/retro (Mapache)
			var sq = 1.0 if sin(fase) >= 0.0 else -1.0
			return 0.55 * sin(fase) + 0.45 * sq
		"brillante":
			return 0.70 * sin(fase) + 0.30 * sin(fase * 2.0)
		_:
			return sin(fase)


func _envolvente(t: float) -> float:
	var ataque = clamp(t / 0.12, 0.0, 1.0)
	var caida = pow(max(0.0, 1.0 - t), 1.35)
	return ataque * caida


func _empaquetar_pcm(bytes: PoolByteArray) -> AudioStreamSample:
	var sample = AudioStreamSample.new()
	sample.format = AudioStreamSample.FORMAT_16_BITS
	sample.mix_rate = MIX_RATE
	sample.stereo = false
	sample.data = bytes
	return sample
