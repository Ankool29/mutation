class_name Hud
extends Control
## Interface tactile : joystick à gauche, boutons à droite (multi-doigts), barres de vie et d'endurance.

const JOY_RAYON := 140.0
const ZONE_MORTE := 0.15

var heros: Heros
var mutant: Personnage
var joy_doigt := -1
var joy_centre := Vector2.ZERO
var joy_pos := Vector2.ZERO
var appuyes := {}  # doigt -> bouton
var message := ""
var message_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


## nom -> [centre, rayon, texte], placés depuis le coin bas-droit.
func _boutons() -> Dictionary:
	var coin := size
	return {
		"legere": [coin - Vector2(230, 230), 110.0, "Léger"],
		"lourde": [coin - Vector2(470, 150), 90.0, "Lourd"],
		"esquive": [coin - Vector2(170, 480), 90.0, "Esquive"],
		"garde": [coin - Vector2(420, 400), 90.0, "Garde"],
	}


func dire(texte: String, duree: float) -> void:
	message = texte
	message_t = duree


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var nom := _bouton_sous(event.position)
			if nom == "garde":
				appuyes[event.index] = nom
				heros.garde_tenue = true
			elif nom != "":
				appuyes[event.index] = nom
				heros.action(nom)
			elif event.position.x < size.x * 0.5 and joy_doigt == -1:
				joy_doigt = event.index
				joy_centre = event.position
				joy_pos = event.position
		else:
			if appuyes.get(event.index, "") == "garde":
				heros.garde_tenue = false
			appuyes.erase(event.index)
			if event.index == joy_doigt:
				joy_doigt = -1
				heros.entree = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == joy_doigt:
		joy_pos = event.position
		var v: Vector2 = (joy_pos - joy_centre) / JOY_RAYON
		heros.entree = v.limit_length(1.0) if v.length() > ZONE_MORTE else Vector2.ZERO


func _bouton_sous(p: Vector2) -> String:
	for nom in _boutons():
		var b: Array = _boutons()[nom]
		if p.distance_to(b[0]) < b[1] * 1.15:
			return nom
	return ""


func _process(dt: float) -> void:
	message_t -= dt
	queue_redraw()


func _draw() -> void:
	var police := ThemeDB.fallback_font
	_barre(Vector2(40, 40), 420, 22, heros.c.pv / heros.r.pv, Color(0.75, 0.12, 0.12))
	_barre(Vector2(40, 70), 420, 14, heros.c.endurance / heros.r.endurance, Color(0.3, 0.7, 0.3))
	if mutant.c.etat != Combattant.Etat.MORT and mutant.c.pv < mutant.r.pv:
		_barre(Vector2(size.x / 2 - 250, 40), 500, 14, mutant.c.pv / mutant.r.pv, Color(0.55, 0.8, 0.25))
	# Joystick
	var centre := joy_centre if joy_doigt != -1 else Vector2(240, size.y - 240)
	draw_circle(centre, JOY_RAYON, Color(1, 1, 1, 0.08))
	draw_arc(centre, JOY_RAYON, 0, TAU, 48, Color(1, 1, 1, 0.25), 3)
	var bout := centre + (joy_pos - joy_centre).limit_length(JOY_RAYON) if joy_doigt != -1 else centre
	draw_circle(bout, 55, Color(1, 1, 1, 0.3))
	# Boutons
	var b := _boutons()
	for nom in b:
		var presse: bool = nom in appuyes.values()
		draw_circle(b[nom][0], b[nom][1], Color(1, 1, 1, 0.28 if presse else 0.12))
		draw_arc(b[nom][0], b[nom][1], 0, TAU, 48, Color(1, 1, 1, 0.35), 3)
		draw_string(police, b[nom][0] + Vector2(-b[nom][1], 10), b[nom][2], HORIZONTAL_ALIGNMENT_CENTER, b[nom][1] * 2, 30, Color(1, 1, 1, 0.8))
	if message_t > 0.0:
		draw_string(police, Vector2(0, size.y * 0.42), message, HORIZONTAL_ALIGNMENT_CENTER, size.x, 80, Color(0.85, 0.15, 0.1, minf(message_t, 1.0)))


func _barre(p: Vector2, largeur: float, hauteur: float, f: float, couleur: Color) -> void:
	draw_rect(Rect2(p - Vector2(3, 3), Vector2(largeur + 6, hauteur + 6)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(p, Vector2(largeur * clampf(f, 0.0, 1.0), hauteur)), couleur)
