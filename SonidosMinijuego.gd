extends Node

# Generador liviano de efectos de sonido en memoria (compatible con Godot 3.5 y HTML5).
# Puedes sobreescribir cualquier sonido asignando un .wav/.ogg desde el Inspector.
export(AudioStream) var sonido_acierto_custom
export(AudioStream) var sonido_entrega_custom
export(AudioStream) var sonido_error_custom
export(AudioStream) var sonido_golpe_custom
export(AudioStream) var sonido_victoria_custom
export(AudioStream) var sonido_derrota_custom

const MIX_RATE = 22050
const NUM_REPRODUCTORES = 4

var _reproductores = []
var _indice_reproductor = 0

var _sfx_acierto
var _sfx_entrega
var _sfx_error
var _sfx_golpe
var _sfx_victoria
var _sfx_derrota


func _ready():
	for i in range(NUM_REPRODUCTORES):
		var player = AudioStreamPlayer.new()
		player.volume_db = -4.0
		add_child(player)
		_reproductores.append(player)

	# Sonido agudo y alegre para aciertos (C6 -> E6)
	_sfx_acierto = _crear_secuencia([
		{"freq": 1046.5, "dur": 0.085, "onda": "brillante", "vol": 0.42},
		{"freq": 1318.5, "dur": 0.145, "onda": "brillante", "vol": 0.45}
	])

	# Ping agudo suave cuando el mapache entrega honestamente
	_sfx_entrega = _crear_secuencia([
		{"freq": 784.0, "dur": 0.055, "onda": "seno", "vol": 0.24},
		{"freq": 987.8, "dur": 0.085, "onda": "seno", "vol": 0.26}
	])

	# Sonido grave y claro para errores (A3 -> Eb3)
	_sfx_error = _crear_secuencia([
		{"freq": 220.0, "dur": 0.12, "onda": "grave", "vol": 0.48},
		{"freq": 155.6, "dur": 0.20, "onda": "grave", "vol": 0.50}
	])

	# Toque rápido de la rama al golpear
	_sfx_golpe = _crear_barrido(420.0, 760.0, 0.075, 0.36)

	# Fanfarria aguda ascendente al ganar (C5 -> E5 -> G5 -> C6)
	_sfx_victoria = _crear_secuencia([
		{"freq": 523.3, "dur": 0.09, "onda": "brillante", "vol": 0.40},
		{"freq": 659.3, "dur": 0.09, "onda": "brillante", "vol": 0.42},
		{"freq": 784.0, "dur": 0.09, "onda": "brillante", "vol": 0.44},
		{"freq": 1046.5, "dur": 0.24, "onda": "brillante", "vol": 0.48}
	])

	# Descenso grave al perder todas las vidas
	_sfx_derrota = _crear_secuencia([
		{"freq": 261.6, "dur": 0.13, "onda": "grave", "vol": 0.45},
		{"freq": 207.7, "dur": 0.13, "onda": "grave", "vol": 0.45},
		{"freq": 146.8, "dur": 0.28, "onda": "grave", "vol": 0.48}
	])


func reproducir_acierto():
	_tocar(sonido_acierto_custom if sonido_acierto_custom else _sfx_acierto)


func reproducir_entrega_ok():
	_tocar(sonido_entrega_custom if sonido_entrega_custom else _sfx_entrega)


func reproducir_error():
	_tocar(sonido_error_custom if sonido_error_custom else _sfx_error)


func reproducir_golpe():
	_tocar(sonido_golpe_custom if sonido_golpe_custom else _sfx_golpe)


func reproducir_victoria():
	_tocar(sonido_victoria_custom if sonido_victoria_custom else _sfx_victoria)


func reproducir_derrota():
	_tocar(sonido_derrota_custom if sonido_derrota_custom else _sfx_derrota)


func _tocar(stream):
	if not stream or _reproductores.empty():
		return
	var player = _reproductores[_indice_reproductor]
	_indice_reproductor = (_indice_reproductor + 1) % _reproductores.size()
	player.stop()
	player.stream = stream
	player.play()


func _crear_secuencia(notas):
	var bytes = PoolByteArray()
	for nota in notas:
		var freq = float(nota["freq"])
		var dur = float(nota["dur"])
		var onda = String(nota["onda"])
		var vol = float(nota["vol"])
		var muestras = int(dur * MIX_RATE)
		for i in range(muestras):
			var t = float(i) / float(MIX_RATE)
			var progreso = float(i) / float(max(1, muestras))
			# Envolvente suave sin clics
			var env = 1.0
			if progreso < 0.06:
				env = progreso / 0.06
			else:
				env = pow(1.0 - (progreso - 0.06) / 0.94, 1.35)

			var fase = TAU * freq * t
			var valor = 0.0
			if onda == "brillante":
				# Mezcla de seno + segundo armónico suave (timbre tipo marimba/campanita)
				valor = sin(fase) * 0.72 + sin(fase * 2.0) * 0.28
			elif onda == "grave":
				# Onda triangular + ligero armónico para sonar grave y claro sin raspar
				var tri = (2.0 / PI) * asin(sin(fase))
				var sq = 1.0 if sin(fase) >= 0.0 else -1.0
				valor = tri * 0.72 + sq * 0.28
			else:
				valor = sin(fase)

			_agregar_muestra_16bit(bytes, valor * env * vol)

	return _empaquetar_sample(bytes)


func _crear_barrido(freq_inicio, freq_fin, dur, vol):
	var bytes = PoolByteArray()
	var muestras = int(dur * MIX_RATE)
	var fase = 0.0
	for i in range(muestras):
		var progreso = float(i) / float(max(1, muestras))
		var freq = lerp(freq_inicio, freq_fin, progreso)
		fase += TAU * freq / float(MIX_RATE)
		var env = sin(progreso * PI)
		var valor = (sin(fase) * 0.7 + sin(fase * 2.0) * 0.3) * env * vol
		_agregar_muestra_16bit(bytes, valor)
	return _empaquetar_sample(bytes)


func _agregar_muestra_16bit(bytes, valor):
	var entero = int(clamp(valor, -1.0, 1.0) * 32767.0)
	if entero < 0:
		entero += 65536
	bytes.append(entero & 0xFF)
	bytes.append((entero >> 8) & 0xFF)


func _empaquetar_sample(bytes):
	var sample = AudioStreamSample.new()
	sample.format = AudioStreamSample.FORMAT_16_BITS
	sample.mix_rate = MIX_RATE
	sample.stereo = false
	sample.loop_mode = AudioStreamSample.LOOP_DISABLED
	sample.data = bytes
	return sample
