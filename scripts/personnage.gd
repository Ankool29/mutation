class_name Personnage
extends CharacterBody3D
## Corps d'un combattant dans le monde : déplacement, sprite, traînée de l'arme, coups.

signal coup_porte(arret: float)
signal mort

const PIXEL := 1.0 / 40.0  # sprites PixelLab 64 px : personnage d'environ 1,5 m
const DIRECTIONS := ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]

var c: Combattant
var r: Dictionary
var face := Vector3.RIGHT
var dir_esquive := Vector3.RIGHT
var vitesse_voulue := Vector3.ZERO
var cible: Personnage
var sprite := Sprite3D.new()
var forme := CollisionShape3D.new()
var pointe := Node3D.new()
var traine := Trail3D.new()
var recul := Vector3.ZERO
var flash := 0.0
var vues: Array[Texture2D] = []  # une image par direction (ordre de DIRECTIONS)


func preparer(reglages: Dictionary, nom: String, couleur_traine: Color, inclinaison: float) -> void:
	for d in DIRECTIONS:
		vues.append(load("res://sprites/%s/%s.png" % [nom, d]))
	var texture := vues[0]
	r = reglages
	c = Combattant.new(r)
	motion_mode = MOTION_MODE_FLOATING
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.6
	forme.shape = capsule
	forme.position.y = 0.8
	add_child(forme)
	sprite.texture = texture
	sprite.pixel_size = PIXEL
	sprite.offset.y = texture.get_height() / 2.0  # pieds à l'origine
	sprite.shaded = true
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.rotation.x = deg_to_rad(inclinaison)  # face à la caméra, qui n'a pas de lacet
	add_child(sprite)
	traine.width = 0.22
	traine.lifetime = 0.14
	traine.color = couleur_traine
	traine.emitting = false
	pointe.add_child(traine)
	add_child(pointe)


func _physics_process(dt: float) -> void:
	c.avancer(dt)
	var v := Vector3.ZERO
	match c.etat:
		Combattant.Etat.LIBRE:
			v = vitesse_voulue
			if v.length() > 0.1:
				face = v.normalized()
		Combattant.Etat.ATTAQUE:
			if c.phase == Combattant.Phase.ACTIF:
				v = face * c.attaque.elan
				_tester_coup()
		Combattant.Etat.ESQUIVE:
			v = dir_esquive * r.esquive.vitesse
	velocity = v + recul
	velocity.y = 0.0
	recul = recul.move_toward(Vector3.ZERO, 20.0 * dt)
	move_and_slide()
	_afficher(dt)


func encaisser(degats: float, direction: Vector3) -> bool:
	if not c.recevoir(degats):
		return false
	recul = direction * r.recul
	flash = 0.12
	if c.etat == Combattant.Etat.MORT:
		forme.set_deferred("disabled", true)
		mort.emit()
	return true


func reapparaitre(p: Vector3) -> void:
	c = Combattant.new(r)
	position = p
	sprite.scale = Vector3.ONE
	forme.set_deferred("disabled", false)


func _tester_coup() -> void:
	var a := c.attaque
	if c.a_touche or cible == null or cible.c.etat == Combattant.Etat.MORT:
		return
	var d := cible.global_position - global_position
	d.y = 0.0
	if d.length() > a.portee or rad_to_deg(face.angle_to(d)) > a.angle / 2.0:
		return
	if cible.encaisser(a.degats, d.normalized()):
		c.a_touche = true
		coup_porte.emit(a.arret)


func _afficher(dt: float) -> void:
	# south = +Z (vers la caméra), east = +X
	sprite.texture = vues[posmod(roundi(atan2(face.x, face.z) / (PI / 4.0)), 8)]
	var teinte := Color.WHITE
	sprite.position = Vector3.ZERO
	sprite.scale = Vector3.ONE
	traine.emitting = false
	match c.etat:
		Combattant.Etat.ATTAQUE:
			var a := c.attaque
			if c.phase == Combattant.Phase.ANTICIPATION:
				sprite.position = -face * 0.15 * (c.t / a.anticipation)  # recule avant de frapper
			# La pointe de l'arme balaie l'arc d'attaque pendant la phase active.
			var p := clampf((c.t - a.anticipation) / a.actif, 0.0, 1.0)
			var angle := deg_to_rad(lerpf(-a.angle / 2.0, a.angle / 2.0, p))
			pointe.position = face.rotated(Vector3.UP, angle) * a.portee * 0.8 + Vector3(0, 0.9, 0)
			traine.emitting = c.phase == Combattant.Phase.ACTIF
		Combattant.Etat.ESQUIVE:
			sprite.scale = Vector3(1.0, 0.75, 1.0)  # roulade
			if c.invincible():
				teinte = Color(0.7, 0.75, 1.4)
		Combattant.Etat.CHOC:
			teinte = Color(1.0, 0.55, 0.55)
		Combattant.Etat.MORT:
			sprite.scale = Vector3(1.0, maxf(1.0 - c.t, 0.0), 1.0)
	flash -= dt
	if flash > 0.0:
		teinte = Color(3.0, 3.0, 3.0)
	sprite.modulate = teinte
