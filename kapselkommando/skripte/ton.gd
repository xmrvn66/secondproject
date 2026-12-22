class_name Ton
## Kurze Geraeusche mit Mindestabstand, damit im Chaos nicht hundert Toene zugleich starten.

const LAUT := {"plopp": -16.0, "quietsch": -14.0, "wumms": -9.0, "kran": -8.0, "griff": -6.0}

static var _spieler := {}
static var _zuletzt := {}


static func start(eltern: Node) -> void:
	for n: String in LAUT:
		var s := AudioStreamPlayer.new()
		s.stream = load("res://ton/%s.wav" % n)
		s.volume_db = LAUT[n]
		s.max_polyphony = 4
		eltern.add_child(s)
		_spieler[n] = s
		_zuletzt[n] = 0


static func spiel(n: String, abstand := 0.0, hoehe := 1.0) -> void:
	var jetzt := Time.get_ticks_msec()
	if not _spieler.has(n) or jetzt - _zuletzt[n] < abstand * 1000.0:
		return
	_zuletzt[n] = jetzt
	_spieler[n].pitch_scale = hoehe * randf_range(0.93, 1.07)
	_spieler[n].play()
