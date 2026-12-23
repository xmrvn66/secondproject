class_name Ton
extends Node
## Alle Geräusche werden beim Start berechnet, es gibt keine Tondateien.

const RATE := 22050

var _klaenge := {}
var _spieler: Array[AudioStreamPlayer] = []
var _wind := AudioStreamPlayer.new()
var _naechster := 0
var _zuletzt := {}


func _ready() -> void:
	_klaenge["klack"] = _probe(0.09, func(t: float, _r: float) -> float: return (sin(t * TAU * 640) + sin(t * TAU * 1130) * 0.6) * exp(-t * 60) * 0.6)
	_klaenge["krach"] = _probe(0.7, func(t: float, r: float) -> float: return r * exp(-t * 7) * 0.7 + sin(TAU * (70 * t - 30 * t * t)) * exp(-t * 6) * 0.7, 0.35)
	_klaenge["wumms"] = _probe(1.6, func(t: float, r: float) -> float: return r * exp(-t * 3.5) * 0.7 + sin(TAU * (52 * t - 9 * t * t)) * exp(-t * 2.4), 0.16)
	_klaenge["wusch"] = _probe(0.5, func(t: float, r: float) -> float: return r * sin(PI * minf(t / 0.5, 1.0)) * 1.4, 0.3)
	_klaenge["donner"] = _probe(1.8, func(t: float, r: float) -> float: return r * (exp(-t * 2.2) + exp(-t * 40) * 1.5) * 1.3, 0.12)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_spieler.append(p)
	var w := _probe(3.0, func(_t: float, r: float) -> float: return r * 1.8, 0.07)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = int(3.0 * RATE)
	_wind.stream = w
	_wind.volume_db = -20
	add_child(_wind)
	_wind.play()


## glatt: 1 laesst Rauschen hell, kleine Werte machen es dumpf
func _probe(dauer: float, f: Callable, glatt := 1.0) -> AudioStreamWAV:
	var n := int(dauer * RATE)
	var d := PackedByteArray()
	d.resize(n * 2)
	var r := 0.0
	for i in n:
		r += (randf_range(-1, 1) - r) * glatt
		var v: float = f.call(i / float(RATE), r)
		d.encode_s16(i * 2, int(clampf(v, -1, 1) * 30000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = d
	return s


func spiel(name_: String, db := 0.0, hoehe := 1.0) -> void:
	var jetzt := Time.get_ticks_msec()
	if jetzt - int(_zuletzt.get(name_, -1000)) < 60:
		return
	_zuletzt[name_] = jetzt
	var p := _spieler[_naechster]
	_naechster = (_naechster + 1) % _spieler.size()
	p.stream = _klaenge[name_]
	p.volume_db = db
	p.pitch_scale = hoehe * randf_range(0.9, 1.1)
	p.play()


func wind(staerke: float) -> void:
	_wind.volume_db = lerpf(-22, -3, staerke)
	_wind.pitch_scale = lerpf(1.5, 0.7, staerke)
