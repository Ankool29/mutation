class_name Heros
extends Personnage
## Le héros : joystick et boutons, avec une petite mémoire des appuis.

const TAMPON := 0.25  # une action demandée un peu trop tôt part dès que possible

var entree := Vector2.ZERO  # joystick, -1..1 (haut de l'écran = -Z)
var tampon := ""
var tampon_t := 0.0
var garde_tenue := false  # bouton Garde maintenu


func action(nom: String) -> void:
	tampon = nom
	tampon_t = TAMPON


func _physics_process(dt: float) -> void:
	var dir := Vector3(entree.x, 0.0, entree.y)
	vitesse_voulue = dir.limit_length(1.0) * r.vitesse
	tampon_t -= dt
	if tampon != "" and c.peut_agir():
		var fait := false
		if tampon == "esquive":
			dir_esquive = dir.normalized() if dir.length() > 0.2 else -face  # sans direction : pas en arrière
			fait = c.esquiver()
		else:
			if dir.length() > 0.2:
				face = dir.normalized()
			fait = c.attaquer(r.attaques[tampon])
		if fait:
			tampon = ""
	if tampon_t <= 0.0:
		tampon = ""
	if garde_tenue and tampon == "":
		c.garder()
	elif not garde_tenue:
		c.lacher()
	super(dt)
