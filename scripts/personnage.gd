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
var vues: Array[Texture2D] = []  # image fixe par direction (ordre de DIRECTIONS), si une animation manque
var anims := {}  # nom -> 8 listes d'images (une par direction)
var temps_anim := 0.0
var parade_t := 0.0  # parade réussie : animation en cours


func preparer(reglages: Dictionary, nom: String, couleur_traine: Color, inclinaison: float) -> void:
	for d in DIRECTIONS:
		vues.append(load("res://sprites/%s/%s.png" % [nom, d]))
	for a in ["breathing_idle", "walking", "taille", "lourde", "attaque", "roulade", "touche", "mort", "garde", "parade"]:
		var par_dir := []
		for d in DIRECTIONS:
			var images: Array[Texture2D] = []
			while ResourceLoader.exists("res://sprites/%s/%s/%s_%03d.png" % [nom, a, d, images.size()]):
				images.append(load("res://sprites/%s/%s/%s_%03d.png" % [nom, a, d, images.size()]))
			par_dir.append(images)
		if not par_dir[0].is_empty():
			anims[a] = par_dir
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
	sprite.offset.y = 32.0  # pieds à l'origine (personnage centré dans la toile, pieds ~32 px sous le centre)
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
		Combattant.Etat.GARDE:
			v = vitesse_voulue * r.garde.vitesse
			if v.length() > 0.05:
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


## direction : de l'attaquant vers moi.
func encaisser(degats: float, direction: Vector3, attaquant: Personnage) -> Combattant.Resultat:
	var res := c.recevoir(degats, face.dot(-direction) > 0.0)
	match res:
		Combattant.Resultat.TOUCHE:
			recul = direction * r.recul
			flash = 0.12
			if c.etat == Combattant.Etat.MORT:
				forme.set_deferred("disabled", true)
				mort.emit()
		Combattant.Resultat.BLOQUE:
			recul = direction * r.recul * 0.5
		Combattant.Resultat.PARE:
			attaquant.c.desequilibrer()
			attaquant.flash = 0.12
			parade_t = 0.35
	return res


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
	var degats: float = a.degats * (r.get("riposte", 1.0) if cible.c.desequilibre else 1.0)
	var res := cible.encaisser(degats, d.normalized(), self)
	if res != Combattant.Resultat.RATE:
		c.a_touche = true
		coup_porte.emit(0.18 if res == Combattant.Resultat.PARE else a.arret)


func _afficher(dt: float) -> void:
	# south = +Z (vers la caméra), east = +X
	var dir := posmod(roundi(atan2(face.x, face.z) / (PI / 4.0)), 8)
	var teinte := Color.WHITE
	traine.emitting = false
	# Animation : en boucle (attente, marche) ou étirée sur la durée de l'action.
	var anim := "breathing_idle"
	var progres := -1.0
	temps_anim += dt
	match c.etat:
		Combattant.Etat.LIBRE:
			if velocity.length() > 0.3:
				anim = "walking"
		Combattant.Etat.ATTAQUE:
			anim = c.attaque.anim
			progres = c.t / (c.attaque.anticipation + c.attaque.actif + c.attaque.recuperation)
		Combattant.Etat.ESQUIVE:
			anim = "roulade"
			progres = c.t / r.esquive.duree
		Combattant.Etat.CHOC:
			anim = "touche"
			progres = c.t / c.duree_choc
		Combattant.Etat.GARDE:
			anim = "garde"
			progres = minf(c.t / 0.25, 1.0)  # lève l'épée puis tient la pose
		Combattant.Etat.MORT:
			anim = "mort"
			progres = minf(c.t, 1.0)
	parade_t -= dt
	if parade_t > 0.0:
		anim = "parade"
		progres = 1.0 - parade_t / 0.35
	var images: Array = anims[anim][dir] if anims.has(anim) else []
	if images.is_empty():
		sprite.texture = vues[dir]
	elif progres < 0.0:
		sprite.texture = images[int(temps_anim * (10.0 if anim == "walking" else 6.0)) % images.size()]
	else:
		sprite.texture = images[mini(int(progres * images.size()), images.size() - 1)]
	match c.etat:
		Combattant.Etat.ATTAQUE:
			var a := c.attaque
			# La pointe de l'arme balaie l'arc d'attaque pendant la phase active.
			var p := clampf((c.t - a.anticipation) / a.actif, 0.0, 1.0)
			var angle := deg_to_rad(lerpf(-a.angle / 2.0, a.angle / 2.0, p))
			pointe.position = face.rotated(Vector3.UP, angle) * a.portee * 0.8 + Vector3(0, 0.9, 0)
			traine.emitting = c.phase == Combattant.Phase.ACTIF
		Combattant.Etat.ESQUIVE:
			if c.invincible():
				teinte = Color(0.85, 0.9, 1.25)
		Combattant.Etat.CHOC:
			teinte = Color(1.4, 1.25, 0.5) if c.desequilibre else Color(1.0, 0.6, 0.6)  # jaune : riposte possible
	flash -= dt
	if flash > 0.0:
		teinte = Color(3.0, 3.0, 3.0)
	sprite.modulate = teinte
